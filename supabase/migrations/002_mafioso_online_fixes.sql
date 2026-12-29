-- ============================================================================
-- Mafioso (مافيوسو) — Migration 002: Online Reliability, Atomic RPCs,
-- Strict Avatar Persistence, Fast 1-Round-Trip Create/Join & Realtime Fixes
-- Run this entire script in Supabase SQL Editor.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. ADD avatar_key COLUMN TO room_players & REFRESH room_players_public VIEW
-- ----------------------------------------------------------------------------
ALTER TABLE public.room_players
    ADD COLUMN IF NOT EXISTS avatar_key TEXT;

DROP VIEW IF EXISTS public.room_players_public;
CREATE VIEW public.room_players_public
WITH (security_barrier = true)
AS
SELECT
    rp.id,
    rp.room_id,
    rp.user_id,
    rp.display_name,
    rp.role_id,
    rp.role_name,
    rp.role_job,
    rp.avatar_key,
    CASE
        WHEN r.status = 'game_over' THEN rp.role_stance
        ELSE NULL
    END AS role_stance,
    CASE
        WHEN rp.is_eliminated = TRUE OR r.status = 'game_over' THEN rp.is_mafioso
        ELSE NULL
    END AS is_mafioso,
    rp.is_ready,
    rp.is_eliminated,
    rp.eliminated_round,
    rp.joined_at
FROM public.room_players rp
JOIN public.rooms r ON r.id = rp.room_id;

GRANT SELECT ON public.room_players_public TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. REALTIME INSTANT SYNC: REPLICA IDENTITY FULL + ROOM TOUCH TRIGGER
--    Because room_players has strict RLS (hiding is_mafioso from peers),
--    touching rooms.updated_at whenever a player joins/readies/leaves guarantees
--    every member's Realtime subscription on rooms fires immediately without
--    ever exposing is_mafioso!
-- ----------------------------------------------------------------------------
ALTER TABLE public.rooms REPLICA IDENTITY FULL;
ALTER TABLE public.room_players REPLICA IDENTITY FULL;
ALTER TABLE public.room_votes REPLICA IDENTITY FULL;

CREATE OR REPLACE FUNCTION public.touch_room_on_player_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_room_id UUID;
BEGIN
    v_room_id := COALESCE(NEW.room_id, OLD.room_id);
    IF v_room_id IS NOT NULL THEN
        UPDATE public.rooms SET updated_at = NOW() WHERE id = v_room_id;
    END IF;
    RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_touch_room_on_player_change ON public.room_players;
CREATE TRIGGER trg_touch_room_on_player_change
    AFTER INSERT OR UPDATE OR DELETE ON public.room_players
    FOR EACH ROW
    EXECUTE FUNCTION public.touch_room_on_player_change();

-- Ensure all 3 tables are in supabase_realtime publication
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime' AND tablename = 'rooms'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.rooms;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime' AND tablename = 'room_players'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.room_players;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime' AND tablename = 'room_votes'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.room_votes;
    END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 3. FAST 1-ROUND-TRIP RPC: create_room_with_host
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_room_with_host(
    p_display_name TEXT,
    p_timer_seconds INTEGER DEFAULT 150
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid       UUID := auth.uid();
    v_chars     CONSTANT TEXT := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    v_code      TEXT;
    v_attempt   INTEGER := 0;
    v_room      public.rooms%ROWTYPE;
    v_player    public.room_players%ROWTYPE;
    v_clean     TEXT := TRIM(COALESCE(p_display_name, ''));
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'يجب تسجيل الدخول أولاً.';
    END IF;
    IF LENGTH(v_clean) < 2 THEN
        RAISE EXCEPTION 'اكتب اسمك الأول (حرفين على الأقل).';
    END IF;

    LOOP
        v_attempt := v_attempt + 1;
        v_code := '';
        FOR i IN 1..6 LOOP
            v_code := v_code || SUBSTR(v_chars, 1 + FLOOR(RANDOM() * LENGTH(v_chars))::INTEGER, 1);
        END LOOP;

        BEGIN
            INSERT INTO public.rooms (code, host_user_id, status, mafioso_count, timer_seconds)
            VALUES (v_code, v_uid, 'lobby', 1, GREATEST(30, COALESCE(p_timer_seconds, 150)))
            RETURNING * INTO v_room;
            EXIT;
        EXCEPTION WHEN unique_violation THEN
            IF v_attempt >= 8 THEN
                RAISE EXCEPTION 'تعذر توليد كود غرفة فريد، حاول مرة أخرى.';
            END IF;
        END;
    END LOOP;

    INSERT INTO public.room_players (room_id, user_id, display_name)
    VALUES (v_room.id, v_uid, v_clean)
    RETURNING * INTO v_player;

    RETURN jsonb_build_object(
        'room', to_jsonb(v_room),
        'player', jsonb_build_object(
            'id', v_player.id,
            'room_id', v_player.room_id,
            'user_id', v_player.user_id,
            'display_name', v_player.display_name
        )
    );
END;
$$;

GRANT EXECUTE ON FUNCTION public.create_room_with_host(TEXT, INTEGER) TO authenticated;

-- ----------------------------------------------------------------------------
-- 4. FAST 1-ROUND-TRIP RPC: join_room_by_code
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.join_room_by_code(
    p_code TEXT,
    p_display_name TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid       UUID := auth.uid();
    v_code      TEXT := UPPER(REGEXP_REPLACE(COALESCE(p_code, ''), '\s+', '', 'g'));
    v_clean     TEXT := TRIM(COALESCE(p_display_name, ''));
    v_room      public.rooms%ROWTYPE;
    v_player    public.room_players%ROWTYPE;
    v_count     INTEGER;
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'يجب تسجيل الدخول أولاً.';
    END IF;
    IF LENGTH(v_clean) < 2 THEN
        RAISE EXCEPTION 'اكتب اسمك الأول (حرفين على الأقل).';
    END IF;
    IF LENGTH(v_code) <> 6 THEN
        RAISE EXCEPTION 'كود الغرفة لازم يكون 6 حروف أو أرقام.';
    END IF;

    SELECT * INTO v_room
    FROM public.rooms
    WHERE code = v_code
      AND expires_at > NOW()
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'كود الغرفة غير صحيح أو انتهت صلاحيتها.';
    END IF;

    -- Re-join if user is already in the room
    SELECT * INTO v_player
    FROM public.room_players
    WHERE room_id = v_room.id AND user_id = v_uid;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'room', to_jsonb(v_room),
            'player', jsonb_build_object(
                'id', v_player.id,
                'room_id', v_player.room_id,
                'user_id', v_player.user_id,
                'display_name', v_player.display_name
            )
        );
    END IF;

    IF v_room.status <> 'lobby' THEN
        RAISE EXCEPTION 'اللعبة بدأت بالفعل في هذه الغرفة.';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM public.room_players
    WHERE room_id = v_room.id;

    IF v_count >= 8 THEN
        RAISE EXCEPTION 'الغرفة مكتملة (الحد الأقصى 8 لاعبين).';
    END IF;

    INSERT INTO public.room_players (room_id, user_id, display_name)
    VALUES (v_room.id, v_uid, v_clean)
    RETURNING * INTO v_player;

    RETURN jsonb_build_object(
        'room', to_jsonb(v_room),
        'player', jsonb_build_object(
            'id', v_player.id,
            'room_id', v_player.room_id,
            'user_id', v_player.user_id,
            'display_name', v_player.display_name
        )
    );
END;
$$;

GRANT EXECUTE ON FUNCTION public.join_room_by_code(TEXT, TEXT) TO authenticated;

-- ----------------------------------------------------------------------------
-- 5. ATOMIC RPC: start_online_game (Guarantees >=1 Mafioso, Non-empty Stance & Avatar)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.start_online_game(
    p_room_id UUID,
    p_case_payload JSONB
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_room          public.rooms%ROWTYPE;
    v_player_count  INTEGER;
    v_maf_count     INTEGER;
    v_total_clues   INTEGER;
    v_player_ids    UUID[];
    v_maf_ids       UUID[];
    v_roles         JSONB;
    v_roles_len     INTEGER;
    v_idx           INTEGER := 0;
    v_pid           UUID;
    v_role          JSONB;
    v_r_name        TEXT;
    v_r_job         TEXT;
    v_r_stance      TEXT;
    v_r_avatar      TEXT;
    v_assigned_maf  INTEGER;
BEGIN
    SELECT * INTO v_room FROM public.rooms WHERE id = p_room_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'الغرفة غير موجودة.';
    END IF;

    IF v_room.host_user_id <> auth.uid() THEN
        RAISE EXCEPTION 'قائد الغرفة فقط يمكنه بدء الجولة.';
    END IF;

    IF p_case_payload IS NULL OR jsonb_typeof(p_case_payload -> 'roles') <> 'array' THEN
        RAISE EXCEPTION 'ملف القضية غير صالح.';
    END IF;

    SELECT ARRAY_AGG(id ORDER BY RANDOM())
    INTO v_player_ids
    FROM public.room_players
    WHERE room_id = p_room_id;

    v_player_count := COALESCE(ARRAY_LENGTH(v_player_ids, 1), 0);
    IF v_player_count < 4 OR v_player_count > 8 THEN
        RAISE EXCEPTION 'اللعبة تحتاج من 4 إلى 8 لاعبين بالظبط.';
    END IF;

    SELECT jsonb_agg(elem ORDER BY RANDOM()), COUNT(*)
    INTO v_roles, v_roles_len
    FROM jsonb_array_elements(p_case_payload -> 'roles') AS elem;

    IF v_roles_len < v_player_count THEN
        RAISE EXCEPTION 'عدد الشخصيات في القضية أقل من عدد اللاعبين.';
    END IF;

    -- Lock mafioso count to 1 for 4-5 players; allow 1 or 2 for 6-8 players
    v_maf_count := CASE
        WHEN v_player_count <= 5 THEN 1
        ELSE LEAST(GREATEST(COALESCE(v_room.mafioso_count, 1), 1), 2)
    END;

    v_total_clues := LEAST(
        CASE
            WHEN v_player_count = 4 THEN 3
            WHEN v_player_count = 5 THEN 4
            ELSE 5
        END,
        GREATEST(1, jsonb_array_length(COALESCE(p_case_payload -> 'clues', '[]'::jsonb)))
    );

    -- Pick mafiosos randomly (guaranteed at least 1)
    v_maf_ids := v_player_ids[1:v_maf_count];

    -- Clear old votes
    DELETE FROM public.room_votes WHERE room_id = p_room_id;

    -- Assign roles atomically with non-empty stance & avatar_key
    FOREACH v_pid IN ARRAY v_player_ids LOOP
        v_role     := v_roles -> v_idx;
        v_r_name   := NULLIF(TRIM(COALESCE(v_role ->> 'name', '')), '');
        v_r_job    := NULLIF(TRIM(COALESCE(v_role ->> 'job', '')), '');
        v_r_stance := NULLIF(TRIM(COALESCE(v_role ->> 'stance', '')), '');
        v_r_avatar := NULLIF(TRIM(COALESCE(v_role ->> 'avatar_key', '')), '');

        IF v_r_name IS NULL OR v_r_job IS NULL OR v_r_stance IS NULL THEN
            RAISE EXCEPTION 'بيانات إحدى الشخصيات ناقصة في ملف القضية.';
        END IF;

        UPDATE public.room_players
        SET
            role_id          = COALESCE(v_role ->> 'id', 'role_' || (v_idx + 1)),
            role_name        = v_r_name,
            role_job         = v_r_job,
            role_stance      = v_r_stance,
            avatar_key       = COALESCE(v_r_avatar, 'male_young'),
            is_mafioso       = (v_pid = ANY(v_maf_ids)),
            is_ready         = FALSE,
            is_eliminated    = FALSE,
            eliminated_round = NULL
        WHERE id = v_pid;

        v_idx := v_idx + 1;
    END LOOP;

    -- Sanity check: at least 1 mafioso MUST exist in room_players
    SELECT COUNT(*) INTO v_assigned_maf
    FROM public.room_players
    WHERE room_id = p_room_id AND is_mafioso = TRUE;

    IF v_assigned_maf < 1 THEN
        RAISE EXCEPTION 'فشل تعيين المافيوسو، أعد المحاولة.';
    END IF;

    UPDATE public.rooms
    SET
        case_payload           = p_case_payload,
        status                 = 'role_reveal',
        mafioso_count          = v_maf_count,
        current_round          = 1,
        total_clues_for_game   = v_total_clues,
        revealed_clues_count   = 0,
        timer_ends_at          = NULL,
        timer_paused_remaining = NULL,
        is_tie_breaker         = FALSE,
        tied_player_ids        = '{}',
        last_eliminated_id     = NULL,
        winner                 = NULL,
        status_banner          = NULL,
        expires_at             = NOW() + INTERVAL '6 hours',
        updated_at             = NOW()
    WHERE id = p_room_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.start_online_game(UUID, JSONB) TO authenticated;

-- Keep start_rematch delegating to start_online_game for backwards compatibility
CREATE OR REPLACE FUNCTION public.start_rematch(
    p_room_id UUID,
    p_new_case_id UUID DEFAULT NULL,
    p_case_payload JSONB DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_case JSONB := p_case_payload;
BEGIN
    IF v_case IS NULL AND p_new_case_id IS NOT NULL THEN
        SELECT jsonb_build_object(
            'id', c.id,
            'title', c.title,
            'crime_summary', c.crime_summary,
            'victim', c.victim,
            'roles', c.roles,
            'clues', c.clues,
            'solution_story', c.solution_story,
            'is_ai_generated', c.is_ai_generated
        ) INTO v_case
        FROM public.cases c
        WHERE c.id = p_new_case_id;
    END IF;

    PERFORM public.start_online_game(p_room_id, v_case);
END;
$$;

GRANT EXECUTE ON FUNCTION public.start_rematch(UUID, UUID, JSONB) TO authenticated;

-- ----------------------------------------------------------------------------
-- 6. UPDATED SECURE RPC: get_my_secret_card(p_room_id uuid)
--    Returns complete non-null card including is_mafioso, stance, avatar_key,
--    and partner info in 2-mafioso mode.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_secret_card(p_room_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_me        public.room_players%ROWTYPE;
    v_partner   RECORD;
    v_maf_count INTEGER;
BEGIN
    SELECT * INTO v_me
    FROM public.room_players
    WHERE room_id = p_room_id
      AND user_id = auth.uid();

    IF NOT FOUND THEN
        RAISE EXCEPTION 'اللاعب غير موجود في هذه الغرفة.';
    END IF;

    IF v_me.role_name IS NULL OR v_me.role_stance IS NULL THEN
        RAISE EXCEPTION 'لم يتم توزيع بطاقتك السرية بعد.';
    END IF;

    SELECT mafioso_count INTO v_maf_count
    FROM public.rooms
    WHERE id = p_room_id;

    IF v_me.is_mafioso = TRUE AND v_maf_count = 2 THEN
        SELECT display_name, role_name, role_job
        INTO v_partner
        FROM public.room_players
        WHERE room_id = p_room_id
          AND is_mafioso = TRUE
          AND id <> v_me.id
        LIMIT 1;
    END IF;

    RETURN jsonb_build_object(
        'player_id', v_me.id,
        'display_name', v_me.display_name,
        'role_id', v_me.role_id,
        'role_name', v_me.role_name,
        'role_job', v_me.role_job,
        'assigned_role_title', v_me.role_name || ' — ' || COALESCE(v_me.role_job, ''),
        'assigned_role_stance', v_me.role_stance,
        'role_stance', v_me.role_stance,
        'avatar_key', COALESCE(v_me.avatar_key, 'male_young'),
        'is_mafioso', v_me.is_mafioso,
        'partner_name', v_partner.display_name,
        'partner_role_title', CASE
            WHEN v_partner.role_name IS NOT NULL
            THEN v_partner.role_name || ' — ' || COALESCE(v_partner.role_job, '')
            ELSE NULL
        END,
        'partner_label', CASE
            WHEN v_partner.display_name IS NOT NULL
            THEN v_partner.display_name || ' — ' || COALESCE(v_partner.role_job, '')
            ELSE NULL
        END
    );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_my_secret_card(UUID) TO authenticated;

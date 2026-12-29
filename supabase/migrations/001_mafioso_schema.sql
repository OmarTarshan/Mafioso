-- ============================================================================
-- Mafioso (مافيوسو) — Production Supabase Schema, Strict RLS, Realtime & RPCs
-- Migration: 001_mafioso_schema.sql
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1. CASES TABLE (Offline/Seeded & Gemini AI Generated Cases)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cases (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title           TEXT NOT NULL,
    crime_summary   TEXT NOT NULL,
    victim          TEXT NOT NULL,
    roles           JSONB NOT NULL, -- Array of 8 {id, name, job, stance}
    clues           JSONB NOT NULL, -- Array of 5 {order, title, text}
    solution_story  TEXT NOT NULL,
    is_ai_generated BOOLEAN NOT NULL DEFAULT FALSE,
    created_by      UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cases_created_at ON public.cases (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_cases_created_by ON public.cases (created_by, created_at DESC);

-- ----------------------------------------------------------------------------
-- 2. ROOMS TABLE (Active Online Game Rooms with 6-hour TTL)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.rooms (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code                    TEXT NOT NULL UNIQUE,
    host_user_id            UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    case_id                 UUID REFERENCES public.cases(id) ON DELETE SET NULL,
    case_payload            JSONB, -- Cached CaseModel snapshot for instant client rendering
    status                  TEXT NOT NULL DEFAULT 'lobby'
                            CHECK (status IN (
                                'lobby',
                                'role_reveal',
                                'intro',
                                'investigation',
                                'voting',
                                'elimination_reveal',
                                'final_showdown',
                                'jury_voting',
                                'game_over'
                            )),
    mafioso_count           INTEGER NOT NULL DEFAULT 1 CHECK (mafioso_count IN (1, 2)),
    current_round           INTEGER NOT NULL DEFAULT 1,
    total_clues_for_game    INTEGER NOT NULL DEFAULT 3,
    revealed_clues_count    INTEGER NOT NULL DEFAULT 0,
    timer_seconds           INTEGER NOT NULL DEFAULT 150,
    timer_ends_at           TIMESTAMPTZ,
    timer_paused_remaining  INTEGER,
    is_tie_breaker          BOOLEAN NOT NULL DEFAULT FALSE,
    tied_player_ids         UUID[] NOT NULL DEFAULT '{}',
    last_eliminated_id      UUID,
    winner                  TEXT CHECK (winner IN ('innocents', 'mafioso')),
    status_banner           TEXT,
    expires_at              TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '6 hours'),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_rooms_code ON public.rooms (code);
CREATE INDEX IF NOT EXISTS idx_rooms_expires_at ON public.rooms (expires_at);

-- ----------------------------------------------------------------------------
-- 3. ROOM PLAYERS TABLE (Secret is_mafioso protected via strict RLS + View)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.room_players (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id         UUID NOT NULL REFERENCES public.rooms(id) ON DELETE CASCADE,
    user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name    TEXT NOT NULL,
    role_id         TEXT,
    role_name       TEXT,
    role_job        TEXT,
    role_stance     TEXT,
    is_mafioso      BOOLEAN NOT NULL DEFAULT FALSE,
    is_ready        BOOLEAN NOT NULL DEFAULT FALSE,
    is_eliminated   BOOLEAN NOT NULL DEFAULT FALSE,
    eliminated_round INTEGER,
    joined_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (room_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_room_players_room ON public.room_players (room_id, joined_at ASC);
CREATE INDEX IF NOT EXISTS idx_room_players_user ON public.room_players (user_id);

-- ----------------------------------------------------------------------------
-- 4. ROOM VOTES TABLE (Secret per-round / tie-breaker / jury votes)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.room_votes (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id             UUID NOT NULL REFERENCES public.rooms(id) ON DELETE CASCADE,
    round_number        INTEGER NOT NULL,
    phase               TEXT NOT NULL CHECK (phase IN ('voting', 'tie_breaker', 'jury_voting')),
    voter_player_id     UUID NOT NULL REFERENCES public.room_players(id) ON DELETE CASCADE,
    target_player_id    UUID NOT NULL REFERENCES public.room_players(id) ON DELETE CASCADE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (room_id, round_number, phase, voter_player_id),
    CHECK (voter_player_id <> target_player_id)
);

CREATE INDEX IF NOT EXISTS idx_room_votes_room_round ON public.room_votes (room_id, round_number, phase);

-- ----------------------------------------------------------------------------
-- 5. UPDATED_AT TRIGGER
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_rooms_updated_at ON public.rooms;
CREATE TRIGGER trg_rooms_updated_at
    BEFORE UPDATE ON public.rooms
    FOR EACH ROW
    EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 6. PUBLIC VIEW FOR PLAYERS (Hides is_mafioso until eliminated or game_over)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW public.room_players_public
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
    -- Stance is revealed only to the player via RPC or after game_over
    CASE
        WHEN r.status = 'game_over' THEN rp.role_stance
        ELSE NULL
    END AS role_stance,
    -- is_mafioso is strictly hidden unless eliminated or game_over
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
-- 7. STRICT ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------
ALTER TABLE public.cases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.room_players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.room_votes ENABLE ROW LEVEL SECURITY;

-- Cases: authenticated users can read cases; inserts happen via Edge Function (service role)
DROP POLICY IF EXISTS "cases_select_authenticated" ON public.cases;
CREATE POLICY "cases_select_authenticated"
    ON public.cases FOR SELECT
    TO authenticated
    USING (TRUE);

-- Rooms: any authenticated user can read non-expired rooms (needed to join by code)
DROP POLICY IF EXISTS "rooms_select_active" ON public.rooms;
CREATE POLICY "rooms_select_active"
    ON public.rooms FOR SELECT
    TO authenticated
    USING (expires_at > NOW());

-- Rooms: authenticated user can create a room as host
DROP POLICY IF EXISTS "rooms_insert_host" ON public.rooms;
CREATE POLICY "rooms_insert_host"
    ON public.rooms FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = host_user_id);

-- Rooms: only current host can update room state (host handover handled via RPC)
DROP POLICY IF EXISTS "rooms_update_host" ON public.rooms;
CREATE POLICY "rooms_update_host"
    ON public.rooms FOR UPDATE
    TO authenticated
    USING (auth.uid() = host_user_id)
    WITH CHECK (TRUE);

-- Room Players: STRICT — direct SELECT on room_players is ONLY allowed for your own row!
-- All other players must be read via room_players_public view (which masks is_mafioso).
DROP POLICY IF EXISTS "room_players_select_own" ON public.room_players;
CREATE POLICY "room_players_select_own"
    ON public.room_players FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

-- Room Players: user can join a room in lobby as themselves
DROP POLICY IF EXISTS "room_players_insert_self" ON public.room_players;
CREATE POLICY "room_players_insert_self"
    ON public.room_players FOR INSERT
    TO authenticated
    WITH CHECK (
        auth.uid() = user_id
        AND EXISTS (
            SELECT 1 FROM public.rooms r
            WHERE r.id = room_id
              AND r.status = 'lobby'
              AND r.expires_at > NOW()
        )
    );

-- Room Players: user can mark themselves ready; host can update game fields via RPC
DROP POLICY IF EXISTS "room_players_update_self" ON public.room_players;
CREATE POLICY "room_players_update_self"
    ON public.room_players FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Room Players: user can leave room
DROP POLICY IF EXISTS "room_players_delete_self" ON public.room_players;
CREATE POLICY "room_players_delete_self"
    ON public.room_players FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- Room Votes: players in the room can see vote counts/rows for their room
DROP POLICY IF EXISTS "room_votes_select_members" ON public.room_votes;
CREATE POLICY "room_votes_select_members"
    ON public.room_votes FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.room_players rp
            WHERE rp.room_id = room_votes.room_id
              AND rp.user_id = auth.uid()
        )
    );

-- Room Votes: voter must own voter_player_id in that room
DROP POLICY IF EXISTS "room_votes_insert_self" ON public.room_votes;
CREATE POLICY "room_votes_insert_self"
    ON public.room_votes FOR INSERT
    TO authenticated
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.room_players rp
            WHERE rp.id = voter_player_id
              AND rp.room_id = room_votes.room_id
              AND rp.user_id = auth.uid()
        )
    );

-- ----------------------------------------------------------------------------
-- 8. SECURE RPC: get_my_secret_card(p_room_id uuid)
-- Returns the caller's secret card + mafioso partner (if 2-mafioso gang mode)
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
        RAISE EXCEPTION 'Player not found in room';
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
        'role_stance', v_me.role_stance,
        'is_mafioso', v_me.is_mafioso,
        'partner_label', CASE
            WHEN v_partner.display_name IS NOT NULL
            THEN v_partner.display_name || ' — ' || COALESCE(v_partner.role_job, '')
            ELSE NULL
        END
    );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_my_secret_card(UUID) TO authenticated;

-- ----------------------------------------------------------------------------
-- 9. SECURE RPC: assign_roles_and_start_game / start_rematch
-- Assigns random characters & 1 or 2 mafiosos securely on the server side
-- ----------------------------------------------------------------------------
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
    v_room          public.rooms%ROWTYPE;
    v_case          JSONB;
    v_player_count  INTEGER;
    v_maf_count     INTEGER;
    v_total_clues   INTEGER;
    v_player_ids    UUID[];
    v_maf_ids       UUID[];
    v_roles         JSONB;
    v_idx           INTEGER := 0;
    v_pid           UUID;
    v_role          JSONB;
BEGIN
    SELECT * INTO v_room FROM public.rooms WHERE id = p_room_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Room not found';
    END IF;

    IF v_room.host_user_id <> auth.uid() THEN
        RAISE EXCEPTION 'Only host can start or rematch';
    END IF;

    -- Resolve case JSON from payload or cases table
    IF p_case_payload IS NOT NULL THEN
        v_case := p_case_payload;
    ELSIF p_new_case_id IS NOT NULL THEN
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
    ELSE
        RAISE EXCEPTION 'A case must be provided';
    END IF;

    SELECT ARRAY_AGG(id ORDER BY RANDOM())
    INTO v_player_ids
    FROM public.room_players
    WHERE room_id = p_room_id;

    v_player_count := COALESCE(ARRAY_LENGTH(v_player_ids, 1), 0);
    IF v_player_count < 4 OR v_player_count > 8 THEN
        RAISE EXCEPTION 'Game requires between 4 and 8 players';
    END IF;

    -- Lock mafioso count to 1 if 4 or 5 players
    v_maf_count := CASE
        WHEN v_player_count <= 5 THEN 1
        ELSE LEAST(GREATEST(v_room.mafioso_count, 1), 2)
    END;

    -- Clues count scales with player count (3 for 4 players, 4 for 5, 5 for 6-8)
    v_total_clues := CASE
        WHEN v_player_count = 4 THEN 3
        WHEN v_player_count = 5 THEN 4
        ELSE 5
    END;

    -- Pick mafiosos randomly
    v_maf_ids := v_player_ids[1:v_maf_count];

    -- Shuffle roles from case JSON
    SELECT jsonb_agg(elem ORDER BY RANDOM())
    INTO v_roles
    FROM jsonb_array_elements(v_case -> 'roles') AS elem;

    -- Clear previous votes
    DELETE FROM public.room_votes WHERE room_id = p_room_id;

    -- Assign roles and reset player flags
    FOREACH v_pid IN ARRAY v_player_ids LOOP
        v_role := v_roles -> v_idx;
        UPDATE public.room_players
        SET
            role_id          = v_role ->> 'id',
            role_name        = v_role ->> 'name',
            role_job         = v_role ->> 'job',
            role_stance      = v_role ->> 'stance',
            is_mafioso       = (v_pid = ANY(v_maf_ids)),
            is_ready         = FALSE,
            is_eliminated    = FALSE,
            eliminated_round = NULL
        WHERE id = v_pid;
        v_idx := v_idx + 1;
    END LOOP;

    -- Update room state to role_reveal
    UPDATE public.rooms
    SET
        case_id                = p_new_case_id,
        case_payload           = v_case,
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
        expires_at             = NOW() + INTERVAL '6 hours'
    WHERE id = p_room_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.start_rematch(UUID, UUID, JSONB) TO authenticated;

-- ----------------------------------------------------------------------------
-- 10. SECURE RPC: claim_host_transfer (Used when Presence detects host offline >30s)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.claim_host_transfer(p_room_id UUID, p_new_host_user_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    -- Ensure caller is a member of the room and target is also a member
    IF NOT EXISTS (
        SELECT 1 FROM public.room_players
        WHERE room_id = p_room_id AND user_id = auth.uid()
    ) THEN
        RAISE EXCEPTION 'Not a room member';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.room_players
        WHERE room_id = p_room_id AND user_id = p_new_host_user_id
    ) THEN
        RAISE EXCEPTION 'Target host is not a room member';
    END IF;

    UPDATE public.rooms
    SET host_user_id = p_new_host_user_id
    WHERE id = p_room_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.claim_host_transfer(UUID, UUID) TO authenticated;

-- ----------------------------------------------------------------------------
-- 10b. SECURE RPC: eliminate_player_as_host (Avoids RLS failure & evaluates win)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eliminate_player_as_host(
    p_room_id UUID,
    p_target_player_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_room          public.rooms%ROWTYPE;
    v_target        public.room_players%ROWTYPE;
    v_active_maf    INTEGER;
    v_banner        TEXT := NULL;
BEGIN
    SELECT * INTO v_room FROM public.rooms WHERE id = p_room_id FOR UPDATE;
    IF NOT FOUND OR v_room.host_user_id <> auth.uid() THEN
        RAISE EXCEPTION 'Only host can eliminate a suspect';
    END IF;

    UPDATE public.room_players
    SET is_eliminated = TRUE,
        eliminated_round = v_room.current_round
    WHERE id = p_target_player_id
      AND room_id = p_room_id
    RETURNING * INTO v_target;

    SELECT COUNT(*) INTO v_active_maf
    FROM public.room_players
    WHERE room_id = p_room_id
      AND is_eliminated = FALSE
      AND is_mafioso = TRUE;

    IF v_room.mafioso_count = 2 AND v_target.is_mafioso = TRUE AND v_active_maf = 1 THEN
        v_banner := 'قبضتوا على واحد من العصابة! لسه فيه مافيوسو تاني هربان وسطيكم';
    END IF;

    UPDATE public.rooms
    SET status = 'elimination_reveal',
        last_eliminated_id = p_target_player_id,
        is_tie_breaker = FALSE,
        tied_player_ids = '{}',
        timer_ends_at = NULL,
        timer_paused_remaining = NULL,
        status_banner = v_banner
    WHERE id = p_room_id;

    RETURN jsonb_build_object(
        'eliminated_id', p_target_player_id,
        'is_mafioso', v_target.is_mafioso,
        'active_mafiosos', v_active_maf,
        'banner', v_banner
    );
END;
$$;

GRANT EXECUTE ON FUNCTION public.eliminate_player_as_host(UUID, UUID) TO authenticated;

-- ----------------------------------------------------------------------------
-- 11. AUTOMATIC CLEANUP FOR EXPIRED ROOMS (expires_at < now())
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.cleanup_expired_rooms()
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM public.rooms WHERE expires_at < NOW();
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted;
END;
$$;

-- ----------------------------------------------------------------------------
-- 12. ENABLE SUPABASE REALTIME ON GAME TABLES
-- ----------------------------------------------------------------------------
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

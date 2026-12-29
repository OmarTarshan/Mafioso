// ============================================================================
// Mafioso (مافيوسو) — Supabase Edge Function: generate-mafioso-case
// Calls Gemini 3.5 Flash Lite via x-goog-api-key, enforces Egyptian Arabic
// dialect, Anti-Giveaway Clues, and Strict Gender/Avatar Validation, applies
// 45s rate limit, validates JSON, and stores the case in public.cases.
// ============================================================================

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const MALE_AVATARS = new Set([
  "male_craftsman",
  "male_doctor",
  "male_suit",
  "male_elder",
  "male_young",
  "male_chef_worker",
]);

const FEMALE_AVATARS = new Set([
  "female_hijab_elder",
  "female_designer",
  "female_doctor",
  "female_business",
  "female_young",
  "female_homemaker",
]);

interface RoleItem {
  id: string;
  name: string;
  job: string;
  stance: string;
  gender: "male" | "female";
  avatar_key: string;
}

interface ClueItem {
  order: number;
  title: string;
  text: string;
}

interface GeneratedCase {
  title: string;
  crime_summary: string;
  victim: string;
  roles: RoleItem[];
  clues: ClueItem[];
  solution_story: string;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json; charset=utf-8" },
  });
}

function enforceGenderAvatar(role: RoleItem): RoleItem {
  const isFemale = role.gender === "female";
  if (isFemale) {
    if (!FEMALE_AVATARS.has(role.avatar_key)) {
      return { ...role, avatar_key: "female_young" };
    }
    return role;
  }
  if (!MALE_AVATARS.has(role.avatar_key)) {
    return { ...role, avatar_key: "male_young" };
  }
  return role;
}

function validateCasePayload(data: unknown): data is GeneratedCase {
  if (!data || typeof data !== "object") return false;
  const c = data as Record<string, unknown>;
  if (
    typeof c.title !== "string" ||
    c.title.trim().length < 3 ||
    typeof c.crime_summary !== "string" ||
    c.crime_summary.trim().length < 15 ||
    typeof c.victim !== "string" ||
    c.victim.trim().length < 2 ||
    typeof c.solution_story !== "string" ||
    c.solution_story.trim().length < 25
  ) {
    return false;
  }

  if (!Array.isArray(c.roles) || c.roles.length !== 8) return false;
  for (const r of c.roles) {
    if (
      !r ||
      typeof r !== "object" ||
      typeof (r as RoleItem).id !== "string" ||
      typeof (r as RoleItem).name !== "string" ||
      typeof (r as RoleItem).job !== "string" ||
      typeof (r as RoleItem).stance !== "string" ||
      ((r as RoleItem).gender !== "male" && (r as RoleItem).gender !== "female") ||
      typeof (r as RoleItem).avatar_key !== "string"
    ) {
      return false;
    }
  }

  if (!Array.isArray(c.clues) || c.clues.length !== 5) return false;
  for (const cl of c.clues) {
    if (
      !cl ||
      typeof cl !== "object" ||
      typeof (cl as ClueItem).order !== "number" ||
      typeof (cl as ClueItem).title !== "string" ||
      typeof (cl as ClueItem).text !== "string"
    ) {
      return false;
    }
  }
  return true;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!geminiApiKey || !supabaseUrl || !serviceRoleKey) {
      return jsonResponse({ error: "الخدمة غير مهيأة حالياً" }, 503);
    }

    const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false },
    });

    let userId: string | null = null;
    const authHeader = req.headers.get("Authorization");
    if (authHeader?.startsWith("Bearer ")) {
      const token = authHeader.slice(7);
      const { data: userData } = await supabaseAdmin.auth.getUser(token);
      userId = userData?.user?.id ?? null;
    }

    const body = await req.json().catch(() => ({}));
    const themeIdea =
      typeof body?.theme === "string" ? body.theme.trim().slice(0, 120) : "";

    if (userId) {
      const cutoff = new Date(Date.now() - 45_000).toISOString();
      const { data: recentCases } = await supabaseAdmin
        .from("cases")
        .select("id, created_at")
        .eq("created_by", userId)
        .eq("is_ai_generated", true)
        .gte("created_at", cutoff)
        .limit(1);

      if (recentCases && recentCases.length > 0) {
        return jsonResponse(
          { error: "استنى شوية قبل توليد قضية جديدة (45 ثانية بين كل قضية)" },
          429,
        );
      }
    }

    const themePrompt = themeIdea
      ? `فكرة أو مكان القضية المطلوب: "${themeIdea}".`
      : "اختر مكاناً مصرياً واقعياً ومشوقاً (مثل: فرح شعبي، مركب نيلي، عزبة قديمة، مصنع حلويات، أتيليه، عيادة تجميل، قهوة بلدي، أو فندق في إسكندرية).";

    const systemPrompt = `أنت كاتب قضايا بوليسية مصري محترف للعبة الاستنتاج الجماعي «مافيوسو».
اكتب قضية جديدة أصلية بالكامل باللهجة المصرية الطبيعية الشيك والمشوقة.

القواعد الصارمة (ممنوع كسر أي قاعدة):
1. أرجع JSON صالح فقط مطابق تماماً للهيكل المطلوب.
2. أنشئ بالضبط 8 شخصيات (roles) بمعرفات role_1 إلى role_8، لكل شخصية:
   - name: اسم مصري واقعي
   - job: شغلانة مصرية واضحة
   - stance: موقف من سطر أو سطرين يبرر وجودها ووجود دافع محتمل
   - gender: إجبارياً "male" أو "female"
   - avatar_key: إجبارياً يطابق الجنس بدقة:
     * لو gender="male" اختر فقط من: ["male_craftsman","male_doctor","male_suit","male_elder","male_young","male_chef_worker"]
     * لو gender="female" اختر فقط من: ["female_hijab_elder","female_designer","female_doctor","female_business","female_young","female_homemaker"]
3. أنشئ بالضبط 5 أدلة (clues) بترتيب 1 إلى 5 وعناوين "دليل 01" إلى "دليل 05".
4. قاعدة الأدلة غير الموجهة (Anti-Giveaway Clues — إلزامية 100%):
   - ممنوع تماماً ذكر أداة فريدة في وصف شخصية واحدة ثم ذكر نفس الأداة في دليل.
   - كل دليل لازم يكون حقيقة جنائية قصيرة وعامة ومحايدة يمكن ربطها منطقياً بشخصيتين أو أكثر.
5. solution_story: قصة الحل الكاملة المشوقة (3-4 سطور) تربط الأدلة بشكل ذكي ومفاجئ.

الهيكل المطلوب بالضبط:
{
  "title": "عنوان القضية القصير",
  "crime_summary": "ملخص الجريمة في سطرين بلهجة مصرية مشوقة",
  "victim": "اسم أو صفة الضحية",
  "roles": [
    { "id": "role_1", "name": "...", "job": "...", "stance": "...", "gender": "male", "avatar_key": "male_craftsman" }
  ],
  "clues": [
    { "order": 1, "title": "دليل 01", "text": "..." }
  ],
  "solution_story": "..."
}`;

    const geminiUrl =
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent";

    const geminiRes = await fetch(geminiUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": geminiApiKey,
      },
      body: JSON.stringify({
        contents: [
          {
            role: "user",
            parts: [{ text: `${systemPrompt}\n\n${themePrompt}` }],
          },
        ],
        generationConfig: {
          temperature: 0.9,
          responseMimeType: "application/json",
        },
      }),
    });

    if (!geminiRes.ok) {
      return jsonResponse({ error: "تعذر توليد القضية حالياً، جرب مرة تانية" }, 502);
    }

    const geminiJson = await geminiRes.json();
    const rawText =
      geminiJson?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";

    let parsed: unknown;
    try {
      parsed = JSON.parse(rawText);
    } catch {
      return jsonResponse({ error: "تعذر تجهيز ملف القضية، حاول مجدداً" }, 502);
    }

    if (!validateCasePayload(parsed)) {
      return jsonResponse({ error: "بيانات القضية غير مكتملة، جرب مرة تانية" }, 502);
    }

    const sanitizedRoles = parsed.roles.map(enforceGenderAvatar);

    const { data: inserted, error: insertError } = await supabaseAdmin
      .from("cases")
      .insert({
        title: parsed.title.trim(),
        crime_summary: parsed.crime_summary.trim(),
        victim: parsed.victim.trim(),
        roles: sanitizedRoles,
        clues: parsed.clues,
        solution_story: parsed.solution_story.trim(),
        is_ai_generated: true,
        created_by: userId,
      })
      .select("id, title, crime_summary, victim, roles, clues, solution_story, is_ai_generated")
      .single();

    if (insertError || !inserted) {
      return jsonResponse({ error: "تعذر حفظ القضية الجديدة" }, 500);
    }

    return jsonResponse({ case: inserted }, 200);
  } catch {
    return jsonResponse({ error: "حدث خطأ غير متوقع أثناء توليد القضية" }, 500);
  }
});

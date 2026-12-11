// Supabase Edge Function: extract-timetable
// Holds GEMINI_API_KEY securely as a server secret.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const PROMPT = `
Extract all weekly university class slots from this timetable image.
Return ONLY a JSON array of objects with these keys:
- "dayOfWeek": integer 1 (Monday) through 7 (Sunday)
- "start": 24-hour "HH:MM" string (e.g. "09:00", "13:30")
- "end": 24-hour "HH:MM" string (e.g. "10:00", "14:30")
- "subject": concise subject/course name string (exclude breaks/lunch)
- "teacher": optional teacher/professor name string (empty "" if not shown)
- "block": optional building/block string (empty "" if not shown)
- "room": optional room/class number string (empty "" if not shown)
If a cell spans multiple hours, use the full start-to-end range.
`;

async function findAvailableFlashModels(apiKey: string): Promise<string[]> {
  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models?key=${encodeURIComponent(apiKey)}`,
  );
  if (!res.ok) return [];
  const data = await res.json();
  const models: Array<{ name?: string; supportedGenerationMethods?: string[] }> =
    data.models ?? [];
  return models
    .filter((m) =>
      (m.name ?? "").includes("gemini") &&
      (m.name ?? "").includes("flash") &&
      (m.supportedGenerationMethods ?? []).includes("generateContent")
    )
    .map((m) => (m.name ?? "").replace("models/", ""))
    .sort((a, b) => b.localeCompare(a));
}

async function callGemini(
  model: string,
  apiKey: string,
  imageBase64: string,
  mimeType: string,
) {
  return await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [
          {
            parts: [
              { text: PROMPT },
              {
                inline_data: {
                  mime_type: mimeType || "image/jpeg",
                  data: imageBase64,
                },
              },
            ],
          },
        ],
        generationConfig: {
          responseMimeType: "application/json",
          temperature: 0.1,
        },
      }),
    },
  );
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Missing Authorization" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const geminiKey = Deno.env.get("GEMINI_API_KEY");
    if (!geminiKey) {
      return new Response(
        JSON.stringify({ error: "Server GEMINI_API_KEY not configured" }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const { imageBase64, mimeType } = await req.json();
    if (!imageBase64) {
      return new Response(JSON.stringify({ error: "imageBase64 is required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Max ~2 MB image payload (~2.8M base64 chars)
    if (typeof imageBase64 !== "string" || imageBase64.length > 2_800_000) {
      return new Response(
        JSON.stringify({ error: "Image too large (max 2 MB)." }),
        {
          status: 413,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // Enforce max 5 timetable scans per user in 24 hours
    const sinceIso = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
    const { count: scanCount } = await supabase
      .from("ai_scan_logs")
      .select("id", { count: "exact", head: true })
      .eq("user_id", user.id)
      .gte("created_at", sinceIso);
    if ((scanCount ?? 0) >= 5) {
      return new Response(
        JSON.stringify({
          error: "Daily limit reached (5 AI timetable scans per 24h).",
        }),
        {
          status: 429,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const tried: string[] = ["gemini-2.5-flash"];
    let geminiRes = await callGemini(
      "gemini-2.5-flash",
      geminiKey,
      imageBase64,
      mimeType,
    );
    let geminiJson = await geminiRes.json();

    if (!geminiRes.ok) {
      const candidates = await findAvailableFlashModels(geminiKey);
      // Prefer flash-lite / non-preview models first (less likely to hit 429/503)
      candidates.sort((a, b) => {
        const aScore = (a.includes("lite") ? 0 : 2) + (a.includes("preview") || a.includes("exp") ? 4 : 0);
        const bScore = (b.includes("lite") ? 0 : 2) + (b.includes("preview") || b.includes("exp") ? 4 : 0);
        return aScore !== bScore ? aScore - bScore : b.localeCompare(a);
      });
      for (const model of candidates) {
        if (tried.includes(model)) continue;
        tried.push(model);
        geminiRes = await callGemini(model, geminiKey, imageBase64, mimeType);
        geminiJson = await geminiRes.json();
        if (geminiRes.ok) break;
      }
    }

    if (!geminiRes.ok) {
      const groqKey = Deno.env.get("GROQ_API_KEY");
      if (groqKey) {
        const groqRes = await fetch(
          "https://api.groq.com/openai/v1/chat/completions",
          {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              "Authorization": `Bearer ${groqKey}`,
            },
            body: JSON.stringify({
              model: "meta-llama/llama-4-scout-17b-16e-instruct",
              temperature: 0.1,
              response_format: { type: "json_object" },
              messages: [
                {
                  role: "user",
                  content: [
                    {
                      type: "text",
                      text: `${PROMPT}\nReturn a JSON object: {"slots": [...]}`,
                    },
                    {
                      type: "image_url",
                      image_url: {
                        url: `data:${mimeType || "image/jpeg"};base64,${imageBase64}`,
                      },
                    },
                  ],
                },
              ],
            }),
          },
        );
        if (groqRes.ok) {
          const groqJson = await groqRes.json();
          const content = groqJson?.choices?.[0]?.message?.content ?? "{}";
          const parsed = JSON.parse(content);
          const slots = Array.isArray(parsed) ? parsed : (parsed.slots ?? []);
          return new Response(JSON.stringify({ slots }), {
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          });
        }
      }

      return new Response(
        JSON.stringify({
          error:
            `${geminiJson?.error?.message ?? "Gemini error"} (tried: ${tried.join(", ")})`,
        }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    let rawText: string = geminiJson?.candidates?.[0]?.content?.parts
      ?.map((p: { text?: string }) => p.text ?? "")
      .join("\n")
      .trim() ?? "[]";

    // Strip markdown code fences if present
    rawText = rawText
      .replace(/^```json\s*/i, "")
      .replace(/^```\s*/i, "")
      .replace(/```$/i, "")
      .trim();

    // Log successful scan for 24h rate limiting
    await supabase.from("ai_scan_logs").insert({ user_id: user.id });

    return new Response(JSON.stringify({ slots: JSON.parse(rawText) }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});

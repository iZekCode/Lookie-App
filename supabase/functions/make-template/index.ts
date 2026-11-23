import "@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "@supabase/supabase-js";
import { DRAW_RULES, drawFromIdea, drawFromPhoto } from "./prompts.ts";

// Turns a child's photo or words into a new picture to trace, with Gemini. The key lives only here.

const MODEL = Deno.env.get("GEMINI_MODEL") ?? "gemini-4-hydrogen";
const DAILY_LIMIT = Number(Deno.env.get("TEMPLATE_DAILY_LIMIT") ?? "2");
// The count starts again at midnight in Indonesia (WIB, UTC+7, no daylight saving).
const DAY_OFFSET_HOURS = Number(Deno.env.get("TEMPLATE_DAY_OFFSET_HOURS") ?? "7");
const MAX_PHOTO_BASE64 = 3_000_000;
const MAX_WORDS = 200;
const GEMINI_TIMEOUT_MS = Number(Deno.env.get("GEMINI_TIMEOUT_MS") ?? "120000");
const THINKING = Deno.env.get("GEMINI_THINKING") ?? "";

type Generated = { title: string; paths: string[]; eyes: number[][] };

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token) {
    return new Response("Unauthorized", { status: 401 });
  }

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });

  const { data: { user }, error: userError } = await admin.auth.getUser(token);
  if (userError || !user) {
    return new Response("Unauthorized", { status: 401 });
  }

  let body: { photo?: unknown; words?: unknown };
  try {
    body = await req.json();
  } catch {
    return new Response("Body must be JSON", { status: 400 });
  }
  const photo = typeof body.photo === "string" && body.photo.length > 0 ? body.photo : null;
  const words = typeof body.words === "string" ? body.words.trim().slice(0, MAX_WORDS) : "";
  if (!photo && !words) {
    return new Response("Send a photo or words", { status: 400 });
  }
  if (photo && photo.length > MAX_PHOTO_BASE64) {
    return new Response("Photo too large", { status: 413 });
  }

  const since = startOfToday(Date.now(), DAY_OFFSET_HOURS).toISOString();
  const { count, error: countError } = await admin
    .from("template_generations")
    .select("id", { count: "exact", head: true })
    .eq("user_id", user.id)
    .gte("created_at", since);
  if (countError) {
    return new Response("Could not check the limit", { status: 500 });
  }
  if ((count ?? 0) >= DAILY_LIMIT) {
    return new Response("Daily limit reached", { status: 429 });
  }
  const { data: logged, error: logError } = await admin.from("template_generations").insert({ user_id: user.id }).select("id").single();
  if (logError || !logged) {
    return new Response("Could not log the request", { status: 500 });
  }
  // With a limit this small, a request that fails on our side or at Gemini must not use up one of the child's tries.
  const refund = () => admin.from("template_generations").delete().eq("id", logged.id);

  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) {
    await refund();
    return new Response("Server is missing GEMINI_API_KEY", { status: 500 });
  }

  const started = Date.now();
  const kind = photo ? `photo ${Math.round(photo.length / 1024)} KB` : "words";
  try {
    const request = photo ? drawFromPhoto(words || null) : drawFromIdea(words);
    const reply = await gemini(key, DRAW_RULES, request, photo);
    const generated = parse(reply);
    if (!generated) {
      console.error(`make-template: ${kind}, reply was not a drawing after ${Date.now() - started} ms`);
      return new Response("The model reply was not a drawing", { status: 502 });
    }
    console.log(`make-template: ${kind}, ${generated.paths.length} paths in ${Date.now() - started} ms`);
    return Response.json(generated);
  } catch (error) {
    const message = error instanceof Error ? error.message : "unknown";
    await refund();
    if (error instanceof DOMException && error.name === "TimeoutError") {
      console.error(`make-template: ${kind}, Gemini took longer than ${GEMINI_TIMEOUT_MS} ms`);
      return new Response("The model took too long", { status: 504 });
    }
    console.error(`make-template: ${kind}, failed after ${Date.now() - started} ms: ${message}`);
    return new Response(`Model call failed: ${message}`, { status: 502 });
  }
});

// The moment the current day began, in a zone that is `offsetHours` ahead of UTC.
function startOfToday(now: number, offsetHours: number): Date {
  const shift = offsetHours * 60 * 60 * 1000;
  const day = 24 * 60 * 60 * 1000;
  return new Date(Math.floor((now + shift) / day) * day - shift);
}

// One generateContent call with the model's own default thinking; returns the reply text without thoughts.
async function gemini(key: string, system: string, text: string, photo: string | null): Promise<string> {
  const parts: unknown[] = [{ text }];
  if (photo) parts.push({ inlineData: { mimeType: "image/jpeg", data: photo } });
  const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "x-goog-api-key": key },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: system }] },
      contents: [{ role: "user", parts }],
      generationConfig: {
        responseMimeType: "application/json",
        temperature: 0.4,
        ...(THINKING ? { thinkingConfig: { thinkingLevel: THINKING } } : {}),
      },
    }),
    signal: AbortSignal.timeout(GEMINI_TIMEOUT_MS),
  });
  if (!response.ok) {
    throw new Error(`Gemini HTTP ${response.status}: ${(await response.text()).slice(0, 200)}`);
  }
  const data = await response.json();
  const usage = data?.usageMetadata ?? {};
  console.log(`make-template: tokens in ${usage.promptTokenCount} / out ${usage.candidatesTokenCount} / think ${usage.thoughtsTokenCount ?? 0}`);
  const replyParts: { text?: string; thought?: boolean }[] = data?.candidates?.[0]?.content?.parts ?? [];
  return replyParts.filter((p) => !p.thought).map((p) => p.text ?? "").join("");
}

// Keeps only the fields the app reads, with sane sizes; the app cleans the path text itself.
function parse(text: string): Generated | null {
  const start = text.indexOf("{");
  const end = text.lastIndexOf("}");
  if (start < 0 || end <= start) return null;
  let object: Record<string, unknown>;
  try {
    object = JSON.parse(text.slice(start, end + 1));
  } catch {
    return null;
  }
  const title = typeof object.title === "string" ? object.title.trim().slice(0, 40) : "";
  const paths = Array.isArray(object.paths)
    ? object.paths.filter((p): p is string => typeof p === "string" && p.length <= 8000).slice(0, 20)
    : [];
  const eyes = Array.isArray(object.eyes)
    ? object.eyes
      .filter((e): e is number[] => Array.isArray(e) && e.length === 2 && e.every((n) => typeof n === "number"))
      .slice(0, 4)
    : [];
  if (paths.length === 0) return null;
  return { title: title || "Gambarku", paths, eyes };
}

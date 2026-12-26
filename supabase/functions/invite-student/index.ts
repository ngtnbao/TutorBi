import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const allowedOrigins = new Set([
  "https://ngtnbao.github.io",
  "http://localhost:8000",
]);

function response(body: Record<string, unknown>, status: number, origin: string | null) {
  const headers = new Headers({ "Content-Type": "application/json" });
  if (origin && allowedOrigins.has(origin)) {
    headers.set("Access-Control-Allow-Origin", origin);
    headers.set("Vary", "Origin");
  }
  return new Response(JSON.stringify(body), { status, headers });
}

function validBand(value: unknown, optional = false): value is number | null {
  if (optional && (value === null || value === undefined || value === "")) return true;
  return typeof value === "number" && value >= 0 && value <= 9 && value * 2 === Math.trunc(value * 2);
}

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  if (request.method === "OPTIONS") {
    if (!origin || !allowedOrigins.has(origin)) return new Response(null, { status: 403 });
    return new Response(null, {
      status: 204,
      headers: {
        "Access-Control-Allow-Origin": origin,
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
        "Access-Control-Max-Age": "600",
        Vary: "Origin",
      },
    });
  }
  if (request.method !== "POST") return response({ error: "Method not allowed" }, 405, origin);
  if (!origin || !allowedOrigins.has(origin)) return response({ error: "Origin not allowed" }, 403, origin);

  const authHeader = request.headers.get("authorization");
  if (!authHeader?.startsWith("Bearer ")) return response({ error: "Sign in required" }, 401, origin);
  const projectUrl = Deno.env.get("SUPABASE_URL");
  const publishableKeys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}");
  const secretKeys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
  const publishableKey = publishableKeys.default;
  const secretKey = secretKeys.default;
  if (!projectUrl || !publishableKey || !secretKey) {
    return response({ error: "Invitation service is not configured" }, 503, origin);
  }

  let body: Record<string, unknown>;
  try { body = await request.json(); }
  catch { return response({ error: "Invalid request body" }, 400, origin); }
  const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
  const fullName = typeof body.full_name === "string" ? body.full_name.trim() : "";
  const targets = {
    target_overall: body.target_overall,
    target_reading: body.target_reading ?? null,
    target_listening: body.target_listening ?? null,
    target_writing: body.target_writing ?? null,
    target_speaking: body.target_speaking ?? null,
  };
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) {
    return response({ error: "Enter a valid email address" }, 400, origin);
  }
  if (!fullName || fullName.length > 120) return response({ error: "Enter a name up to 120 characters" }, 400, origin);
  if (!validBand(targets.target_overall) ||
      !validBand(targets.target_reading, true) ||
      !validBand(targets.target_listening, true) ||
      !validBand(targets.target_writing, true) ||
      !validBand(targets.target_speaking, true)) {
    return response({ error: "Targets must use IELTS bands from 0 to 9 in half-band steps" }, 400, origin);
  }

  const baseHeaders = { apikey: publishableKey, Authorization: authHeader, "Content-Type": "application/json" };
  const membershipResponse = await fetch(`${projectUrl}/rest/v1/current_workspace_context?select=workspace_id,role`, {
    headers: baseHeaders,
  });
  if (!membershipResponse.ok) return response({ error: "Could not verify workspace access" }, 502, origin);
  const memberships = await membershipResponse.json();
  const tutorMembership = Array.isArray(memberships)
    ? memberships.find((membership) => membership.role === "tutor")
    : null;
  if (!tutorMembership) return response({ error: "Only a workspace tutor can invite students" }, 403, origin);

  const duplicateUrl = new URL(`${projectUrl}/rest/v1/student_profiles`);
  duplicateUrl.search = new URLSearchParams({
    select: "user_id",
    workspace_id: `eq.${tutorMembership.workspace_id}`,
    email: `eq.${email}`,
    limit: "1",
  }).toString();
  const duplicateResponse = await fetch(duplicateUrl, { headers: baseHeaders });
  if (!duplicateResponse.ok) return response({ error: "Could not check existing student accounts" }, 502, origin);
  if ((await duplicateResponse.json()).length) return response({ error: "This student is already in your workspace" }, 409, origin);

  const siteUrl = origin === "https://ngtnbao.github.io" ? `${origin}/TutorBi/` : `${origin}/`;
  const inviteUrl = new URL(`${projectUrl}/auth/v1/invite`);
  inviteUrl.searchParams.set("redirect_to", siteUrl);
  const inviteResponse = await fetch(inviteUrl, {
    method: "POST",
    headers: { apikey: secretKey, "Content-Type": "application/json" },
    body: JSON.stringify({ email, data: { full_name: fullName } }),
  });
  const invitedUser = await inviteResponse.json().catch(() => null);
  if (!inviteResponse.ok || !invitedUser?.id) {
    return response({ error: "Supabase could not send this invitation. Check whether the email is already registered and review Auth email settings." }, 409, origin);
  }

  const registrationResponse = await fetch(`${projectUrl}/rest/v1/rpc/register_invited_student`, {
    method: "POST",
    headers: { apikey: secretKey, "Content-Type": "application/json" },
    body: JSON.stringify({
      _workspace_id: tutorMembership.workspace_id,
      _user_id: invitedUser.id,
      _email: email,
      _full_name: fullName,
      ...Object.fromEntries(Object.entries(targets).map(([key, value]) => [`_${key}`, value])),
    }),
  });
  if (!registrationResponse.ok) {
    // Auth may already have sent the email. Never log the email, auth response,
    // or tokens; show the tutor a generic recovery instruction instead.
    return response({ error: "The invite email was sent, but profile setup did not finish. Check the Auth user before retrying." }, 502, origin);
  }
  return response({ ok: true, email }, 200, origin);
});

import { createClient } from "npm:@supabase/supabase-js@2";
import { importPKCS8, SignJWT } from "npm:jose@5";

const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

async function googleToken(sa: { client_email: string; private_key: string }) {
  const now = Math.floor(Date.now() / 1000);
  const jwt = await new SignJWT({ scope: "https://www.googleapis.com/auth/firebase.messaging" })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(sa.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(await importPKCS8(sa.private_key, "RS256"));
  const r = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: jwt }),
  });
  if (!r.ok) throw new Error(`token Google: ${r.status} ${await r.text()}`);
  return (await r.json()).access_token as string;
}

Deno.serve(async (req) => {
  const { data: cfg, error } = await sb.rpc("push_config");
  if (error || !cfg?.hook) return new Response("configuração ausente", { status: 500 });
  if (req.headers.get("x-hook-secret") !== cfg.hook) return new Response("proibido", { status: 403 });
  if (!cfg.sa) return new Response("chave do Firebase ainda não cadastrada no Vault", { status: 500 });

  const alert = await req.json() as { id: number; humidity: number; humidity_limit: number };
  const sa = JSON.parse(cfg.sa);
  const access = await googleToken(sa);
  const { data: tokens } = await sb.from("push_tokens").select("token");

  const ur = alert.humidity.toFixed(1).replace(".", ",");
  let enviados = 0;
  for (const { token } of tokens ?? []) {
    const r = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
      method: "POST",
      headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        message: {
          token,
          notification: {
            title: "Umidade acima do limite",
            body: `UR ${ur} % no armazém (limite ${alert.humidity_limit} %). Toque para ver.`,
          },
          data: { alert_id: String(alert.id) },
          android: { priority: "high", notification: { channel_id: "alertas_umidade" } },
        },
      }),
    });
    if (r.ok) enviados++;
    else if (r.status === 404 || (r.status === 400 && (await r.text()).includes("UNREGISTERED"))) {
      await sb.from("push_tokens").delete().eq("token", token);
    }
  }
  return Response.json({ enviados, total: tokens?.length ?? 0 });
});

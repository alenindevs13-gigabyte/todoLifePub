export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/health") {
      return json(200, { ok: true });
    }

    if (request.method !== "POST" || url.pathname !== "/events") {
      return json(404, { ok: false, error: "not_found" });
    }

    const expectedKey = (env.ANALYTICS_API_KEY ?? "").trim();
    if (expectedKey.length > 0) {
      const got = (request.headers.get("x-analytics-key") ?? "").trim();
      if (got !== expectedKey) {
        return json(401, { ok: false, error: "unauthorized" });
      }
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return json(400, { ok: false, error: "invalid_json" });
    }

    const name = typeof body?.name === "string" ? body.name.trim() : "";
    if (!name) return json(400, { ok: false, error: "missing_name" });

    const ts = typeof body?.ts === "string" ? body.ts : new Date().toISOString();
    const appVersion = typeof body?.appVersion === "string" ? body.appVersion : null;
    const platform = typeof body?.platform === "string" ? body.platform : null;
    const paramsJson = body?.params == null ? null : JSON.stringify(body.params);

    await env.DB.prepare(
      "INSERT INTO events (ts, name, app_version, platform, params_json) VALUES (?, ?, ?, ?, ?)"
    )
      .bind(ts, name, appVersion, platform, paramsJson)
      .run();

    // Data minimization: keep analytics for 30 days.
    await env.DB.prepare("DELETE FROM events WHERE ts < datetime('now', '-30 days')").run();

    return json(200, { ok: true });
  },
};

function json(status, body) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

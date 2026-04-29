type Env = {
  DB: D1Database;
  BUGREPORT_API_KEY?: string;
};

function json(status: number, body: unknown, headers: HeadersInit = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      ...headers,
    },
  });
}

function bad(status: number, message: string) {
  return json(status, { ok: false, error: message });
}

function uuidLike() {
  // good enough for an id (no crypto dependency needed)
  return `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`;
}

function checkApiKey(req: Request, env: Env) {
  const expectedKey = (env.BUGREPORT_API_KEY ?? "").trim();
  if (expectedKey.length === 0) return true;
  const got = (req.headers.get("x-bugreport-key") ?? "").trim();
  return got === expectedKey;
}

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const url = new URL(req.url);

    if (req.method === "GET" && url.pathname === "/health") {
      return json(200, { ok: true });
    }

    if (req.method !== "POST" || (url.pathname !== "/bugreport" && url.pathname !== "/support")) {
      return bad(404, "not_found");
    }

    if (!checkApiKey(req, env)) return bad(401, "unauthorized");

    let body: any;
    try {
      body = await req.json();
    } catch {
      return bad(400, "invalid_json");
    }

    if (url.pathname === "/support") {
      const message = typeof body?.message === "string" ? body.message.trim() : "";
      if (!message) return bad(400, "missing_message");

      const createdAt = typeof body?.ts === "string" ? body.ts : new Date().toISOString();
      const appVersion = typeof body?.appVersion === "string" ? body.appVersion : null;
      const platform = typeof body?.platform === "string" ? body.platform : null;
      const locale = typeof body?.locale === "string" ? body.locale : null;
      const attachment = body?.attachment && typeof body.attachment === "object" ? body.attachment : null;
      const attachmentKind = typeof attachment?.kind === "string" ? attachment.kind : null;
      const attachmentFileName = typeof attachment?.fileName === "string" ? attachment.fileName : null;
      const attachmentMimeType = typeof attachment?.mimeType === "string" ? attachment.mimeType : null;
      const attachmentSizeBytes = typeof attachment?.sizeBytes === "number" ? Math.trunc(attachment.sizeBytes) : null;
      const attachmentBase64 = typeof attachment?.base64Data === "string" ? attachment.base64Data : null;

      const id = uuidLike();
      await env.DB.prepare(
        "INSERT INTO support_messages (id, created_at, app_version, platform, locale, message, attachment_kind, attachment_file_name, attachment_mime_type, attachment_size_bytes, attachment_base64) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
      )
        .bind(
          id,
          createdAt,
          appVersion,
          platform,
          locale,
          message,
          attachmentKind,
          attachmentFileName,
          attachmentMimeType,
          attachmentSizeBytes,
          attachmentBase64
        )
        .run();

      return json(200, { ok: true, id });
    }

    const report = typeof body?.report === "string" ? body.report.trim() : "";
    if (!report) return bad(400, "missing_report");

    const createdAt = typeof body?.ts === "string" ? body.ts : new Date().toISOString();
    const appVersion = typeof body?.appVersion === "string" ? body.appVersion : null;
    const platform = typeof body?.platform === "string" ? body.platform : null;

    const id = uuidLike();
    await env.DB.prepare(
      "INSERT INTO bug_reports (id, created_at, app_version, platform, report) VALUES (?, ?, ?, ?, ?)"
    )
      .bind(id, createdAt, appVersion, platform, report)
      .run();

    return json(200, { ok: true, id });
  },
};


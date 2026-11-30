import { beforeEach, describe, expect, it, jest } from "@jest/globals";

import { apiHeaders, configureApi, request, type ApiSession } from "@/shared/api";

const problemJson = { "content-type": "application/problem+json" };
const onUnauthorized = jest.fn<ApiSession["onUnauthorized"]>();

function session(overrides: Partial<ApiSession> = {}): ApiSession {
  return { token: () => null, language: () => "es", tenant: () => null, onUnauthorized, ...overrides };
}

function failed(status: number, body: unknown, headers: Record<string, string> = problemJson) {
  return Promise.resolve({ error: body, response: new Response(null, { status, headers }) });
}

beforeEach(() => {
  onUnauthorized.mockClear();
  configureApi(session());
});

describe("apiHeaders", () => {
  it("sends the token, the language and the active space", async () => {
    configureApi(session({ token: async () => "t0k3n", tenant: () => "42" }));

    expect(await apiHeaders()).toEqual({ Authorization: "Bearer t0k3n", "Accept-Language": "es", "X-Tenant-Id": "42" });
  });

  it("sends no X-Tenant-Id without a space, and no Authorization without a session", async () => {
    expect(await apiHeaders()).toEqual({ "Accept-Language": "es" });
  });
});

describe("request", () => {
  it("returns the data of a successful call", async () => {
    const result = await request(Promise.resolve({ data: { id: 1 }, response: new Response(null, { status: 200 }) }));

    expect(result).toEqual({ ok: true, data: { id: 1 } });
  });

  it("reads problem+json and keeps the code and the literal detail", async () => {
    const problem = {
      type: "https://example.test/problems/demo-not-found",
      title: "Not Found",
      status: 404,
      detail: "No existe la demo 7.",
      code: "DEMO_NOT_FOUND",
    };

    const result = await request(failed(404, problem));

    expect(result).toEqual({
      ok: false,
      error: {
        class: "user",
        status: 404,
        code: "DEMO_NOT_FOUND",
        detail: "No existe la demo 7.",
        problem,
        retry: false,
      },
    });
  });

  it("keeps the per-field errors of a 422 VALIDATION_FAILED", async () => {
    const problem = {
      type: "about:blank",
      title: "Unprocessable Content",
      status: 422,
      detail: "Los datos no son válidos.",
      code: "VALIDATION_FAILED",
      errors: { email: ["El correo no es válido."], "items.0.name": ["Obligatorio.", "Demasiado corto."] },
    };

    const result = await request(failed(422, problem));

    expect(result.ok ? null : result.error.problem?.errors).toEqual(problem.errors);
  });

  it("classifies by status: 401 is session, 5xx server with retry, 429 server without retry", async () => {
    const codes = async (status: number) => {
      const result = await request(failed(status, { title: "x", status, code: "x" }));
      return result.ok ? null : [result.error.class, result.error.retry];
    };

    expect(await codes(401)).toEqual(["session", false]);
    expect(await codes(503)).toEqual(["server", true]);
    expect(await codes(429)).toEqual(["server", false]);
  });

  it("tells the session about a 401, and only about a 401", async () => {
    await request(failed(403, { title: "Forbidden", status: 403, code: "FORBIDDEN" }));
    expect(onUnauthorized).not.toHaveBeenCalled();

    await request(failed(401, { title: "Unauthorized", status: 401, code: "UNAUTHENTICATED" }));
    expect(onUnauthorized).toHaveBeenCalledTimes(1);
  });

  it("gives no code when the body is not problem+json", async () => {
    const result = await request(failed(422, { code: "looks_like_one" }, { "content-type": "application/json" }));

    expect(result.ok).toBe(false);
    expect(result.ok ? null : result.error.code).toBeNull();
  });

  it("turns a network failure into a retriable server error", async () => {
    const result = await request(Promise.reject(new TypeError("Network request failed")));

    expect(result).toEqual({
      ok: false,
      error: { class: "server", status: null, code: null, detail: null, problem: null, retry: true },
    });
  });
});

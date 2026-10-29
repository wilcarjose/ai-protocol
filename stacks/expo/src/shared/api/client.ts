// The only HTTP client (.ai/RULES.md §Una sola capa HTTP).
//
// Its types come from the contract: schema.d.ts is generated from docs/contract/openapi.json by
// `sh bin/contract.sh` and never edited by hand. It is the only place that sets the headers every request carries
// (.ai/rules/contrato.md §El cliente y sus cabeceras), from what the project registers with configureApi.
import createClient from "openapi-fetch";
import { z } from "zod";

import { networkError, toApiError, type ApiError } from "./errors";
import type { paths } from "./schema";

const env = z.object({ EXPO_PUBLIC_API_URL: z.string().default("") }).parse({
  EXPO_PUBLIC_API_URL: process.env.EXPO_PUBLIC_API_URL,
});

// What the client asks the project for on each request. Each provider returns null when there is nothing to send.
export type ApiSession = {
  // The Bearer token, read from expo-secure-store; null without a session. Never logged.
  token: () => string | null | Promise<string | null>;
  // The language of the app, for the backend messages.
  language: () => string | null;
  // The active space; null when there is none, and then X-Tenant-Id is not sent.
  tenant: () => string | null;
  // A 401 ended the session: the project deletes the token and goes to the sign-in.
  onUnauthorized: () => void;
};

let session: ApiSession = {
  token: () => null,
  language: () => null,
  tenant: () => null,
  onUnauthorized: () => {},
};

// configureApi registers the session of the project, once, in the root layout.
export function configureApi(providers: ApiSession): void {
  session = providers;
}

// apiHeaders gives the headers of a request to the API: the client sets them on each one, and whatever else talks to
// the API (an expo-image source) takes them from here.
export async function apiHeaders(): Promise<Record<string, string>> {
  const headers: Record<string, string> = {};
  const token = await session.token();
  if (token) headers.Authorization = `Bearer ${token}`;
  const language = session.language();
  if (language) headers["Accept-Language"] = language;
  const tenant = session.tenant();
  if (tenant) headers["X-Tenant-Id"] = tenant;
  return headers;
}

export const api = createClient<paths>({ baseUrl: env.EXPO_PUBLIC_API_URL });

api.use({
  async onRequest({ request }) {
    for (const [name, value] of Object.entries(await apiHeaders())) request.headers.set(name, value);
    return request;
  },
});

export type ApiResult<T> = { ok: true; data: T } | { ok: false; error: ApiError };

// An openapi-fetch call resolves to `{ data, response }` on success and `{ error, response }` otherwise (`error` is
// the parsed body). Success<R> is the type of `data` in the success member only: inferring it from the whole union
// would add the `undefined` of the error member.
type Success<R> = R extends { data: infer D; error?: never } ? D : never;

function succeeded<R extends { response: Response }>(result: R): result is R & { data: Success<R> } {
  return "data" in result && result.response.ok;
}

// request never throws: the call's result or its error, as data. A 401 also tells the session (onUnauthorized).
//
//   const result = await request(api.GET("/demos/{id}", { params: { path: { id } } }));
//   if (!result.ok && result.error.code === "DEMO_NOT_FOUND") …
export async function request<R extends { response: Response }>(call: Promise<R>): Promise<ApiResult<Success<R>>> {
  let result: R;
  try {
    result = await call;
  } catch {
    return { ok: false, error: networkError() };
  }
  if (succeeded(result)) return { ok: true, data: result.data };
  const error = toApiError(result.response, "error" in result ? result.error : undefined);
  if (error.class === "session") session.onUnauthorized();
  return { ok: false, error };
}

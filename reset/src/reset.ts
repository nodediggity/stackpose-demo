/**
 * Puts the demo's Auth0 tenant back as it should be each day: the one demo user, with the published password, no
 * blocks, and no refresh tokens from yesterday; and no other users. Sign-up is off, so there should be none,
 * but any that appear are removed.
 */

export type Settings = {
  readonly domain: string;
  readonly clientId: string;
  readonly clientSecret: string;
  readonly demoEmail: string;
  readonly demoPassword: string;
};

export type Report = { readonly demoUser: 'reset' | 'created'; readonly deleted: number };

type Fetch = (input: string | URL, init?: RequestInit) => Promise<Response>;
type User = { readonly user_id: string; readonly email?: string };

/** The only tenant this resets, so a wrong secret can never delete another tenant's users. */
const demoTenant = 'stackpose-demo.eu.auth0.com';
const connection = 'Username-Password-Authentication';
const pageSize = 100;

export async function reset(settings: Settings, fetch: Fetch): Promise<Report> {
  if (settings.domain !== demoTenant) throw new Error(`this script only resets ${demoTenant}, not ${settings.domain}`);
  const api = await managementApi(settings, fetch);

  let demo: User | undefined;
  let deleted = 0;
  for (const user of await allUsers(api)) {
    if (user.email === settings.demoEmail) {
      demo = user;
    } else {
      await api('DELETE', `/users/${encodeURIComponent(user.user_id)}`);
      deleted += 1;
    }
  }

  if (demo === undefined) {
    await api('POST', '/users', { connection, email: settings.demoEmail, password: settings.demoPassword, name: 'Demo user', email_verified: true, verify_email: false });
    return { demoUser: 'created', deleted };
  }

  const id = encodeURIComponent(demo.user_id);
  await api('PATCH', `/users/${id}`, { password: settings.demoPassword, blocked: false });
  // Brute-force blocks are kept apart from `blocked`.
  await api('DELETE', `/user-blocks/${id}`);
  // So a token taken from the demo app yesterday can't be renewed today. Auth0's free plan has no endpoint that
  // revokes a user's refresh tokens at once, so each is deleted as a device credential.
  const refreshTokens = (await api('GET', `/device-credentials?user_id=${id}&type=refresh_token`)) as { id: string }[];
  for (const credential of refreshTokens) {
    await api('DELETE', `/device-credentials/${encodeURIComponent(credential.id)}`);
  }
  return { demoUser: 'reset', deleted };
}

type Api = (method: string, path: string, body?: unknown) => Promise<unknown>;

async function managementApi(settings: Settings, fetch: Fetch): Promise<Api> {
  const base = `https://${settings.domain}`;
  const tokenResponse = await fetch(`${base}/oauth/token`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ grant_type: 'client_credentials', client_id: settings.clientId, client_secret: settings.clientSecret, audience: `${base}/api/v2/` }),
  });
  if (!tokenResponse.ok) throw new Error(`POST /oauth/token answered ${tokenResponse.status}`);
  const { access_token: token } = (await tokenResponse.json()) as { access_token: string };

  return async (method, path, body) => {
    const response = await fetch(`${base}/api/v2${path}`, {
      method,
      headers: { authorization: `Bearer ${token}`, ...(body === undefined ? {} : { 'content-type': 'application/json' }) },
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
    });
    // The path and status say what failed; the answer's body can't hold the token, so its message is safe to show.
    if (!response.ok) throw new Error(`${method} /api/v2${path} answered ${response.status}: ${(await response.text()).slice(0, 200)}`);
    return response.status === 204 ? undefined : response.json();
  };
}

async function allUsers(api: Api): Promise<User[]> {
  const users: User[] = [];
  for (let page = 0; ; page += 1) {
    const batch = (await api('GET', `/users?fields=user_id,email&per_page=${pageSize}&page=${page}`)) as User[];
    users.push(...batch);
    if (batch.length < pageSize) return users;
  }
}

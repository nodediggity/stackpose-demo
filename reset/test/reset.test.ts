import assert from 'node:assert/strict';
import { test } from 'node:test';
import { reset, type Settings } from '../src/reset.ts';

const settings: Settings = {
  domain: 'stackpose-demo.eu.auth0.com',
  clientId: 'id',
  clientSecret: 'secret',
  demoEmail: 'demo@stackpose.dev',
  demoPassword: 'stackpose-demo-2026',
};

type Call = { method: string; path: string; body?: unknown };

/** A fake Auth0: answers each call from `users`, and records what was asked. */
function fakeAuth0(users: { user_id: string; email: string }[]) {
  const calls: Call[] = [];
  const fetch = async (input: string | URL, init?: RequestInit): Promise<Response> => {
    const url = new URL(input);
    const method = init?.method ?? 'GET';
    const body = init?.body === undefined ? undefined : JSON.parse(String(init.body));
    calls.push({ method, path: url.pathname + url.search, body });
    if (url.pathname === '/oauth/token') return Response.json({ access_token: 'mgmt-token', expires_in: 86400 });
    if (method === 'GET' && url.pathname === '/api/v2/users') {
      const page = Number(url.searchParams.get('page'));
      return Response.json(page === 0 ? users : []);
    }
    if (method === 'POST' && url.pathname === '/api/v2/users') return Response.json({ user_id: 'auth0|new', email: body.email }, { status: 201 });
    if (method === 'GET' && url.pathname === '/api/v2/device-credentials') return Response.json([{ id: 'dcr_1' }, { id: 'dcr_2' }]);
    return new Response(null, { status: 204 });
  };
  return { fetch, calls };
}

const changes = (calls: Call[]) => calls.filter((call) => call.method !== 'GET' && call.path !== '/oauth/token');

test('refuses any tenant but the demo one, before asking for a token', async () => {
  const auth0 = fakeAuth0([]);
  await assert.rejects(reset({ ...settings, domain: 'everydayswift-development.eu.auth0.com' }, auth0.fetch), /only resets stackpose-demo\.eu\.auth0\.com/);
  assert.deepEqual(auth0.calls, []);
});

test('signs in to the Management API with client credentials for this tenant', async () => {
  const auth0 = fakeAuth0([{ user_id: 'auth0|demo', email: 'demo@stackpose.dev' }]);
  await reset(settings, auth0.fetch);
  assert.deepEqual(auth0.calls[0], {
    method: 'POST',
    path: '/oauth/token',
    body: { grant_type: 'client_credentials', client_id: 'id', client_secret: 'secret', audience: 'https://stackpose-demo.eu.auth0.com/api/v2/' },
  });
});

test("puts the demo user's password back, unblocks it, and revokes its refresh tokens", async () => {
  const auth0 = fakeAuth0([{ user_id: 'auth0|demo', email: 'demo@stackpose.dev' }]);

  const report = await reset(settings, auth0.fetch);

  assert.deepEqual(changes(auth0.calls), [
    { method: 'PATCH', path: '/api/v2/users/auth0%7Cdemo', body: { password: 'stackpose-demo-2026', blocked: false } },
    { method: 'DELETE', path: '/api/v2/user-blocks/auth0%7Cdemo', body: undefined },
    { method: 'DELETE', path: '/api/v2/device-credentials/dcr_1', body: undefined },
    { method: 'DELETE', path: '/api/v2/device-credentials/dcr_2', body: undefined },
  ]);
  assert.ok(auth0.calls.some((call) => call.method === 'GET' && call.path === '/api/v2/device-credentials?user_id=auth0%7Cdemo&type=refresh_token'));
  assert.deepEqual(report, { demoUser: 'reset', deleted: 0 });
});

test('deletes every user but the demo user', async () => {
  const auth0 = fakeAuth0([
    { user_id: 'auth0|demo', email: 'demo@stackpose.dev' },
    { user_id: 'auth0|other', email: 'someone@example.com' },
  ]);

  const report = await reset(settings, auth0.fetch);

  assert.ok(changes(auth0.calls).some((call) => call.method === 'DELETE' && call.path === '/api/v2/users/auth0%7Cother'));
  assert.ok(!changes(auth0.calls).some((call) => call.method === 'DELETE' && call.path === '/api/v2/users/auth0%7Cdemo'));
  assert.equal(report.deleted, 1);
});

test('makes the demo user again when it has gone', async () => {
  const auth0 = fakeAuth0([]);

  const report = await reset(settings, auth0.fetch);

  assert.deepEqual(changes(auth0.calls)[0], {
    method: 'POST',
    path: '/api/v2/users',
    body: { connection: 'Username-Password-Authentication', email: 'demo@stackpose.dev', password: 'stackpose-demo-2026', name: 'Demo user', email_verified: true, verify_email: false },
  });
  assert.equal(report.demoUser, 'created');
});

test('reads every page of users, so none are missed', async () => {
  const calls: string[] = [];
  const fetch = async (input: string | URL, init?: RequestInit): Promise<Response> => {
    const url = new URL(input);
    calls.push(`${init?.method ?? 'GET'} ${url.pathname}${url.search}`);
    if (url.pathname === '/oauth/token') return Response.json({ access_token: 't' });
    if (url.pathname === '/api/v2/users' && (init?.method ?? 'GET') === 'GET') {
      const page = Number(url.searchParams.get('page'));
      if (page === 0) return Response.json(Array.from({ length: 100 }, (_, i) => ({ user_id: `auth0|u${i}`, email: `u${i}@example.com` })));
      if (page === 1) return Response.json([{ user_id: 'auth0|demo', email: 'demo@stackpose.dev' }]);
      return Response.json([]);
    }
    if (url.pathname === '/api/v2/device-credentials') return Response.json([]);
    return new Response(null, { status: 204 });
  };

  const report = await reset(settings, fetch);

  assert.equal(report.deleted, 100);
  assert.equal(report.demoUser, 'reset');
});

test('stops on a failed call, saying which, and never prints the token', async () => {
  const fetch = async (input: string | URL): Promise<Response> => {
    const url = new URL(input);
    if (url.pathname === '/oauth/token') return Response.json({ access_token: 'mgmt-token' });
    return new Response('{"message":"Insufficient scope"}', { status: 403 });
  };

  await assert.rejects(reset(settings, fetch), (error: Error) => {
    assert.match(error.message, /GET \/api\/v2\/users.* answered 403/);
    assert.doesNotMatch(error.message, /mgmt-token|secret/);
    return true;
  });
});

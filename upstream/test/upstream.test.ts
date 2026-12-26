import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createUpstream, type UpstreamOptions } from '../src/upstream.ts';

const noToken = async () => undefined;

function upstream(more: Partial<UpstreamOptions> = {}) {
  const slept: number[] = [];
  const handle = createUpstream({
    checkServiceToken: noToken,
    checkUserToken: noToken,
    now: () => new Date('2026-12-26T12:00:00Z'),
    sleep: async (ms) => void slept.push(ms),
    ...more,
  });
  const get = async (path: string, headers: Record<string, string> = {}) => {
    const response = await handle(new Request(`https://upstream.stackpose.dev${path}`, { headers }));
    return { status: response.status, body: (await response.json()) as any };
  };
  return { get, slept };
}

test('users and orders are the same each time, with more fields than a screen needs', async () => {
  const { get } = upstream();
  const first = await get('/users/1');
  assert.equal(first.status, 200);
  assert.equal(first.body.name, 'Ada Lovelace');
  assert.ok(Object.keys(first.body).length > 8);
  assert.deepEqual((await get('/users/1/orders')).body, (await get('/users/1/orders')).body);
  assert.equal((await get('/users/1/orders')).body.length, 3);
});

test('a product carries when it was made and the call number, so a cached copy can be told from a fresh one', async () => {
  const { get } = upstream();
  const first = await get('/catalog/products/2');
  const second = await get('/catalog/products/2');
  assert.equal(first.body.name, 'Rain jacket');
  assert.equal(first.body.madeAt, '2026-12-26T12:00:00.000Z');
  assert.equal(second.body.call, first.body.call + 1);
  assert.equal((await get('/catalog/products/9')).status, 404);
  assert.equal((await get('/catalog/products/02')).status, 404);
});

test('mode makes an endpoint slow, fail, or fail once for each key', async () => {
  const { get, slept } = upstream({ slowMs: 3000 });
  assert.equal((await get('/reviews/1')).status, 200);
  assert.equal((await get('/reviews/1?mode=fail')).status, 503);
  assert.equal((await get('/recommendations?mode=slow')).status, 200);
  assert.deepEqual(slept, [3000]);
  assert.equal((await get('/inventory/1?mode=flaky&key=a')).status, 503);
  assert.equal((await get('/inventory/1?mode=flaky&key=a')).status, 200);
  assert.equal((await get('/inventory/1?mode=flaky&key=b')).status, 503);
});

test('the partner catalog answers only with a service token', async () => {
  const { get } = upstream({ checkServiceToken: async (request) => (request.headers.get('authorization') === 'Bearer good' ? { azp: 'service-client' } : undefined) });
  assert.equal((await get('/partner/catalog')).status, 401);
  assert.equal((await get('/partner/catalog', { authorization: 'Bearer bad' })).status, 401);
  const answered = await get('/partner/catalog', { authorization: 'Bearer good' });
  assert.equal(answered.status, 200);
  assert.equal(answered.body.grantedTo, 'service-client');
});

test("a user's orders need their own token, and come from its sub", async () => {
  const { get } = upstream({ checkUserToken: async (request) => (request.headers.get('authorization') === 'Bearer ada' ? { sub: 'auth0|ada' } : undefined) });
  assert.equal((await get('/account/orders')).status, 401);
  const answered = await get('/account/orders', { authorization: 'Bearer ada' });
  assert.equal(answered.body.sub, 'auth0|ada');
  assert.equal(answered.body.orders.length, 3);
});

test('personal picks need a user, and are empty without one', async () => {
  const { get } = upstream();
  assert.deepEqual((await get('/feed/personal')).body.items, []);
  assert.equal((await get('/feed/personal?user=auth0%7Cada')).body.items.length, 3);
});

test('two versions of the profile API, and anything else is 404 or 405', async () => {
  const { get } = upstream();
  assert.equal((await get('/v1/profile')).body.name, 'Ada Lovelace');
  assert.equal((await get('/v2/profile')).body.displayName, 'Ada Lovelace');
  assert.equal((await get('/nope')).status, 404);
});

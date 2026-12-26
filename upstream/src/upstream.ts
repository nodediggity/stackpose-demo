import { allProducts, orders, product, reviews, user } from './data.ts';

/**
 * The demo's upstream: a few fake APIs in one Worker. The app can't call it straight away in the demo; stackpose does,
 * so it shows what a backend for frontends puts between them.
 *
 * Endpoints that take `mode` behave as asked, so the app can show stackpose's failure handling:
 * - `ok`, the default: answers at once.
 * - `slow`: answers after `slowMs`, longer than the demo's step timeout.
 * - `fail`: answers 503.
 * - `flaky`: fails the first call for each `key`, then answers, so a retry succeeds.
 */

/** Checks a request's bearer token: its claims, or undefined when it has none or a bad one. */
export type TokenCheck = (request: Request) => Promise<{ readonly [claim: string]: unknown } | undefined>;

export type UpstreamOptions = {
  /** For `/partner/catalog`: a token stackpose got with client credentials, for the upstream's own API. */
  readonly checkServiceToken: TokenCheck;
  /** For `/account/orders`: the app's own token, which stackpose forwards. */
  readonly checkUserToken: TokenCheck;
  readonly now?: () => Date;
  readonly sleep?: (ms: number) => Promise<void>;
  /** How long `mode=slow` waits: 3 seconds unless set. */
  readonly slowMs?: number;
};

export function createUpstream(options: UpstreamOptions): (request: Request) => Promise<Response> {
  const now = options.now ?? (() => new Date());
  const sleep = options.sleep ?? ((ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms)));
  const slowMs = options.slowMs ?? 3_000;
  // Per isolate: good enough to show a refresh happening, and a flaky call that works on the retry.
  let calls = 0;
  const flakySeen = new Set<string>();

  const stamp = () => ({ madeAt: now().toISOString(), call: calls });

  /** Applies `mode`: a failure answer, or undefined to go on and answer. */
  const behave = async (url: URL): Promise<Response | undefined> => {
    const mode = url.searchParams.get('mode') ?? 'ok';
    if (mode === 'slow') await sleep(slowMs);
    if (mode === 'fail') return json({ error: 'the demo upstream was asked to fail' }, 503);
    if (mode === 'flaky') {
      const key = `${url.pathname}:${url.searchParams.get('key') ?? ''}`;
      if (!flakySeen.has(key)) {
        flakySeen.add(key);
        return json({ error: 'the demo upstream fails the first call for each key' }, 503);
      }
    }
    return undefined;
  };

  return async (request) => {
    calls += 1;
    const url = new URL(request.url);
    const path = url.pathname;
    if (request.method !== 'GET') return json({ error: 'only GET' }, 405);
    let match: RegExpMatchArray | null;

    if ((match = path.match(/^\/users\/([^/]+)$/))) return json(user(decodeURIComponent(match[1]!)));
    if ((match = path.match(/^\/users\/([^/]+)\/orders$/))) return json(orders(decodeURIComponent(match[1]!)));

    if (path === '/catalog/products') return json({ products: allProducts(), ...stamp() });
    if ((match = path.match(/^\/catalog\/products\/([^/]+)$/))) {
      const found = product(match[1]!);
      return found === undefined ? json({ error: 'no such product' }, 404) : json({ ...found, ...stamp() });
    }

    if ((match = path.match(/^\/reviews\/([^/]+)$/))) return (await behave(url)) ?? json(reviews(match[1]!));
    if (path === '/recommendations') {
      // For a user when asked, which makes stackpose wait for the step that gives the user's id.
      const failed = await behave(url);
      if (failed) return failed;
      return json(allProducts().slice(2, 5).map(({ id, name, priceCents }) => ({ id, name, priceCents })));
    }
    if ((match = path.match(/^\/inventory\/([^/]+)$/))) return (await behave(url)) ?? json({ productId: match[1], inStock: 12, ...stamp() });

    if (path === '/feed') return json({ items: allProducts().slice(0, 3).map(({ id, name }) => ({ id, name })), ...stamp() });
    if (path === '/feed/personal') {
      const forUser = url.searchParams.get('user');
      // Signed out, stackpose leaves user out of the query: there are no picks to give.
      if (forUser === null || forUser === '') return json({ items: [], ...stamp() });
      return json({ items: orders(forUser).map((order) => ({ id: order.productId, name: product(order.productId)!.name, reason: 'bought before' })), ...stamp() });
    }

    // Two versions of an API, as after a breaking change: v2 renamed name to displayName and nested the avatar.
    if (path === '/v1/profile') return json({ name: 'Ada Lovelace', avatar: 'https://picsum.photos/seed/user-1/200' });
    if (path === '/v2/profile') return json({ displayName: 'Ada Lovelace', images: { avatar: 'https://picsum.photos/seed/user-1/200' }, pronouns: 'she/her' });
    if (path === '/promotions') return json([{ title: 'Free delivery this week', code: 'WALK' }]);

    if (path === '/config') return json({ theme: 'dark', minimumAppVersion: '1.0.0', features: { reviews: true } });

    if (path === '/partner/catalog') {
      const claims = await options.checkServiceToken(request);
      if (claims === undefined) return json({ error: 'this API only trusts stackpose service tokens' }, 401);
      return json({ partner: 'Example Outfitters', products: allProducts().slice(5).map(({ id, name, priceCents }) => ({ id, name, priceCents })), grantedTo: claims.azp ?? null });
    }

    if (path === '/account/orders') {
      const claims = await options.checkUserToken(request);
      if (claims === undefined || typeof claims.sub !== 'string') return json({ error: 'sign in first' }, 401);
      return json({ sub: claims.sub, orders: orders(claims.sub) });
    }

    return json({ error: 'not here' }, 404);
  };
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json', 'cache-control': 'no-store' } });
}

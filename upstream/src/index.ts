import { checkToken, keySet, platformClock, type KeySource } from '@stackpose/core';
import { createUpstream, type TokenCheck } from './upstream.ts';

type Env = { readonly AUTH0_ISSUER: string };

/** Checks bearer tokens with stackpose's own checker, against the Auth0 tenant's keys, for one audience. */
function bearerCheck(keys: KeySource, issuer: string, audience: string): TokenCheck {
  return async (request) => {
    const token = /^bearer +(\S+)$/i.exec(request.headers.get('authorization') ?? '')?.[1];
    if (token === undefined) return undefined;
    const checked = await checkToken(token, keys, { issuer, audience, algorithms: ['RS256'], leeway: 60_000, now: Date.now() });
    return checked.ok ? checked.claims : undefined;
  };
}

let handle: ((request: Request) => Promise<Response>) | undefined;

export default {
  fetch(request: Request, env: Env): Promise<Response> {
    if (handle === undefined) {
      const keys = keySet({ url: new URL('.well-known/jwks.json', env.AUTH0_ISSUER).href, algorithms: ['RS256'], fetch: (url, init) => fetch(url, init), clock: platformClock });
      handle = createUpstream({
        checkServiceToken: bearerCheck(keys, env.AUTH0_ISSUER, 'https://upstream.stackpose.dev'),
        checkUserToken: bearerCheck(keys, env.AUTH0_ISSUER, 'https://demo.stackpose.dev'),
      });
    }
    return handle(request);
  },
};

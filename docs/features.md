# The features

Each route in [`backend/stackpose.yaml`](../backend/stackpose.yaml) shows one stackpose feature, and each is one screen of the [iOS app](ios-app.md). The examples below use curl. Add `-i` to see the headers stackpose adds: `Server-Timing` on every answer, and `x-stackpose-cache` on cached routes.

| Route | Feature | Token |
|---|---|---|
| `/demo/overview/:userId` | [Composing upstreams](#one-call-three-upstreams) | None |
| `/demo/products/:id` | [Failures, timeouts and retries](#when-upstreams-fail) | None |
| `/demo/catalog` | [Caching, stale while it refreshes](#caching) | None |
| `/demo/catalog/global` | [The same, kept in KV](#caching) | None |
| `/demo/profile` | [App versions sharing steps](#app-versions) | None |
| `/demo/feed` | [An optional token](#an-optional-token) | Optional |
| `/demo/me` | [A required token, and its claims](#a-required-token) | Required |
| `/demo/account/orders` | [Passing on the user's token](#passing-on-the-users-token) | Required |
| `/demo/partner` | [stackpose's own token for an upstream](#stackposes-own-token) | None |

Every route calls the [demo upstream](../upstream/src/upstream.ts) at `https://upstream.stackpose.dev`. Its steps time out after 1.5 seconds.

## One call, three upstreams

```sh
curl -i https://demo.stackpose.dev/demo/overview/1
```

The app makes one call and stackpose makes three. `user` and `orders` run at the same time; `recommendations` reads `user.id`, so it waits for `user`. `Server-Timing` shows that order. The answer has only the fields the screen shows: compare it with `https://upstream.stackpose.dev/users/1`. See [Configuration](https://github.com/nodediggity/stackpose/blob/main/docs/configuration.md) and [Responses](https://github.com/nodediggity/stackpose/blob/main/docs/responses.md).

## When upstreams fail

```sh
curl -i "https://demo.stackpose.dev/demo/products/2?reviews=fail&inventory=fail"
```

The query parameters `reviews`, `recommendations` and `inventory` tell the upstream how to answer that step:

| Value | The upstream |
|---|---|
| `ok` (or none) | Answers at once |
| `slow` | Waits 3 seconds, longer than the step's 1.5-second timeout |
| `fail` | Answers 503 |
| `flaky` | Fails the first call for each `key`, then answers |

Each step handles a failure its own way:

- **`reviews`** has `onError: omit`, so the answer leaves `reviews` out.
- **`recommendations`** has `onError: default`, so `recommended` is an empty list.
- **`inventory`** has `onError: partial`, so the answer still comes back, without `inStock`, with the header `x-stackpose-partial: true` and an `_errors` list naming the step. It also retries once: with `inventory=flaky` and a new `key` each time, such as `&key=$RANDOM`, the first call fails and the retry answers.

See [Failures and timeouts](https://github.com/nodediggity/stackpose/blob/main/docs/failures.md).

## Caching

```sh
curl -i https://demo.stackpose.dev/demo/catalog
```

`/demo/catalog` keeps its answer in the Cache API: fresh for a minute (`ttl: 1m`), then served stale for up to an hour (`stale: 1h`) while stackpose refreshes it. Call it twice and `x-stackpose-cache` goes from `miss` to `hit`. After a minute it says `stale`, and the next call has a new `madeAt`, the time the upstream made the answer.

`/demo/catalog/global` does the same with `store: kv`, so one answer serves every data centre. It stays fresh for 10 minutes and stale for a day, because KV counts its writes. See [Caching](https://github.com/nodediggity/stackpose/blob/main/docs/caching.md).

## App versions

```sh
curl https://demo.stackpose.dev/demo/profile -H "x-app-version: 1.4.0"
curl https://demo.stackpose.dev/demo/profile -H "x-app-version: 2.0.0"
```

Both versions extend the shared `profile` block. Version 2.0.0 and later replaces its `profile` step with the v2 API, and adds `pronouns`. The `promotions` step is the same for both. See [App versions](https://github.com/nodediggity/stackpose/blob/main/docs/app-versions.md).

## An optional token

`/demo/feed` has `token: optional`. Without a token it answers the public feed. With one, its `personal` step reads `request.claims.sub`, so `forYou` fills in and `signedInAs` is the user's ID. A bad token is still refused. See [Checking the app's token](https://github.com/nodediggity/stackpose/blob/main/docs/tokens.md).

## A required token

`/demo/me` needs a valid token: without one it answers 401. Its step's path reads `request.claims.sub`, and the answer includes the token's `sub` and `scope`. It's cached for a minute, and each user's answer is kept apart.

## Passing on the user's token

`/demo/account/orders` calls an upstream with `auth: forward`, so stackpose passes the app's token on. The upstream checks it itself, and its answer includes the `sub` it saw. See [Signing in to upstreams](https://github.com/nodediggity/stackpose/blob/main/docs/upstream-auth.md).

## stackpose's own token

```sh
curl -i https://demo.stackpose.dev/demo/partner
curl -i https://upstream.stackpose.dev/partner/catalog
```

The partner upstream trusts only a token for its own API, which stackpose gets from Auth0 with `oauth2-client-credentials`. The route answers, and the same call made straight to the upstream gets 401. The client's ID and secret are Worker secrets, so the app never sees them.

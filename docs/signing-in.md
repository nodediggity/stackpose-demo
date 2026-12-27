# Signing in

The demo signs in with an Auth0 tenant, `stackpose-demo.eu.auth0.com`. Sign-up is off, and everyone signs in as one demo user:

- **Email:** `demo@stackpose.dev`
- **Password:** `stackpose-demo-2026`

These are public on purpose, and the app shows them. A token for the demo user is for the demo API only, `https://demo.stackpose.dev`. It can read only made-up data, and it expires after an hour. Anyone could get one, so nothing a token can reach is private.

## The tenant

| Auth0 object | What it's for |
|---|---|
| API `https://demo.stackpose.dev` | The audience of the app's tokens, which the backend's `tokens` block checks |
| API `https://upstream.stackpose.dev` | The audience of the token stackpose gets for the [partner upstream](features.md#stackposes-own-token) |
| Native application "stackpose demo iOS" | The app's client: no secret, PKCE and rotating refresh tokens, and the callback `dev.stackpose.demo://stackpose-demo.eu.auth0.com/ios/dev.stackpose.demo/callback` |
| Machine-to-machine application "stackpose demo service" | Gets stackpose its own token for the partner upstream. Its ID and secret are the backend Worker's `PARTNER_CLIENT_ID` and `PARTNER_CLIENT_SECRET` secrets. |
| Machine-to-machine application "stackpose demo tester" | Gets a token for the demo API without signing in, to check the routes that need one from a terminal |
| Machine-to-machine application "stackpose demo reset" | Used by the daily reset, below |
| Database connection `Username-Password-Authentication` | The demo user, with sign-up off and brute-force protection on |

The app's client ID and the tenant's domain are in [`ios/App/Auth0.plist`](../ios/App/Auth0.plist). They aren't secrets: a native app's client has none.

## The daily reset

Each day at 04:00 UTC, the [reset workflow](../.github/workflows/reset.yml) runs [`reset/`](../reset) against the tenant. It:

1. Sets the demo user's password back to the published one, and clears any lockout.
2. Revokes the demo user's refresh tokens, so a token taken one day can't be renewed the next.
3. Deletes every other user.
4. Creates the demo user if it's missing.

It only ever touches `stackpose-demo.eu.auth0.com`: the script refuses any other domain before making a request. It signs in as "stackpose demo reset", whose only Management API permissions are to read, create, update and delete users, and to read and delete their refresh tokens. Its ID and secret are the repository secrets `AUTH0_RESET_CLIENT_ID` and `AUTH0_RESET_CLIENT_SECRET`.

To run it now, start the workflow from the repository's Actions tab. Its tests run with:

```sh
cd reset
npm test
```

Auth0's free plan can't revoke all of a user's refresh tokens or sessions in one call, so the reset deletes each refresh token in turn. The app keeps no browser session, so there are no sessions to end.

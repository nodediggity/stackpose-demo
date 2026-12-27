# The iOS app

A SwiftUI app for iPhone, shaped like a small outdoor shop's app, with a screen for each of [the features](features.md). Each screen sends one request to `https://demo.stackpose.dev`, draws the answer, and shows the exchange under it.

## Running it

You need Xcode 26 or later. Open `ios/StackposeDemo.xcodeproj` and run the `StackposeDemo` scheme on an iPhone simulator running iOS 26 or later. No Apple developer account is needed: the app signs in with a URL scheme, `dev.stackpose.demo`, not a universal link.

The screens that need no token work signed out. For the others, tap **Sign in as the demo user** on the home screen. Auth0's page opens with the email filled in, and the app shows the password with a button to copy it. See [Signing in](signing-in.md).

## How it's put together

| Part | What it does |
|---|---|
| [`DemoKit`](../ios/DemoKit) | A Swift package with no UI: each route as an `Endpoint`, the `DemoClient` that calls it, the types each answer maps to, `Server-Timing` parsing, and the `Session` that tracks sign-in. It uses only Foundation and Observation, so it tests with `swift test`. |
| [`App/Demos`](../ios/App/Demos) | The home screen and a screen for each feature. Each one draws its answer as an app would. |
| [`App/Panel`](../ios/App/Panel) | **Under the hood**: the status, each step's time as a bar, the headers sent and received, and the body. |
| [`App/Auth0Account.swift`](../ios/App/Auth0Account.swift) | Sign-in with [Auth0.swift](https://github.com/auth0/Auth0.swift), using PKCE, with credentials kept in the Keychain. |
| [`App/Composition.swift`](../ios/App/Composition.swift) | Builds the client and the session. |

```mermaid
classDiagram
    namespace App {
        class Composition
        class DemoScreen
        class Auth0Account
    }
    namespace DemoKit {
        class DemoClient
        class Endpoint
        class Session
        class Account { <<protocol>> }
    }
    Composition --> DemoClient : has-a
    Composition --> Session : has-a
    Session --> Account : has-a
    Account <|.. Auth0Account : conforms
    DemoScreen ..> DemoClient : uses
    DemoClient ..> Endpoint : uses
```

Solid arrows: has-a. Dashed with an empty head: conforms to. Dashed with a filled head: uses.

A few choices that aren't obvious from the code:

- **The client is written by hand, not generated from `backend/openapi.json`.** stackpose can't know an upstream's types, so its OpenAPI document leaves each field from an upstream untyped, and a generated client would be too. [stackpose#43](https://github.com/nodediggity/stackpose/issues/43) tracks typing them.
- **The token goes only to routes that check one.** Each `Endpoint` says whether its route checks a token. Signed in, the app sends the token to those routes and never to the others, such as `/demo/partner`.
- **The app keeps no HTTP cache.** `URLSession` is ephemeral with no `URLCache`, so `x-stackpose-cache` on the caching screens is always stackpose's own cache.
- **A screen runs one request at a time.** A new request replaces one still running, so an older answer never shows. That also keeps each screen well under the rate limit on `demo.stackpose.dev`.

## Tests

`DemoKit`'s tests run on macOS, against recorded answers from the deployed demo:

```sh
cd ios/DemoKit
swift test
```

The UI tests launch the app with `-signedOut` and call the deployed demo. They cover the composition, failure and app-version screens, a route refusing a signed-out request, and what VoiceOver reads. Run them from Xcode, or:

```sh
cd ios
xcodebuild test -project StackposeDemo.xcodeproj -scheme StackposeDemo \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

CI runs `DemoKit`'s tests and builds the UI tests, but doesn't run them, because they depend on the deployed demo. See [CI and deploying](ci.md).

## Changing the project

The Xcode project is generated from [`ios/project.yml`](../ios/project.yml) by [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.46.0, and committed, so opening it needs nothing installed. After changing `project.yml`, regenerate it in `ios/` and commit both:

```sh
xcodegen generate
```

Use the same version: CI fails if the committed project doesn't match what 2.46.0 generates.

The app icon is the stackpose mark, drawn by [`ios/scripts/make-icon.swift`](../ios/scripts/make-icon.swift). Its header has the commands to redraw it.

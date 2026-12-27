# stackpose demo

[![backend](https://img.shields.io/github/actions/workflow/status/nodediggity/stackpose-demo/backend.yml?branch=main&style=flat-square&label=backend)](https://github.com/nodediggity/stackpose-demo/actions/workflows/backend.yml)
[![upstream](https://img.shields.io/github/actions/workflow/status/nodediggity/stackpose-demo/upstream.yml?branch=main&style=flat-square&label=upstream)](https://github.com/nodediggity/stackpose-demo/actions/workflows/upstream.yml)
[![ios](https://img.shields.io/github/actions/workflow/status/nodediggity/stackpose-demo/ios.yml?branch=main&style=flat-square&label=ios)](https://github.com/nodediggity/stackpose-demo/actions/workflows/ios.yml)
[![reset](https://img.shields.io/github/actions/workflow/status/nodediggity/stackpose-demo/reset.yml?branch=main&style=flat-square&label=reset)](https://github.com/nodediggity/stackpose-demo/actions/workflows/reset.yml)
[![stackpose](https://img.shields.io/badge/stackpose-1.4.1-2979ff?style=flat-square)](https://github.com/nodediggity/stackpose)
[![License: MIT](https://img.shields.io/github/license/nodediggity/stackpose-demo?style=flat-square&color=46433e)](LICENSE)

> A deployed stackpose backend, and an iOS app that shows what each feature does.

[stackpose](https://stackpose.com) builds a backend for frontends from one YAML file and runs it as a Cloudflare Worker. This repository is one running at `https://demo.stackpose.dev`, with fake shop APIs behind it and an Auth0 tenant for sign-in. Each route is one screen of the iOS app. The screen draws the answer as a shop's app would, and below it, **Under the hood** shows what stackpose did to make it: the status, each step's time from `Server-Timing`, the headers stackpose added, and the body.

| | | |
|:-:|:-:|:-:|
| ![The home screen: a welcome, the signed-in demo user, and the demos by feature](docs/screenshots/home.png) | ![One call, three upstreams: Ada Lovelace's orders and picks, from three upstream calls](docs/screenshots/composition.png) | ![Under the hood: each step's time as a bar, user and orders side by side and recommendations after them](docs/screenshots/under-the-hood.png) |
| Home: every demo, by feature | One call, three upstreams | Under the hood: user and orders run side by side |
| ![When upstreams fail: the product with stock unknown, and the failed inventory step](docs/screenshots/failures.png) | ![Stale while it refreshes: the catalogue served stale from the cache](docs/screenshots/caching.png) | ![Your token's claims: the token's sub and scopes](docs/screenshots/tokens.png) |
| When upstreams fail: a partial answer | Stale while it refreshes | Your token's claims |

## Try it

The routes that need no token answer anyone:

```sh
curl https://demo.stackpose.dev/demo/overview/1
curl -i "https://demo.stackpose.dev/demo/products/2?reviews=fail&inventory=fail"
curl -i https://demo.stackpose.dev/demo/catalog
curl -H "x-app-version: 2.0.0" https://demo.stackpose.dev/demo/profile
```

[The features](docs/features.md) lists every route, what it shows and what to try.

To run the app, open `ios/StackposeDemo.xcodeproj` in Xcode 26 or later and run it on an iPhone simulator. No Apple developer account is needed. Sign in as the demo user, whose details are public and shown in the app: `demo@stackpose.dev`, password `stackpose-demo-2026`.

## What's here

| Folder | What it is |
|---|---|
| [`backend/`](backend) | The stackpose project: [`stackpose.yaml`](backend/stackpose.yaml), deployed to `demo.stackpose.dev` |
| [`upstream/`](upstream) | Fake shop APIs in one Worker at `upstream.stackpose.dev`, which can be made slow or failing per request |
| [`ios/`](ios) | The SwiftUI app, and [`DemoKit`](ios/DemoKit), the package that calls the backend |
| [`reset/`](reset) | The daily job that puts the Auth0 demo user back |

## Documentation

- [The features](docs/features.md): each route, the stackpose feature it shows, and what to try.
- [The iOS app](docs/ios-app.md): running it, how it's put together, and its tests.
- [Signing in](docs/signing-in.md): the Auth0 tenant, the demo user and the daily reset.
- [Running your own copy](docs/running-your-own.md): running each part locally, and deploying to your own Cloudflare zone and Auth0 tenant.
- [CI and deploying](docs/ci.md): what each workflow checks and deploys, and the secrets it needs.

stackpose's own documentation is in [its repository](https://github.com/nodediggity/stackpose/blob/main/docs/README.md).

## License

[MIT](LICENSE)

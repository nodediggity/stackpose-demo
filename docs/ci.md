# CI and deploying

Each folder has its own workflow, which runs only when that folder or the workflow changes. Actions are pinned to a full commit SHA, installs run with `--ignore-scripts`, and checkouts keep no credentials.

| Workflow | On a pull request | On a push to `main` |
|---|---|---|
| [`backend`](../.github/workflows/backend.yml) | Checks the config with the [stackpose Action](https://github.com/nodediggity/stackpose/blob/main/action/README.md), fails if `backend/openapi.json` doesn't match it, and deploys a preview Worker | The same checks, then deploys to `demo.stackpose.dev` |
| [`upstream`](../.github/workflows/upstream.yml) | `npm test` | `npm test`, then deploys to `upstream.stackpose.dev` |
| [`ios`](../.github/workflows/ios.yml) | Tests `DemoKit`, builds the app and its UI tests, and checks the Xcode project matches `ios/project.yml` | The same |
| [`reset`](../.github/workflows/reset.yml) | Tests `reset/` | Doesn't run. Daily at 04:00 UTC, or when started by hand, it tests `reset/` and then resets the demo user, from `main` only. See [Signing in](signing-in.md#the-daily-reset). |

The `ios` workflow runs on GitHub's `macos-26` runner with its newest Xcode. It doesn't run the UI tests, because they call the deployed demo. It checks the project with XcodeGen 2.46.0, the version that generated it.

## Previews

A pull request that changes `backend/` gets its own Worker, `pr-<number>`, and the pull request links to it. Closing the pull request, merged or not, deletes it. A preview has none of production's secrets and no KV namespace, so `/demo/partner` and `/demo/catalog/global` fail there. Pull requests from forks get no preview, because GitHub gives them no secrets.

## Secrets

| Secret | Used by | What it is |
|---|---|---|
| `CLOUDFLARE_API_TOKEN` | `backend`, `upstream` | A Cloudflare API token that can edit Workers scripts, KV storage and routes, limited to the `stackpose.dev` zone |
| `CLOUDFLARE_ACCOUNT_ID` | `backend`, `upstream` | The Cloudflare account to deploy to |
| `AUTH0_RESET_CLIENT_ID`, `AUTH0_RESET_CLIENT_SECRET` | `reset` | The "stackpose demo reset" Auth0 client |

Pull requests never get `AUTH0_RESET_CLIENT_SECRET`: the job that uses it runs only from `main`.

## Merging

`main` takes changes only through a pull request with a code owner's approval. Merged branches are deleted.

# Wascally Wobots

A game of robots moving and mashing.

## Repository layout

```
wascally-wobots/
├── Makefile        # build-server, up, down, logs, tests and linters
├── deploy/         # docker compose + nakama config (local only)
├── server/         # Go plugin for Nakama
└── client/         # Godot project root
```

## Setup

On macOS with Homebrew:

```sh
brew install colima docker docker-compose go
brew install --cask godot
colima start
docker compose version
```

Versions used so far: Godot **4.7.2** (standard build, not .NET), Docker Compose 5.6.1 and Go 1.26 on the host. Go 1.27.1 is fetched automatically when needed (see Go notes below).

Add this to `~/.docker/config.json`:

```json
{ "cliPluginsExtraDirs": ["/opt/homebrew/lib/docker/cli-plugins"] }
```

## Running the server locally

The server is pinned to **Nakama 3.41.0** (`heroiclabs/nakama:3.41.0`) with PostgreSQL 16.

```sh
make up      # start postgres + nakama in the background (creates deploy/.env on first run)
make logs    # follow the nakama logs; look for "Startup done"
make down    # stop everything (the database volume is kept)
```

| What          | Where                                                                  |
| ------------- | ---------------------------------------------------------------------- |
| Client API    | `http://localhost:7350` (HTTP and WebSocket)                           |
| Console       | `http://localhost:7351`, user `admin`, password `wobots-local-console` |
| Server key    | `local-server-key`                                                     |
| Postgres pass | `deploy/.env` (copied from `deploy/.env.example`)                      |

Nakama runs `nakama migrate up` on every start before launching. The "insecure default parameter value" warnings in the logs are expected for local development.

## Server plugin

Game logic lives in a Go plugin (`server/`) that Nakama loads from `server/build/backend.so`.

```sh
make build-server   # build server/build/backend.so with heroiclabs/nakama-pluginbuilder:3.41.0
make up             # or restart nakama if it's already running: docker compose -f deploy/docker-compose.yml restart nakama
make test           # go test ./... in server/, runs on the host
```

After a restart the logs should show `module loaded` and `Registered Go runtime RPC function invocation` with `"id":"hello"`. To try the RPC, open the console's **API Explorer**, choose `hello`, enter a user ID and send it. The reply is `{"message":"Hello, <user id>"}`.

### Versions must match exactly

The plugin has to be built with the same Go toolchain and the same dependency versions as the Nakama binary that loads it. That means:

- The `heroiclabs/nakama-pluginbuilder` tag in the `Makefile` (`NAKAMA_VERSION`) must equal the `heroiclabs/nakama` tag in `deploy/docker-compose.yml`.
- `github.com/heroiclabs/nakama-common` in `server/go.mod` must be the version that Nakama release uses. Nakama 3.41.0 uses **nakama-common v1.48.0**; check Nakama's `go.mod` for that release tag when upgrading.

If they don't match, you'll see one of these:

- **Build fails** with `go: go.mod requires go >= 1.27.1 (running go 1.26.5; GOTOOLCHAIN=local)`. The builder image is older than the dependencies in `go.mod`.
- **Nakama crashes on startup** with `fatal error: runtime: no plugin module data`, followed by a stack trace through `plugin.Open` and `server.openGoModule`. The plugin was built with a different Go toolchain from the server (seen with a plugin from the 3.40.0 builder loaded into Nakama 3.41.0). Rebuild with `make build-server`.

### Go notes

`server/go.mod` needs Go 1.27.1, because nakama-common v1.48.0 requires it. With a Go 1.26 host, `make test` downloads Go 1.27.1 on first run (`GOTOOLCHAIN=auto`, the default). The plugin build itself always runs in the builder image, so the host Go version doesn't affect it.

## Client

The Godot project is in `client/`. It uses the Mobile renderer, since mobile is the eventual target, but runs on desktop for now. It uses the official Nakama Godot addon **v3.4.0** (`nakama-3.4.0.zip` from the [nakama-godot releases](https://github.com/heroiclabs/nakama-godot/releases)), installed in `client/addons/com.heroiclabs.nakama/`. The addon has no editor plugin to enable; its `Nakama.gd` is registered as the `Nakama` autoload in `project.godot`, as the addon's README instructs.

Run it with the server up:

```sh
godot --path client          # or open client/project.godot in the editor and press Play
```

The window shows "Connecting…" and then `Hello, <user id>`, or an error if the server can't be reached. The `Net` autoload (`client/autoload/net.gd`) handles the whole flow:

1. Reads its connection settings from one `CONFIG` dictionary.
2. Creates a device ID on first launch and stores it in `user://device_id`. On macOS that's `~/Library/Application Support/Godot/app_userdata/Wascally Wobots/`.
3. Authenticates anonymously with that ID.
4. Opens the socket.
5. Calls `hello`.

The device's user appears under **Accounts** in the console.

Static type hints are required: `debug/gdscript/warnings/untyped_declaration` is set to warn. The addon is excluded from these warnings.

## Testing

Every test suite and linter has a Make target. Run them from the repo root. CI (`.github/workflows/ci.yml`) runs the same four targets as separate steps on every pull request and every push to `main`.

| What          | Command            | Tool                                    |
| ------------- | ------------------ | --------------------------------------- |
| Server tests  | `make test`        | `go test`                               |
| Server lint   | `make lint-server` | golangci-lint v2.16.0                   |
| Client tests  | `make test-client` | GUT 9.7.1 (headless Godot)              |
| Client lint   | `make lint-client` | gdtoolkit 4.8.0 (`gdlint`, `gdformat`)  |

### Server

`make lint-server` runs golangci-lint through `go run` at the version pinned in the `Makefile`, so there's nothing to install. The first run takes about 25 seconds while it builds; after that it comes from the Go cache. The config is in `server/.golangci.yml`; it includes the gofmt and goimports formatting checks. golangci-lint is deliberately kept out of `server/go.mod`, because the plugin's dependencies must match Nakama's exactly (see above).

To fix formatting:

```sh
cd server && go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v2.16.0 fmt
```

### Client

The client tests use [GUT](https://github.com/bitwes/Gut), which is vendored in `client/addons/gut/`. The tests live in `client/test/`, and files must be named `test_*.gd`. `make test-client` first runs `godot --headless --path client --import`, because a fresh checkout has no `.godot/` cache, and without it the run silently finds nothing. Set `GODOT=/path/to/godot` to use a different Godot binary. A test file that fails to load, or a run with no tests, fails the build (see `client/test/post_run_hook.gd`).

The client linters need a one-time setup. It creates a Python venv in `client/.venv` with the pinned gdtoolkit:

```sh
make client-venv
make lint-client
```

`client/addons/` is excluded from linting (see `client/gdlintrc` and `client/gdformatrc`). To fix formatting:

```sh
cd client && .venv/bin/gdformat .
```

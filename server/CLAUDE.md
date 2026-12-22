# Server

Go plugin for Nakama. `main.go` registers RPCs; RPCs live in `rpc/`, shared constants in `config/`. Built to `build/backend.so` with `make build-server` (from the repo root).

## Tests and linters

Run from the repo root:

```sh
make test          # go test ./...
make lint-server   # golangci-lint v2.16.0 via go run; no install needed
```

- Lint config is in `.golangci.yml`. The first lint run takes about 25 seconds while it builds.
- Fix formatting with `go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v2.16.0 fmt` (from `server/`).
- Any `//nolint` must name the linter and give a reason.

## Rules

- Don't add dependencies or tools to `go.mod` without checking: its versions must match the Nakama release exactly (see README). golangci-lint is deliberately run via `go run` for this reason.
- `go.mod` needs Go 1.27.1; with an older host Go, `GOTOOLCHAIN=auto` downloads it.

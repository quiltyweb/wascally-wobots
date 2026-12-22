# Wascally Wobots

A game of robots moving and mashing: a Godot client talking to a Nakama server with a Go plugin. See README.md for setup, running the server and version details.

## Structure

- `server/`: Go plugin for Nakama. See `server/CLAUDE.md`.
- `client/`: Godot 4.7 project. See `client/CLAUDE.md`.
- `deploy/`: docker compose and Nakama config for local development only.
- `features/`: feature plans.
- `Makefile`: entry point for building, running, tests and linters. Run `make` targets from the repo root.

## Before committing

Run all four checks; CI runs the same targets as separate steps.

```sh
make test          # server tests
make lint-server   # server lint
make test-client   # client tests
make lint-client   # client lint
```

Fix lint issues rather than disabling rules.

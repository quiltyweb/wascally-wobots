# Client

Godot 4.7 project (Mobile renderer). Our code is in `autoload/` (`net.gd` owns the Nakama connection), `scenes/` and `scripts/`; tests are in `test/`.

`addons/` is third-party code (the Nakama addon and GUT). Don't edit it.

## Tests and linters

Run from the repo root:

```sh
make test-client   # GUT tests, headless Godot
make lint-client   # gdlint + gdformat --check
```

- `make lint-client` needs a one-time `make client-venv` (creates `client/.venv` with gdtoolkit 4.8.0).
- Always use `make test-client` rather than calling `godot` directly: it runs the project import first, and without it GUT finds no tests and still exits 0.
- Test files go in `test/` and must be named `test_*.gd`.
- Fix formatting with `.venv/bin/gdformat .` (from `client/`).

## Rules

- GDScript must use static type hints; untyped declarations are warnings.

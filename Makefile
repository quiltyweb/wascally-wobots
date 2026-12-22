# Override with COMPOSE=docker-compose if the Compose plugin isn't installed.
COMPOSE ?= docker compose
COMPOSE_FILE := deploy/docker-compose.yml
GODOT ?= godot
# Must match the heroiclabs/nakama image tag in deploy/docker-compose.yml.
NAKAMA_VERSION := 3.41.0
# gdtoolkit (gdlint, gdformat) comes from client/.venv if it exists, else from PATH.
CLIENT_VENV := client/.venv
GDTOOLKIT_BIN := $(if $(wildcard $(CLIENT_VENV)/bin/gdlint),$(CURDIR)/$(CLIENT_VENV)/bin/,)
# Go 1.27 needs v2.13.0+. go run builds it with the toolchain server/go.mod asks for.
GOLANGCI_LINT_VERSION := v2.16.0

.PHONY: build-server up down logs test test-client client-venv lint-client lint-server

build-server:
	docker run --rm -w /builder -v $(CURDIR)/server:/builder \
		heroiclabs/nakama-pluginbuilder:$(NAKAMA_VERSION) \
		build -buildmode=plugin -trimpath -o build/backend.so .

up: deploy/.env
	mkdir -p server/build
	$(COMPOSE) -f $(COMPOSE_FILE) up -d

down:
	$(COMPOSE) -f $(COMPOSE_FILE) down

logs:
	$(COMPOSE) -f $(COMPOSE_FILE) logs -f nakama

deploy/.env:
	cp deploy/.env.example deploy/.env

test:
	cd server && go test ./...

client-venv:
	python3 -m venv $(CLIENT_VENV)
	$(CLIENT_VENV)/bin/pip install -r client/requirements-dev.txt

# Runs from client/ so client/gdlintrc and client/gdformatrc apply (they skip addons/).
lint-client:
	cd client && $(GDTOOLKIT_BIN)gdlint . && $(GDTOOLKIT_BIN)gdformat --check .

lint-server:
	cd server && go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run ./...

# --import first: a fresh checkout has no .godot/ cache, and without it
# class_name scripts aren't registered and the run silently does nothing.
test-client:
	$(GODOT) --headless --path client --import
	$(GODOT) --headless --path client -s addons/gut/gut_cmdln.gd

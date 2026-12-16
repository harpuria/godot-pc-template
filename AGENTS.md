# Repository instructions

## Start here

- At the start of a task, read [docs/CODEBASE_MAP.md](docs/CODEBASE_MAP.md) for entry points, ownership and validation routes. Follow the task-specific document links before editing that area.
- When applying this template to a game or updating a derived game, follow [docs/template/APPLYING.md](docs/template/APPLYING.md).

## Boundaries

- Put game scenes, rules, assets, save schemas and game documents under `game/` and `docs/` respectively. `docs/template/` records template history and procedures.
- `examples/` holds the optional feature demo. Game code and tests must not reference it; it can be deleted and is excluded from export by default (`[export] exclude_demo=true`).
- Use SaveManager for progress, Settings for preferences, InputManager for rebinding (register game actions with `register_action`), WindowManager for display changes, AudioManager for sound and SceneManager for scene transitions.
- Reuse `PauseMenu` (`ui/menus/`), `App.dialogs` (`ui/dialogs/`) and `SettingsPanel` (`ui/settings/`) before writing new pause, quit or settings UI.
- App owns the StoreService instance. Game code accesses `App.store`; SDK calls belong inside a StoreAdapter.
- Register save migrations and a verified native adapter through the `app/init_script` RefCounted hook. Read `docs/ARCHITECTURE.md` before changing initialization, persistence, service contracts or lifecycle.
- Change `core/` and `services/` only for shared framework requirements. Extend existing managers instead of adding duplicate singletons.

## Game work order

1. Read the Project information section below, `docs/CODEBASE_MAP.md`, `game/README.md` and the game's design document. If the request changes rules that no design document covers, write or update one under `docs/` (for example `docs/GAME_DESIGN.md`) before coding.
2. Build the feature under `game/` following the folder layout in `game/README.md`. Keep tunable values such as speeds, costs, timings and drop rates in data files under `game/` or in `config/game.cfg`, not as literals scattered through scripts.
3. Register save schema changes, migrations and new input actions in `game/game_init.gd`.
4. Add or update a test for every new or changed game rule as a `tests/game/*.gd` script that extends `GameTest`. `tools/validate.sh` runs them as the `game-tests` check.
5. Run `tools/validate.sh`, then update the documents listed in "Code and documentation".

## Definition of done

- The configured main scene starts with F5 and the requested behaviour works from there, including pause, quit and settings.
- `tools/validate.sh` reports PASS for every check, including `game-tests`, and the logs show no new errors or warnings.
- Design documents, `docs/CODEBASE_MAP.md` (when files or entry flows moved) and the dependency records (when a dependency changed) match the code.
- The report states what was verified and what was not, such as Windows or macOS binaries, signing or store servers.

## Dependencies and validation

- Godot is locked to **4.7.2 Standard**, matching the mobile template. Use the matching export templates. Version changes are explicit coordinated work.
- For a new plugin/library, update the README BOM and `docs/DEPENDENCIES.md` with exact version, source, license, native SDKs, architecture and compatibility evidence.
- Keep unverified SDKs deferred behind the adapter contract. Mock success is allowed only in Debug, including directly instantiated mocks.
- Read `docs/STEAM.md` before SDK/Cloud integration and `docs/DISTRIBUTION.md` before export, signing, packaging or upload changes.
- To turn on Steam for a game: run `tools/install_godotsteam.sh` (never commit `addons/godotsteam/`; if `tools/godotsteam.lock` has no `sha256`, stop and ask the user to run `--pin` on a trusted machine rather than pinning it yourself), import once, set `[features] store_enabled=true`, `[services] mode="native"`, the `[store]` ID maps and `[steam] app_id` in `config/game.cfg`, keep the `SteamStoreAdapter.register_if_configured()` call in `game/game_init.gd`, run `configure.gd` and `tools/validate.sh`. Report that real Steam init, callbacks and macOS signing still need a run on the user's machine with the Steam client.
- Run `tools/validate.sh` (set `GODOT` if needed) after changes; `docs/CODEBASE_MAP.md` explains each check. Inspect the summary and logs; Godot can exit 0 after script parse errors. CI runs the same script.
- Record actual template verification and limits in `docs/template/VALIDATION.md`; derived games record their own results. Editor or Linux headless tests do not establish Windows/macOS binary or store-server support.
- Keep signing material, credentials and account tokens outside Git. Local identifiers and `steam_appid.txt` are excluded from export.

## Code and documentation

- Use GDScript, explicit APIs and typed public boundaries. Add a short Korean `##` class description to `.gd` files and Korean doc comments for major methods.
- Preserve failed save/settings/binding files until a user-directed recovery. Handle error returns and signals in game UI.
- Keep pause reasons independent and use `PROCESS_MODE_ALWAYS` for controls that must work during pause.
- When changing the template version, update `GameConfig.TEMPLATE_VERSION`, README and `docs/template/CHANGELOG.md` together.
- Update `docs/CODEBASE_MAP.md` when moving files or changing entry flows, public APIs, configuration propagation or validation commands.
- Human-facing docs (README, `docs/*.md`, `game/README.md`) are guides: write steps and facts for developers, keep agent-only rules in this file, and keep each contract in one document that others link to.
- `CLAUDE.md` imports this file; maintain instructions here.

## Project information

Derived games replace this section with their own values and keep it current.

- Game: none. This repository is the template itself.
- Design documents: none yet. List the game's design documents under `docs/` here.
- Game tests: `tests/game/*.gd`, run by `tools/validate.sh` (`game-tests` check). The template ships one example test.
- Template: godot-pc-template 0.2.0, source https://github.com/harpuria/godot-pc-template. Derived games record `tag <tag or none>, commit <git rev-parse HEAD>, applied <YYYY-MM-DD>` as described in `docs/template/APPLYING.md`.

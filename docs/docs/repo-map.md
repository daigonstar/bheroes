# Lodestone repo map (2026-12-04, branch claude/project-thread-odxst1)

## Top level
| Path | What it is | Files |
|---|---|---|
| `src-tauri/` + `ui/` | **Lodestone desktop app itself** (Rust+Tauri, plain JS UI). Sits loose at the repo root. | 65 + 5 |
| `kiln/` | Kiln plug-in (Python). Self-contained, has own tests/docs. | 79 |
| `beacon/` | Beacon chat/voice/games. Own Cargo workspace. | 257 |
| `packaging/` | Lodestone's flatpak, AUR, linux desktop files. (Beacon has its own `beacon/flatpak`, `beacon/packaging`.) | 18 |
| `docs/` | Plug-in guide, API notes, security reviews | 6 |
| `assets/` | Lodestone logo (also copied at `ui/lodestone.svg`, `src-tauri/icons`) | 2 |
| `scripts/` | release.sh, release-beacon.sh, install.sh, check-network.py | 4 |
| `.github/workflows` | 6 workflows (checks, release, beacon-release ...) | 7 |
| root files | README, Project.md, RELEASING, SECURITY, AGENTS, CLAUDE, network-hosts.txt, LICENSE | 8 |

## Inside beacon/
`app/` (desktop client: `src` 6 Rust files + `ui` 106 files), `mobile/` (93, Android Tauri project), `server/` (14), `client/` (7, shared lib), `media/` (9, voice), `flatpak/`, `packaging/windows`, `branding/`, `tools/`, plus 4 planning docs (`MOBILE-PLAN`, `NAMING-PLAN`, `PLUGIN`, `PROTOCOL`), `Dockerfile`, two compose files.

## Inside beacon/app/ui (the messiest folder, 106 files)
- Loose at the top: `app.js` (4,960 lines), `beatemup.js`, `bomber.js`, `brawl.js`, `cosmetics.js`, `input.js`, `sfx.js`, `emoji.js`, `index.html`, `style.css`, `bomber-atlas.png`, `bomber-parts.png`, `brawl-atlas.png`.
- Folders: `sprites/` (42 hero/costume sheets), `beatemup/` (25), `menu/` (9), `portraits/` (7), `stages/` (5), `bomber_stages/` (5).
- Every asset is compiled into the app by an `include_bytes!` line in `beacon/app/src/web.rs` (96 of them). Moving any file means editing its line there and its URL in the JS.

## What looks wrong
1. Lodestone's own code is at the repo root while Beacon and Kiln each have a folder: three products, two layouts.
2. Three games + the chat app share one flat `beacon/app/ui` folder; game assets are split across `beatemup/`, `bomber_stages/`, `stages/` and the loose atlases, with inconsistent names (`bomber_stages` vs `beatemup/backgrounds`).
3. Two logo copies (`assets/` and `ui/` and `src-tauri/icons`).
4. Planning docs (`MOBILE-PLAN`, `NAMING-PLAN`) sit next to live protocol docs in `beacon/`.
5. `web.rs` has 96 hand-written `include_bytes!` constants, which is why nobody wants to move files.
6. Project.md is 22 KB and growing.

## What a move would touch
- Moving `src-tauri/` + `ui/` into `lodestone/`: `.github/workflows` (checks, release: ~15 path lines), `scripts/release.sh`, `scripts/check-network.py`, flatpak + AUR build files, `RELEASING.md`, `AGENTS.md` (rule file names paths), Cargo workspace paths. High risk, needs a test build on Linux and Windows.
- Regrouping `beacon/app/ui`: `web.rs` (96 lines) + the JS URLs. Medium risk, mechanical, testable by running Beacon and loading every game.

## Suggested order (after the prerelease)
1. Group Beacon UI: `ui/games/{streets,brawl,bomber}/`, `ui/shared/`, keep `sprites/`; generate `web.rs` asset list from a folder walk so new art needs no Rust edit.
2. Move planning docs into `beacon/docs/`; keep one logo source.
3. Last: move Lodestone into `lodestone/` as its own PR with CI paths changed and a Windows build check.

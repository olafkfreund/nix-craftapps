---
status: approved
issue: 54
intent: intent/2026-12-09-54-daily-update.md
---

# Spec: unblock the daily Craft app update

Decisions on the intent's open questions (approved without an answer, so
these are the recommendations; change them at spec approval):
held-back apps no longer fail the run (Q1); #52 and #21 stay out of this
task (Q2).

## Design

1. **Roots for wordcraft and texturecraft** (`modules/common.nix`).
   Add `wordcraft = roots;` and `texturecraft = roots;` to `mcpArgs`, and
   extend the comment above `roots` to name them. Their servers then start
   as `mcp --automation-read-root / --automation-write-root /`, which both
   accept (texturecraft also takes `--read-root`/`--write-root`; the
   `--automation-*` aliases keep one shared list). Trial on 2026-12-09:
   `nix flake check` passes with all eight pending updates.

2. **solidcraft's macOS CLI zip** (`scripts/update.py`).
   `asset_names(app, version, system, names)` gets the release's asset
   names. For darwin it returns the universal DMG plus the CLI zip
   `<app>-cli-<v>-macos-universal.zip` if present, else
   `<app>-cli-<v>-macos-aarch64.zip` (the only Mac this flake builds for).
   `systems_in` and `entry_for` pass the names. The "every system" rule is
   unchanged: a darwin entry still needs a DMG and a CLI zip. No change to
   `package.nix`: its `${name}-cli-*/${name}-cli` glob already matches
   `solidcraft-cli-<v>-macos-aarch64/solidcraft-cli`.
   Self-test: one case for the aarch64 zip, one that universal wins when
   both exist.

3. **A held-back app no longer blocks the others** (`scripts/update.py`).
   `entry_for` raises a dedicated `Incomplete` error for "lacks <systems>".
   `main` keeps the old entry, prints
   `<app>: held back: v<x> lacks [...]` to **stdout** (so it lands in the
   PR body) plus a `::warning::` line, and does **not** count it as a
   failure. Any other error (API, network, prefetch) still exits 1.
   `--check` is unchanged (exit 1 when behind).

4. **Workflow output** (`.github/workflows/update.yml`).
   The update step captures the script's stdout, always writes the
   `summary<<EOF … EOF` block, then exits with the script's status, so a
   real failure still fails the job and files/updates #54, but without
   the "Matching delimiter not found" error.

5. **Docs.** Add WordCraft and TextureCraft to the "rooted at `/`" lists:
   `README.md:350`, `llms.txt:16`, `AGENTS.md:148` (MCP trap),
   `skills/craftapps/SKILL.md:128`. AGENTS.md:65 (darwin layout) and the
   "Every system" rule mention that a CLI zip may be universal or aarch64.

6. **Run it.** After merge: `gh workflow run update.yml`, watch it, and
   watch the dispatched `ci.yml` on `update/craft-apps` until automerge.
   The green run closes #54 by itself.

## Alternatives rejected

- **Use `--headless` or drop wordcraft/texturecraft from the `mcp`
  check.** `--headless` alone still needs roots (tested); dropping the
  check would ship dead servers.
- **Narrower roots (e.g. `$HOME`).** Inconsistent with the other rooted
  servers, and a system module has no single user's home.
- **Use solidcraft's per-arch DMG too.** The universal DMG is still
  published; changing it adds risk for nothing.
- **Relax the "every system" refusal.** AGENTS.md forbids it; the fix is
  to read the new name, not to accept a missing system.
- **Keep failing the whole run on one held-back app.** That is what
  blocked eighteen apps for five days.

## Risks

- wordcraft and texturecraft servers get read/write access rooted at
  `/`, as three apps already have. Users who want less set
  `apps.<app>.mcp.args`.
- texturecraft's bridge mode (`--bridge PORT`) may reject or require the
  roots; the plan checks `texturecraft-cli mcp --help` and documents it
  in SKILL.md's bridge table as for anicraft.
- A held-back app is now only a warning plus a PR-body line; if upstream
  never finishes uploading, it could lag unnoticed. The PR body and run
  annotations show it every day.
- solidcraft on macOS: no real-Mac test (#21); the darwin CI runner
  builds it and runs `--version` and MCP `initialize`.

## Verification

- `python3 scripts/update.py --self-test` passes with the new cases.
- `nix flake check -L` on the branch (current pins) passes.
- `nix run nixpkgs#actionlint -- .github/workflows/*.yml` clean.
- Dry run on a scratch copy: `python3 scripts/update.py` exits 0, prints
  nine updates including `solidcraft: 0.54.1 -> 0.59.0`, and
  `nix flake check -L` passes on the result (apps.json not committed: the
  workflow produces it).
- After merge: `update` run green → PR "chore: update Craft apps" →
  `ci.yml` green on three runners → automerge → #54 closed.

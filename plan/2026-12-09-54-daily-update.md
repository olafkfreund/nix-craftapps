---
status: draft
issue: 54
spec: spec/2026-12-09-54-daily-update.md
tiers:
  1: "light — two mcpArgs lines and a comment, checked by the mcp check"
  2: "standard — new branch logic in the updater, regression-checked by --self-test and a dry run"
  3: "light — one workflow step, checked by actionlint"
  4: "light — documentation, checked by grep"
  5: "light — runs checks only, no edits"
reviewers:
  - "codex (plan): agent-team plan review; step 2 is standard"
  - "codex (diff): agent-team diff review by a provider other than the implementer (Claude)"
files:
  - modules/common.nix
  - scripts/update.py
  - .github/workflows/update.yml
  - README.md
  - llms.txt
  - AGENTS.md
  - skills/craftapps/SKILL.md
  - plan/2026-12-09-54-daily-update.md
dependencies: []
---

# Plan: unblock the daily Craft app update

Approved decisions (from the spec), so the plan stands alone:

- wordcraft (0.20+) and texturecraft (0.7+) MCP servers refuse to start
  without file roots. Give both `roots` (`--automation-read-root /
  --automation-write-root /`) in `mcpArgs`, like photocraft, figcraft,
  anicraft.
- solidcraft (0.58+) ships its macOS CLI as `<app>-cli-<v>-macos-aarch64.zip`
  (no universal zip; the DMG is still universal). The updater takes the
  universal CLI zip if present, else the aarch64 one. "Every system,
  always" is unchanged. `package.nix` is not touched (its
  `${name}-cli-*/${name}-cli` glob already matches).
- An app whose release lacks a system is **held back**: old entry kept,
  `<app>: held back: …` on stdout (PR body) plus `::warning::`, not a
  failure. Other errors still exit 1. `--check` unchanged.
- The workflow always writes the `summary<<EOF … EOF` output, then exits
  with the script's status.
- #52 and #21 are out of scope. `apps.json` is never committed here: the
  workflow produces it after merge.

Repo traps (AGENTS.md): never hand-edit `apps.json`; never relax the
every-system refusal; stdlib-only Python; no narrating comments; run
`actionlint` on workflow changes; `nix flake check` and `--self-test`
before committing.

## Steps

1. `modules/common.nix:15-21`: comment becomes "photocraft, figcraft,
   anicraft, wordcraft and texturecraft deny all file access without
   roots; / matches the other servers, which are unrestricted."; in
   `mcpArgs` after `anicraft = roots;` add `texturecraft = roots;` and
   `wordcraft = roots;`. Also run `texturecraft-cli mcp --help` and
   `wordcraft-cli help` to see whether bridge mode (`--bridge`/`--connect`)
   keeps or rejects the roots, for step 4.
   → verify by `nix build .#checks.x86_64-linux.mcp -L` (current pins:
   passes) and, in step 5, the dry run with the new versions.
   Deps: none
   Traps: none

2. `scripts/update.py`:
   - `asset_names(app, version, system, names=())` (~line 61): darwin
     returns `[dmg, cli]` where `cli` is
     `f"{app}-cli-{version}-macos-universal.zip"` if it is in `names` or
     `names` is empty, else `f"{app}-cli-{version}-macos-aarch64.zip"`.
     Linux unchanged.
   - `systems_in` (~72) and `entry_for` (~124) pass the release's asset
     names.
   - `class Incomplete(RuntimeError)`; `entry_for`'s "lacks" raise uses it.
   - `main` (~205): `except Incomplete as e:` prints
     `f"{app}: held back: {e}"` to stdout and
     `f"::warning::{app}: held back: {e}"` to stderr, no `failed.append`;
     the generic `except` stays.
   - `self_test` (~144): existing asset_names asserts keep passing; add
     (a) a release with only `x-cli-1.0.0-macos-aarch64.zip` → darwin
     source's cli url ends in `-macos-aarch64.zip`; (b) both zips →
     universal chosen; (c) an old entry with aarch64-darwin and a release
     without any darwin asset → `entry_for` raises `Incomplete`.
   → verify by `python3 scripts/update.py --self-test` (prints
   `self-test ok`) and `python3 scripts/update.py --check solidcraft`
   (reports solidcraft behind, no "lacks").
   Deps: none
   Traps: stdlib only; keep `--check` semantics.

3. `.github/workflows/update.yml` "Update apps.json" step body becomes:
   ```sh
   status=0
   summary=$(python3 scripts/update.py) || status=$?
   { echo 'summary<<EOF'; echo "$summary"; echo EOF; } >> "$GITHUB_OUTPUT"
   exit "$status"
   ```
   → verify by `nix run nixpkgs#actionlint -- .github/workflows/*.yml`
   (no output, exit 0).
   Deps: none
   Traps: run actionlint.

4. Docs: add WordCraft/TextureCraft to the rooted lists at
   `README.md:350`, `llms.txt:16`, `AGENTS.md:148-151` (MCP trap; plus
   their bridge behaviour from step 1), `skills/craftapps/SKILL.md:128`
   (and the bridge table row for texturecraft/wordcraft if step 1 shows
   they need the roots with a bridge, as anicraft does). `AGENTS.md:65`:
   the CLI zip folder is `<app>-cli-<version>-macos-universal` or
   `-macos-aarch64`; `AGENTS.md:75-78`: a darwin entry needs the DMG and a
   CLI zip (universal, else aarch64), and an incomplete release is held
   back while the other apps update.
   → verify by `grep -n "AniCraft\|anicraft" README.md llms.txt AGENTS.md
   skills/craftapps/SKILL.md` showing WordCraft/TextureCraft next to it,
   and the `skill` check passing.
   Deps: 1, 2
   Traps: SKILL.md description untouched (1,0xx limit).

5. Verification (manager, p620):
   - `python3 scripts/update.py --self-test`; `nix flake check -L` on the
     branch; actionlint.
   - Dry run in a scratch worktree of the branch:
     `python3 scripts/update.py` → exit 0, nine updates incl.
     `solidcraft: 0.54.1 -> 0.59.0`; then `nix flake check -L` → pass.
     Discard the worktree (apps.json is not committed).
   → evidence recorded below.
   Deps: 1-4
   Traps: never commit the dry-run apps.json.

## Post-merge

1. `gh workflow run update.yml`; watch it green; it opens
   "chore: update Craft apps" and dispatches `ci.yml` on
   `update/craft-apps`.
2. Watch `ci.yml` on all three runners until `automerge` merges the PR.
3. Confirm #54 was closed by the green run.

## Tests

- `python3 scripts/update.py --self-test` → `self-test ok`.
- `nix flake check -L` → all checks passed.
- `nix run nixpkgs#actionlint -- .github/workflows/*.yml` → clean.
- Dry run as in step 5.

## Rollback

Revert the merge commit. An update PR already merged can be reverted on
its own; a consumer can pin an app with `apps.<name>.package` or set
`apps.<name>.mcp.args`.

## Deviations

None yet.

## Evidence

## Review triage

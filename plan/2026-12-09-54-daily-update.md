---
status: approved
issue: 54
spec: spec/2026-12-09-54-daily-update.md
tiers:
  1: "light — two mcpArgs lines and a comment, checked by the mcp check"
  2: "standard — new branch logic in the updater, regression-checked by --self-test and the step-4 dry run"
  3: "light — one workflow step, checked by actionlint"
  4: "light — runs checks in a scratch worktree, no repo edits"
  5: "light — documentation, checked by grep and the skill check"
  6: "light — runs checks only, no edits"
reviewers:
  - "codex (plan): agent-team plan review; step 2 is standard"
  - "agy (plan): owner asked for agy as well"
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

1. `modules/common.nix:15`: comment becomes "photocraft, figcraft,
   anicraft, texturecraft and wordcraft deny all file access without
   roots; / matches the other servers, which are unrestricted."; after
   `anicraft = roots;` (line 31) add `texturecraft = roots;` and
   `wordcraft = roots;`.
   → verify by `nix build .#checks.x86_64-linux.mcp -L` on the current
   pins (wordcraft 0.19.1 and texturecraft 0.6.1 answer `initialize` with
   the roots: checked 2026-12-09).
   Deps: none
   Traps: none

2. `scripts/update.py`:
   - `asset_names(app, version, system, names=())` (line 61): darwin
     returns `[dmg, cli]` where `cli` is
     `f"{app}-cli-{version}-macos-universal.zip"` if it is in `names` or
     `names` is empty, else `f"{app}-cli-{version}-macos-aarch64.zip"`.
     Linux unchanged.
   - `systems_in` (line 71) and `entry_for` (the call at line 118) pass
     the release's asset names.
   - `class Incomplete(RuntimeError)`; the "lacks" raise at line 125 uses
     it.
   - `main` (lines 199-218): `except Incomplete as e:` before the generic
     `except`, prints `f"{app}: held back: {e}"` to stdout and
     `f"::warning::{app}: held back: {e}"` to stderr, no `failed.append`.
   - `self_test` (line 144): existing asserts keep passing; add
     (a) a release with only `x-cli-1.0.0-macos-aarch64.zip` → the darwin
     source's cli url ends in `-macos-aarch64.zip`; (b) both zips →
     universal chosen; (c) an old entry with aarch64-darwin and a release
     without darwin assets → `entry_for` raises `Incomplete`.
   → verify by `python3 scripts/update.py --self-test` (`self-test ok`);
   the live check is step 4.
   Deps: none
   Traps: stdlib only; `--check` semantics unchanged.

3. `.github/workflows/update.yml` "Update apps.json" step body (lines
   24-29) becomes:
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

4. Dry run in a scratch worktree of the branch (no repo edits):
   `GITHUB_TOKEN=$(gh auth token) python3 scripts/update.py` → exit 0,
   nine updates incl. `solidcraft: 0.54.1 -> 0.59.0`, no "held back";
   the new solidcraft darwin `cli.url` ends in `-macos-aarch64.zip`;
   `nix flake check -L` → pass. In the same worktree, read
   `texturecraft-cli mcp --help` and `wordcraft-cli help` from the NEW
   builds (0.7.2, 0.21.0) to see whether bridge mode keeps or rejects
   the roots, for step 5. Remove the worktree; its apps.json is not
   committed.
   Deps: 1, 2
   Traps: never commit the dry-run apps.json.

5. Docs: add WordCraft and TextureCraft to the rooted lists at
   `README.md:350`, `llms.txt:16`, `AGENTS.md:148-152` (MCP trap, plus
   their bridge behaviour from step 4), `skills/craftapps/SKILL.md:128`
   (and the bridge-table rows if step 4 shows they need the roots with a
   bridge, as anicraft does). `AGENTS.md:65`: the CLI zip folder is
   `<app>-cli-<version>-macos-universal` or `-macos-aarch64`;
   `AGENTS.md:75-78`: a darwin entry needs the DMG and a CLI zip
   (universal, else aarch64), and an incomplete release is held back
   while the other apps update.
   → verify by `grep -n "AniCraft\|anicraft" README.md llms.txt AGENTS.md
   skills/craftapps/SKILL.md` showing WordCraft and TextureCraft beside it,
   and `nix build .#checks.x86_64-linux.skill`.
   Deps: 4
   Traps: SKILL.md description untouched.

6. Final checks on the branch: `python3 scripts/update.py --self-test`,
   `nix flake check -L`, actionlint → evidence below.
   Deps: 1-5
   Traps: none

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

- 1: `nix build .#checks.x86_64-linux.mcp -L` → exit 0 (current pins, roots for wordcraft 0.19.1 and texturecraft 0.6.1)
- 1 red: `nix flake check -L` on the 2026-12-07 update run → "texturecraft: no initialize result" (mcp needs --read-root and --write-root)
- 2: `python3 scripts/update.py --self-test` → self-test ok (new aarch64-zip, universal-wins and Incomplete cases)
- 2 red: `python3 scripts/update.py` on main, 2026-12-09 → "solidcraft: FAILED: v0.59.0 lacks ['aarch64-darwin']", exit 1
- 3: `nix run nixpkgs#actionlint -- .github/workflows/*.yml` → no output, exit 0
- 4: `python3 scripts/update.py` (scratch worktree) → exit 0, 9 updates incl. "solidcraft: 0.54.1 -> 0.59.0", no stderr; solidcraft darwin cli url ends "-macos-aarch64.zip"
- 4: `nix flake check -L` (scratch worktree, all 9 updates) → exit 0
- 4: `texturecraft-cli mcp --help` (0.7.2) → finds the open window itself, `--bridge` deprecated, roots replace agent folders; `wordcraft-cli help` (0.21.0) → `--connect` deprecated and ignored
- 5: `nix build .#checks.x86_64-linux.skill` → skill description: 1023 chars, exit 0
- 6: `python3 scripts/update.py --self-test` → self-test ok; actionlint → clean; `nix flake check -L` → all checks passed!

## Review triage

- codex-plan r1: not obtained (Codex pane status "weekly 0% left"; the request never started)
- agy-plan r1: not obtained (run cb00daa8: failed, reason denied_actions; its first shell command was blocked)
- agy-plan r2: 3 findings
- agy-plan r2 F1 step 2's `--check solidcraft` cannot show the fix: `--check` never calls `entry_for` (update.py:210) => fixed (plan: live check moved to the step-4 dry run)
- agy-plan r2 F2 bridge-mode `--help` read from the old pins (0.19.1, 0.6.1) says nothing about 0.21.0 / 0.7.2 => fixed (plan: read from the new builds in step 4)
- agy-plan r2 F3 line numbers wrong (anicraft at common.nix:31, raise at update.py:125) => fixed (plan: lines corrected)
- codex-diff r1: not obtained (agent-mcp ask: Codex had no file access under the "no shell commands" prompt; returned no review)
- agy-diff r1: 2 findings
- agy-diff r1 F1 entry_for downloads every available asset before raising Incomplete, so a held-back app re-downloads daily => fixed (c067fdf; self-test asserts nothing is prefetched)
- agy-diff r1 F2 SKILL.md roots paragraph contradicts the new TextureCraft row => fixed (c067fdf)
- codex-diff r2: 3 findings
- codex-diff r2 F1 [blocker] wordcraft 0.20+ / texturecraft 0.7+ route MCP calls to the open window unless --headless => deferred: #55 (the pinned 0.19.1 and 0.6.1 reject --headless: initialize returned no result; add after the update lands)
- codex-diff r2 F2 bridge rows describe only the new versions, not the pinned 0.19.1 / 0.6.1 => fixed (SKILL.md rows now give both)
- codex-diff r2 F3 a universal CLI zip appearing later under the same tag is never picked up => rejected: the aarch64 zip is valid for the only darwin system this flake builds

---
status: draft
issue: 47
spec: spec/2026-12-02-47-catch-up-craft-apps.md
coders:
  3: agy     # large mechanical doc/skill edits across six files: default route for agy
  4: codex   # small, tricky workflow shell (find-or-create issue, close on success): default route for Codex
tiers:
  1: "light — one Nix attrset in modules/common.nix, checked by the mcp flake check"
  2: "light — one table row per app in update.py; apps.json is generated, checked by --self-test and flake check"
  3: "standard — documentation across six files, with the skill length check and a grep acceptance check"
  4: "standard — new workflow logic (two gh steps), checked by actionlint and a read-only gh dry run"
  5: "light — runs checks only, no edits"
  6: "heavy — deployment: nixos-rebuild switch of the live desktop on p620"
  7: "light — push and PR, CI gates the merge"
reviewers:
  - codex    # plan reviewer (agent-team default; Claude is the manager)
  - claude   # diff reviewer: fresh Opus agent, a provider other than agy and Codex, who implement steps 3 and 4
files:
  - plan/2026-12-02-47-catch-up-craft-apps.md
  - modules/common.nix
  - scripts/update.py
  - apps.json              # written by scripts/update.py only
  - flake.lock             # only if the update run bumps it; it does not on a Wednesday
  - README.md
  - llms.txt
  - AGENTS.md
  - docs/GPU.md
  - skills/craftapps/SKILL.md
  - skills/craftapps/routing.md
  - .github/workflows/update.yml
dependencies: []
---

# Plan: unblock daily updates and add the new Craft apps

Approved decisions, carried over from the spec so this plan stands alone:

- **Roots for figcraft and anicraft.** `figcraft-cli mcp` 0.19.0 refuses to
  run headless without `--automation-read-root` and `--automation-write-root`
  (this is what broke the `update` workflow since 2026-11-30). `anicraft-cli
  mcp` 0.3.0 requires both even with `--bridge`. Both get
  `--automation-read-root / --automation-write-root /`, exactly like
  photocraft, from one shared `roots` list in `modules/common.nix`.
- **Three new storytold apps**, all with the generic layout (`bin/<app>`,
  `bin/<app>-cli`, `share/...`) and every system's assets:
  anicraft 0.3.0 ("AniCraft", "Animate-style 2D animation editor", roots,
  5 MCP tools, bridge `--bridge PORT`), materialcraft 0.4.1
  ("MaterialCraft", "Substance Designer-style node-based material designer",
  plain `mcp`, 20 tools, no bridge flag), texturecraft 0.6.1
  ("TextureCraft", "Substance Painter-style 3D texture painting", plain
  `mcp`, 22 tools, bridge `--bridge PORT`). No `--compact`. No change to
  `package.nix`, `default.nix` or `flake.nix`.
- **`apps.json` only via `scripts/update.py`**, which also brings
  effectcraft, figcraft, pdfcraft, soundcraft and vectorcraft current.
- **Update workflow fails loudly:** one open issue labelled
  `update-failure`, created or commented on failure, closed on success.
- **solidcraft is out of scope** (#36 / PR #46 untouched).
- **Live test on p620** with `--override-input`, nixos-config's files and
  lock untouched; rollback by switching without the override.
- Lock bump in nixos-config after merge is a separate change.

## Steps

1. `modules/common.nix:15-28` (`mcpArgs`) — manager.
   Add a `roots` binding in the same `let` above `mcpArgs`:
   `roots = [ "--automation-read-root" "/" "--automation-write-root" "/" ];`
   with the existing photocraft comment moved onto it and reworded to
   "photocraft, figcraft and anicraft deny all file access without roots;
   / matches the other servers, which are unrestricted." Then
   `photocraft = roots; figcraft = roots; anicraft = roots;` in `mcpArgs`
   (anicraft before step 2 is harmless: `mcpArgs.${name} or [ ]` only reads
   names from `apps.json`).
   → Verify: `nix fmt` leaves no diff; `nix build .#checks.x86_64-linux.mcp`
   passes after step 2.
   Traps: do not OR anything with `enableAll`; never touch
   `/etc/claude-code/managed-mcp.json`.

2. `scripts/update.py:18-33` (`APPS`) — manager.
   Add, alphabetically:
   `"anicraft": ("AniCraft", "Animate-style 2D animation editor"),` as the
   first entry, before `"cadcraft"`;
   `"materialcraft": ("MaterialCraft", "Substance Designer-style node-based material designer"),`
   after `"lightcraft"`;
   `"texturecraft": ("TextureCraft", "Substance Painter-style 3D texture painting"),`
   after `"soundcraft"`.
   Then run `python3 scripts/update.py` (all apps).
   → Verify: `python3 scripts/update.py --self-test` passes;
   `python3 scripts/update.py --check` exits 0; `apps.json` has 17 apps,
   each with `x86_64-linux`, `aarch64-linux` and `aarch64-darwin` (+ `cli`).
   Traps: never hand-edit `apps.json`; do not relax the every-system rule;
   Python stays stdlib only.

3. Docs and skill — agy (handoff). Six files, text only:
   - `README.md`: "fourteen" → "seventeen" (lines 5, 7, 80, 546) and three
     rows in the app table near line 27, in the table's existing format:
     `anicraft` / Animate / 2D animation; `materialcraft` / Substance
     Designer / Node-based materials; `texturecraft` / Substance Painter /
     3D texture painting.
   - `llms.txt`: "fourteen" → "seventeen" (line 3); append the three to the
     "App names" list (line 8): anicraft (Animate), materialcraft (Substance
     Designer), texturecraft (Substance Painter).
   - `AGENTS.md`: "fourteen" → "seventeen" (lines 8, 13); "fourteen apps"
     elsewhere in `## What this repository is`; the "MCP" trap (lines
     ~145-150): photocraft, figcraft and anicraft deny file access without
     roots and get `--automation-read-root / --automation-write-root /`;
     replace "A bridged app enforces its own roots, so drop them when you
     switch an app to `--connect`, `--attach` or `--bridge`" with: drop
     them when you switch an app to `--connect` or `--attach`, except
     anicraft, which requires them even with `--bridge`; cadcraft,
     filmcraft, gridcraft and lightcraft reject them (keep that list).
   - `docs/GPU.md`: in the per-app switches section, add
     `ANICRAFT_GPU_BINNING` for anicraft (the string is in the binary;
     do not invent its meaning: "found in the binary, undocumented
     upstream"). materialcraft and texturecraft have only wgpu's generic
     switches; say so in one line if the page lists apps.
   - `skills/craftapps/SKILL.md`: "Fourteen" → "Seventeen" (line 8);
     routing table rows: 2D animation, frame-by-frame, tweening → anicraft;
     procedural PBR material, node graph, Substance Designer → materialcraft;
     paint textures on a 3D model, Substance Painter → texturecraft;
     bridge table (line ~78-92): `anicraft | --bridge PORT`,
     `texturecraft | --bridge PORT`, `materialcraft | no bridge flag in mcp`;
     file-roots paragraph (line ~118): "The packaged PhotoCraft, FigCraft
     and AniCraft servers are rooted at `/`…". The `description` gains
     "2D animation → AniCraft; PBR materials → MaterialCraft; texture
     painting on 3D models → TextureCraft;" and must stay ≤ 1,024 chars
     (it is 1,000 now): shorten existing wording to make room, e.g.
     "Create or edit files with the installed Craft apps instead of writing
     them by hand:" → "Create or edit files with the Craft apps, not by
     hand:" and "understand how an app or program works, or rebuild your own
     version of it" → "understand how an app works or rebuild it". Every
     existing app and trigger must stay.
   - `skills/craftapps/routing.md`: one new bullet line
     `- 2D animation → anicraft; PBR materials → materialcraft; 3D texture painting → texturecraft`.
   → Acceptance check (agy runs it): `grep -c -i 'fourteen' README.md
   llms.txt AGENTS.md skills/craftapps/SKILL.md` prints 0 for each;
   `grep -l anicraft README.md llms.txt AGENTS.md docs/GPU.md
   skills/craftapps/SKILL.md skills/craftapps/routing.md` lists all six;
   the description length one-liner below prints ≤ 1024.
   `python3 -c "import re;t=open('skills/craftapps/SKILL.md').read();print(len(re.search(r'description: \"(.*)\"',t).group(1)))"`
   Manager then runs `nix build .#checks.x86_64-linux.skill`.
   Traps: no narrating comments; don't touch `apps.json`, `.nix` files or
   workflows; never commit, push, switch branches or deploy.

4. `.github/workflows/update.yml` — Codex (handoff).
   - `permissions:` add `issues: write`.
   - Two final steps in the `update` job, both with
     `env: GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}` and the run URL
     `${{ github.server_url }}/${{ github.repository }}/actions/runs/${{ github.run_id }}`:
     - `if: failure()` — `gh label create update-failure --force
       --color B60205 --description "Daily Craft app update is failing"`;
       look up the open issue number with `gh issue list --label
       update-failure --state open --json number -q '.[0].number'`; if set,
       `gh issue comment` it with "Failed again: <run URL>"; else
       `gh issue create --title "Daily Craft app update is failing" --label
       update-failure --body "<run URL>; see the log. Fix, then the next
       green run closes this issue."`.
     - `if: success()` — same lookup; if set, `gh issue close` it with
       comment "Fixed: <run URL>".
   - Keep the existing comments and step order; the new steps go last.
   → Acceptance check (Codex runs it):
   `nix run nixpkgs#actionlint -- .github/workflows/*.yml` is clean (this
   includes shellcheck of the run blocks).
   Manager dry-runs the lookup read-only:
   `gh issue list --label update-failure --state open --json number -q '.[0].number'`
   (prints nothing, exits 0).
   Traps: `GITHUB_TOKEN` PRs don't trigger `pull_request` (unchanged here);
   no third-party actions; never run `gh workflow run`, commit or push.

5. Checks — manager.
   `nix fmt` (no diff), `python3 scripts/update.py --self-test`,
   `nix flake check -L`, `nix run nixpkgs#actionlint -- .github/workflows/*.yml`.
   Then the fresh diff review (Claude, Opus) with only this plan's path,
   `git diff main...` and the reviewer contract. Fix findings, then commit
   steps 1-4 as `feat: add anicraft, materialcraft and texturecraft; fix
   figcraft MCP roots (#47)` and `ci: open an issue when the daily update
   fails (#47)`.

6. Live test on p620 — manager, heavy.
   1. `sudo nixos-rebuild switch --flake ~/.config/nixos#p620
      --override-input nix-craftapps path:/mnt/code/Source-home/GitHub/nix-craftapps
      --no-write-lock-file`
   2. For each of the 17 apps: `timeout 8 <app>; echo $?` in the live
      Wayland session (124 = stayed up); `<app>-cli --version` (matches
      `apps.json`); MCP `initialize` piped into `<app>-cli` with the args
      from `/etc/craftapps/mcp.json` (answers with `"result"`).
   3. Report a 17-row table. On any failure: record it, roll back (below)
      if the desktop is affected, and stop for the owner.
   Traps: never set `hardware.*`; don't edit or commit `~/.config/nixos`;
   p510 is not involved; announce on the agent bus before switching p620.

7. Push and PR — manager.
   `git push -u origin fix/47-catch-up-craft-apps`, open a PR linking
   intent, spec and plan, saying who did which step and the p620 table.
   CI must pass on all three runners before merge. Approving the workflow
   run for PR #46 stays with the owner.

## Tests

- `python3 scripts/update.py --self-test` → OK.
- `python3 scripts/update.py --check` → exit 0.
- `nix flake check -L` → all checks pass (cli, mcp, skill, module,
  darwin-module, hm-module, 17 packages).
- `nix run nixpkgs#actionlint -- .github/workflows/*.yml` → no output.
- p620: 17/17 GUIs exit 124, 17/17 CLI versions match, 17/17 MCP
  `initialize` answer.
- After merge: one manual `workflow_dispatch` of `update` is green and
  leaves no open `update-failure` issue.

## Rollback

- p620: `sudo nixos-rebuild switch --flake ~/.config/nixos#p620` (the
  locked input), or `sudo nixos-rebuild switch --rollback`.
- Repo: revert the PR's squash commit; the next scheduled update re-runs
  on the old `apps.json`.

## Deviations

None yet.

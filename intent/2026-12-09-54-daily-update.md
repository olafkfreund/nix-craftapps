---
status: approved
issue: 54
author: olafkfreund
---

# Intent: unblock the daily Craft app update

## Problem

The daily `update` workflow has failed every day since 2026-12-05 (#54),
so no app has been updated since #51 (2026-12-04). Eight updates are
waiting: craft-anything 0.7.0, figcraft 0.20.0, filmcraft 0.21.1,
materialcraft 0.5.0, photocraft 0.24.4, texturecraft 0.7.2,
vectorcraft 0.25.3, wordcraft 0.21.0, plus solidcraft 0.59.0.

Three causes, reproduced on p620 on 2026-12-09:

1. **wordcraft (0.20+) and texturecraft (0.7+) MCP servers refuse to start
   without file roots.** `wordcraft-cli mcp` → "give both
   --automation-read-root DIR and --automation-write-root DIR";
   `texturecraft-cli mcp` → "mcp needs --read-root and --write-root".
   The `mcp` check fails, so the workflow stops (Dec 5-7). Every user with
   `mcp.enable` would get two dead servers after the next update.
2. **solidcraft changed its macOS CLI asset name.** Since v0.58.0 it ships
   `solidcraft-cli-<v>-macos-aarch64.zip` (and `-x86_64.zip`) instead of
   `-macos-universal.zip`; the DMG is still universal. `update.py` only
   looks for the universal zip, so it reports "lacks aarch64-darwin" and
   exits 1 (Dec 8-9). The zip's inner folder
   (`solidcraft-cli-<v>-macos-aarch64/solidcraft-cli`) already matches the
   builder's `${name}-cli-*` glob.
3. **One refused app blocks every app, and breaks the workflow output.**
   `update.py` writes the other apps' updates but exits 1, so the step
   fails before the PR. Because the step runs with `bash -e`, the closing
   `echo EOF` never runs: "Matching delimiter not found 'EOF'".

Trial (scratch worktree, not committed): with roots for wordcraft and
texturecraft, `nix flake check -L` passes with all eight updates.

## Proposed outcome

- The daily update runs green again, opens its PR with the waiting
  updates (solidcraft included), and that PR auto-merges after CI.
- wordcraft's and texturecraft's packaged MCP servers start.
- solidcraft's newer macOS CLI zips are accepted; the rule "every system,
  or refuse" still holds.
- A workflow failure leaves a readable summary, not an `EOF` error.
- #54 closes on the first green run (the workflow already does that).

## Affected users and systems

- This flake: `modules/common.nix` (`mcpArgs`), `scripts/update.py`
  (darwin asset names + self-test), `.github/workflows/update.yml`,
  docs listing which servers are rooted at `/` (README, llms.txt,
  AGENTS.md, SKILL.md).
- MCP users of wordcraft and texturecraft: their servers get file access
  rooted at `/`, like photocraft, figcraft and anicraft today.
- p620 and razer on their next lock bump.

## Constraints

- AGENTS.md: never hand-edit `apps.json` (the workflow produces it);
  never relax "every system, always"; stdlib-only Python; one builder.
- Run `actionlint` for the workflow change.
- The MailCraft PR #53 is separate and stays as it is.

## Open questions

1. Should one app that is refused (a release still uploading) keep
   failing the whole run, as now, or should the other apps' updates still
   get their PR while the refused app is listed in the PR body and #54?
   I recommend the latter: the refusal rule stays, but one slow upload no
   longer holds back eighteen apps.
2. Other open issues: #52 closes when you merge PR #53 (CI green). #21
   (test on a real Mac) needs a person with a Mac; I can't close it. Leave
   both out of this task?

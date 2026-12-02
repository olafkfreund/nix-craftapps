---
status: approved
issue: 47
author: olafkfreund
---

# Intent: unblock daily updates and add the new Craft apps

## Problem

- The daily `update` workflow has failed every run since 2026-11-30.
  figcraft 0.19.0 refuses to start its MCP server headless without
  `--automation-read-root` and `--automation-write-root`, so the `mcp`
  check fails, `nix flake check` fails, and no update PR opens. One app's
  failure blocks every app.
- As a result effectcraft (0.25.1 → 0.26.0), figcraft (0.18.1 → 0.19.0),
  pdfcraft (0.22.0 → 0.23.2), soundcraft (0.20.1 → 0.21.0) and vectorcraft
  (0.24.1 → 0.25.1) are behind upstream.
- The failure was silent: nobody was told for three days.
- storytold has released three apps this flake does not package:
  anicraft v0.3.0 (2D animation), materialcraft v0.4.1 (node-based
  material designer) and texturecraft v0.6.1 (3D texture painting). Their
  release asset names match the flake's layout (Linux x86_64/aarch64
  tarball, universal DMG, macOS CLI zip); the tarball contents and
  headless MCP behaviour are not yet checked.
- solidcraft (tangency-labs, not storytold) is requested in #36, with an
  outside PR #46 waiting for CI approval.

## Proposed outcome

- `nix flake check` passes on all three runners with every app at the
  upstream version, and the update workflow runs green again.
- When the update workflow fails, the owner learns about it the same day
  instead of finding out by accident.
- anicraft, materialcraft and texturecraft are packages, module switches
  (following `enableAll`), MCP server entries if they answer headless,
  skill/routing entries, and are listed in README, llms.txt and AGENTS.md.
- The apps are installed on a test host and each GUI is launched for real
  (live test), with the result reported per app.

## Affected users and systems

- This flake: `modules/common.nix` (mcpArgs), `scripts/update.py`,
  `apps.json` (via the updater), `.github/workflows/update.yml`,
  `skills/craftapps/`, docs.
- Consumers with `enableAll = true` get three new apps and three new MCP
  servers on their next lock bump.
- The test host (see open questions) gets a rebuild.

## Constraints

- AGENTS.md rules: `apps.json` only through `update.py`; one generic
  builder; every system always; no x86_64-darwin; stdlib-only Python; no
  `hardware.*` options; never write `managed-mcp.json`.
- The skill `description` stays under 1,024 characters.
- CI must pass on all three runners before merge.
- p510 needs the owner's OK before any build or deploy. Agents never
  deploy; the manager does.
- Implementation by agy and Codex goes through `handoff`; they never
  commit, push or deploy.

## Open questions

1. solidcraft: include it in this task (review/adopt PR #46), leave it to
   #46 separately, or decline because it is not a storytold app?
2. Which host for the live test (p620, razer, other)? Deploy by bumping
   nixos-config's lock to this branch, or by `nix run`/`nix build` of the
   branch on that host without touching nixos-config?
3. Failure alerting: is an auto-opened GitHub issue on failure enough, or do
   you want another channel?

---
status: approved
issue: 71
tiers:
  1: "light: one line in a table of defaults, checked by the existing `mcp` check"
  2: "light: documentation and one comment"
reviewers:
  - "codex (diff): agent-team diff review"
files:
  - plan/2026-12-28-71-designcraft-roots.md
  - modules/common.nix
  - modules/nixos.nix
  - README.md
  - AGENTS.md
dependencies: []
---

# Plan: DesignCraft's MCP server gets its file roots

## Why

The daily app update has failed since 2026-12-20, the day DesignCraft 0.23.0 came out. That version's MCP
server refuses to start without `--automation-read-root` and `--automation-write-root`, so our `mcp` check
fails and none of the new app versions arrive. Seven apps are waiting.

## Proposed outcome

- **O1.** DesignCraft's MCP server starts with 0.22.0 (current) and with 0.23.0.
- **O2.** The daily update runs green again.

## Design

Add `designcraft = roots;` to `mcpArgs` in `modules/common.nix`: both roots `/`, the same as PhotoCraft,
FigCraft, AniCraft, TextureCraft and WordCraft. DesignCraft 0.22.0 has the options already, so the fix
does not depend on the update.

This gives an agent nothing it lacks today: 0.22.0 without roots saved a file
outside its own folders (tried on 2026-12-28). An owner who
wants a limit sets `programs.craftapps.apps.designcraft.mcp.args`.

Tried on 2026-12-28 in a scratch copy with all seven new versions: DesignCraft was the only failing server,
and with the line every server starts, with the new versions and with the current ones.

Rejected: narrower roots for DesignCraft only. It would behave differently from the other apps, and agents
could not open files in the owner's projects.

Also corrected here: README and a comment say apps on WebKitGTK 6.0 always crash when `/usr/share/fonts` is
a symlink. They can fail; it also depends on `XDG_DATA_DIRS` (#72).

## Done when

| Outcome | Proven by | When |
| --- | --- | --- |
| O1 the server starts with both versions | the `mcp` check with the current `apps.json` and with the updated one | pre-merge |
| O2 the daily update is green | a run of `update.yml` on main | post-merge |

## Steps

1. `modules/common.nix`: add `designcraft = roots;` after `anicraft`, and name designcraft in the comment above
   `roots` → verify by `nix build .#checks.x86_64-linux.mcp` with both versions of `apps.json`
   Deps: none
   Traps: do not commit the updated `apps.json`; the daily update does that
   Skills: none
2. `README.md` (the `mcp.args` row; the font paragraph under `linkFonts`), `AGENTS.md` (the MCP paragraph),
   `modules/nixos.nix:26` (comment) → verify by `nix fmt -- --ci` and reading the diff
   Deps: none
   Traps: none
   Skills: none

## Post-merge

1. Start `update.yml` by hand. When it is green, its pull request brings the seven new versions and #71 closes.
2. The new versions reach p620 and razer with a later nixos_config bump, which is asked for separately.

## Rollback

Revert the pull request.

## Deviations

None yet.

## Evidence

- 1: `nix build .#checks.x86_64-linux.mcp` → exit 0 with the current versions (DesignCraft 0.22.0)
- 1: `nix build .#checks.x86_64-linux.mcp`, today's new versions in `apps.json` → exit 0 (DesignCraft 0.23.0)
- 1 red: the same with the new versions and without the line → `designcraft: no initialize result`
- 2: `nix fmt -- --ci` → 0 changed
- O1: both runs of step 1

## Review triage

None yet.

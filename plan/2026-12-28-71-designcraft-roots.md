---
status: draft
issue: 71
tiers:
  1: "standard: changed defaults for six apps, with a check that fails without them"
  2: "light: documentation and one comment"
reviewers:
  - "codex (plan): agent-team plan review; step 1 is standard"
  - "codex (diff): agent-team diff review"
files:
  - plan/2026-12-28-71-designcraft-roots.md
  - apps.json
  - flake.nix
  - modules/common.nix
  - modules/nixos.nix
  - README.md
  - AGENTS.md
  - llms.txt
  - skills/craftapps/SKILL.md
dependencies:
  - apps.json
---

# Plan: Craft MCP servers start and stay out of the open window

This replaces the plan approved on 2026-12-28 at `b8f1ebf`, which only gave DesignCraft its file roots. The
review of that change found that it was not enough.

## Why

The daily app update has failed since 2026-12-20, the day DesignCraft 0.23.0 came out. Its MCP server refuses
to start without `--automation-read-root` and `--automation-write-root`, so our `mcp` check fails and none of
the new app versions arrive. Seven apps are waiting.

The new versions change more, and the check does not see it, because it only tests that a server starts:

| App | Change | Without a change here |
| --- | --- | --- |
| DesignCraft 0.23.0 | works in the open window; needs roots | does not start |
| DeckCraft 0.21.0 | works in the open window | an agent edits the owner's open file |
| EffectCraft 0.27.0 | works in the open window; no roots, no files | the same, and saving is refused |

CADCraft, FigCraft and PhotoCraft do this already in the versions we ship. AGENTS.md says our servers are
headless by default. The apps use the window only while the owner lets agents use it.

## Proposed outcome

- **O1.** Every server starts and is headless by default, with the versions we ship.
- **O2.** The check fails when a new version starts to prefer the open window.
- **O3.** The daily update runs green again.

## Design

**Defaults** in `mcpArgs` (`modules/common.nix`):

- CADCraft and DeckCraft: `--headless`. They save files without roots.
- DesignCraft, EffectCraft, FigCraft and PhotoCraft: both roots `/` and `--headless`, like TextureCraft and
  WordCraft today.

The roots give an agent nothing new: DesignCraft 0.22.0 and EffectCraft 0.26.0 without roots saved a file
outside their own folders.

**Versions.** DeckCraft 0.20.0, DesignCraft 0.22.0 and EffectCraft 0.26.0 refuse `--headless`. So their new
versions come in the same pull request, made with `scripts/update.py deckcraft designcraft effectcraft`. The
daily update brings the other four.

**The guard.** All apps found to prefer the open window have the option `--when-closed`. The `mcp` check fails
when `<app>-cli mcp --help` names it and our arguments lack `--headless`. An app that prefers the window
without having that option would still pass.

**For the owner.** Someone who wants an agent to work in the open window drops `--headless` for that app with
`programs.craftapps.apps.<app>.mcp.args`. The skill's table says how for each app.

Rejected:

- Roots only, the first version of this plan: DesignCraft would work in the open window.
- Arguments that depend on the version in `apps.json`: more code, for a state that ends with this pull request.
- Leaving CADCraft, FigCraft and PhotoCraft as they are: the guard would need exceptions for them.

Also corrected here: README and a comment say apps on WebKitGTK 6.0 always crash when `/usr/share/fonts` is a
symlink. They can fail; it also depends on `XDG_DATA_DIRS` (#72).

Tried on 2026-12-28 in a scratch copy: the checks `mcp`, `cli`, `module` and `skill` pass. With `--headless`
taken away from one app at a time, the guard fails for each of the nine apps that have it.

## Done when

| Outcome | Proven by | When |
| --- | --- | --- |
| O1 every server starts and is headless | the `mcp` check | pre-merge |
| O2 the check catches a window-first server | the `mcp` check fails with `--headless` removed from one app | pre-merge |
| O3 the daily update is green | a run of `update.yml` on main | post-merge |

## Steps

1. `apps.json`: update the three apps with `scripts/update.py`. `modules/common.nix`: the defaults above.
   `flake.nix`: the guard in the `mcp` check, and the expected PhotoCraft arguments in the module check
   → verify by `nix build .#checks.x86_64-linux.{mcp,cli,module,skill}`, and by removing `--headless` once per app
   Deps: none
   Traps: change only these three entries in `apps.json`
   Skills: none
2. `README.md` (the `mcp.args` row; the bridge example; the font paragraph under `linkFonts`), `AGENTS.md` (the
   MCP paragraph), `llms.txt` (the servers rooted at `/`), `skills/craftapps/SKILL.md` (the table of window
   options; the servers rooted at `/`), `modules/nixos.nix:26` (comment) → verify by `nix fmt -- --ci`, the
   `skill` check, and reading every place that names an app's arguments:
   `git grep -nE 'headless|rooted at|file roots|--bridge|--attach'`
   Deps: 1
   Traps: the skill's description stays under 1024 characters
   Skills: none

## Post-merge

1. Start `update.yml` by hand. When it is green, its pull request brings the other new versions and #71 closes.
2. The new versions reach p620 and razer with a later nixos_config bump, which is asked for separately.

## Rollback

Revert the pull request.

## Deviations

None yet.

## Evidence

None yet.

## Review triage

- codex-diff r1: 2 findings, on the first version (`9a00d94`)
- codex-diff r1 F1 [blocker] DesignCraft 0.23.0 with roots only works in the open window => fixed (this plan)
- codex-diff r1 F2 SKILL.md and llms.txt do not list DesignCraft among the servers rooted at `/` => fixed (step 2)

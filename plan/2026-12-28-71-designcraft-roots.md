---
status: approved
issue: 71
tiers:
  1: "standard: changed defaults for nine apps, with a check that fails without them"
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

CADCraft, FigCraft, LightCraft, MaterialCraft, PhotoCraft and SolidCraft do this already in the versions we
ship. AGENTS.md says our servers are headless by default. The apps use the window only while the owner lets
agents use it.

## Proposed outcome

- **O1.** Every server starts, and none works in the open window by default. MailCraft is the exception: it
  has no other mode for its window, and asks the owner's consent in its own settings.
- **O2.** The check fails when an app offers `--headless` and our arguments lack it.
- **O3.** The daily update runs green again.

## Design

**Defaults** in `mcpArgs` (`modules/common.nix`):

- CADCraft, DeckCraft, LightCraft and MaterialCraft: `--headless`. LightCraft's `--compact` goes: its help
  says it is the default now, and both ways list 16 tools.
- SolidCraft: `--headless` next to `--allow-any-path`.
- DesignCraft, EffectCraft, FigCraft and PhotoCraft: both roots `/` and `--headless`, like TextureCraft and
  WordCraft today.

The roots give an agent nothing new: DesignCraft 0.22.0 and EffectCraft 0.26.0 without roots saved a file
outside their own folders.

**Versions.** DeckCraft 0.20.0, DesignCraft 0.22.0 and EffectCraft 0.26.0 refuse `--headless`. So their new
versions come in the same pull request, made with `scripts/update.py deckcraft designcraft effectcraft`. The
daily update brings the other four.

**The guard.** The `mcp` check reads `<app>-cli mcp --help` and `<app>-cli --help`, because LightCraft and
MaterialCraft show their MCP options only in the second. It fails when no help can be read, or when the help
names `--headless` and our arguments lack it. An app that uses its window without offering `--headless` would
still pass, as MailCraft does.

**MaterialCraft's files.** Its server has no file access without roots, today and after this change. Granting it
is a separate decision and not part of this plan.

**For the owner.** Someone who wants an agent to work in the open window drops `--headless` for that app with
`programs.craftapps.apps.<app>.mcp.args`. The skill's table says how for each app.

Rejected:

- Roots only, the first version of this plan: DesignCraft would work in the open window.
- Arguments that depend on the version in `apps.json`: more code, for a state that ends with this pull request.
- Leaving the six apps that do it already as they are: the guard would need exceptions for them.
- `--when-closed` as the guard's marker, the first draft of this plan: SolidCraft does not have it.

Also corrected here: README and a comment say apps on WebKitGTK 6.0 always crash when `/usr/share/fonts` is a
symlink. They can fail; it also depends on `XDG_DATA_DIRS` (#72).

Tried on 2026-12-28 in a scratch copy: the checks `mcp`, `cli`, `module` and `skill` pass with the three
updates, and `mcp` also with all seven. With `--headless` taken away from one app at a time, the guard fails
for each of the 12 apps that have it.

## Done when

| Outcome | Proven by | When |
| --- | --- | --- |
| O1 every server starts, none in the open window | the `mcp` check: each server answers, and has `--headless` where offered | pre-merge |
| O2 the check catches a missing `--headless` | the `mcp` check fails for each of the 12 apps with it removed | pre-merge |
| O3 the daily update is green | a run of `update.yml` on main | post-merge |

## Steps

1. `apps.json`: update the three apps with `scripts/update.py`. `modules/common.nix`: the defaults above.
   `flake.nix`: the guard in the `mcp` check, and the expected LightCraft and PhotoCraft arguments in the module
   check → verify by `nix build .#checks.x86_64-linux.{mcp,cli,module,skill}`, and by removing `--headless` once
   per app
   Deps: none
   Traps: change only these three entries in `apps.json`
   Skills: none
2. Documentation, then verify by `nix fmt -- --ci`, the `skill` check, and reading every hit of
   `git grep -nE '"mcp"|--compact|--bridge|--attach|--connect|headless|rooted at|file roots'`:
   - `README.md`: the `mcp.args` row; the full tool list, which is `[ "mcp" "--headless" "--command-tools" ]` for
     LightCraft; the paragraph on VectorCraft's default mode and driving an open app; the paragraph under `linkFonts`
   - `AGENTS.md`: the MCP paragraph
   - `llms.txt`: the default arguments, the full tool list, the servers rooted at `/`
   - `skills/craftapps/SKILL.md`: "Headless first" (the configured server is headless, the bare
     `<app>-cli mcp` may not be), the table of window options, the servers rooted at `/`, the compact tool lists
   - `modules/nixos.nix:26`: the comment on `/usr/share/fonts`
   Deps: 1
   Traps: the skill's description stays under 1024 characters
   Skills: none

## Post-merge

1. Start `update.yml` by hand. When it is green, its pull request brings the other new versions and #71 closes.
2. The new versions reach p620 and razer with a later nixos_config bump, which is asked for separately.

## Rollback

Revert the pull request.

## Deviations

- Step 2: the skill named LightCraft's tool `run_command`. It is `command_run`, so that is corrected too.
- Step 2: the skill's table names dropping `--headless` instead of the old connect options, because five apps now
  call those deprecated.

## Evidence

- 1: `nix flake check -L` → exit 0
- 1: `nix build .#checks.x86_64-linux.mcp` with all seven new versions, in a scratch copy → exit 0
- 1 red: the same check with `--headless` removed from one app at a time → fails for each of the 12 apps
- 2: `nix fmt -- --ci` → 0 changed; the `skill` check passes
- O1: `nix build .#checks.x86_64-linux.mcp` → every server answers, `--headless` is set where offered
- O2: see `1 red`

## Review triage

- codex-diff r1: 2 findings, on the first version (`9a00d94`)
- codex-diff r1 F1 [blocker] DesignCraft 0.23.0 with roots only works in the open window => fixed (this plan)
- codex-diff r1 F2 SKILL.md and llms.txt do not list DesignCraft among the servers rooted at `/` => fixed (step 2)
- codex-plan r1: 4 findings
- codex-plan r1 F1 [blocker] LightCraft and MaterialCraft use the open window too => fixed (Design)
- codex-plan r1 F2 [blocker] the guard reads only `mcp --help` and misses both => fixed (Design)
- codex-plan r1 F3 [blocker] MailCraft uses its window and has no `--headless` => fixed (O1 names the exception)
- codex-plan r1 F4 README, llms.txt and the skill have more passages to correct => fixed (step 2)
- codex-diff r1: 2 findings
- codex-diff r1 F1 the guard takes an error message for help => fixed (`--help` must succeed; a timeout fails)
- codex-diff r1 F2 the skill calls every server windowless, but MailCraft is not => fixed (skill)

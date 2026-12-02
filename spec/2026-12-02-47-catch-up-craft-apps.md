---
status: approved
issue: 47
intent: intent/2026-12-02-47-catch-up-craft-apps.md
---

# Spec: unblock daily updates and add the new Craft apps

Facts below were checked on 2026-12-02 on p620 against the x86_64-linux
release tarballs.

## Design

### 1. MCP roots for figcraft and anicraft

`figcraft-cli mcp` 0.19.0 exits with `headless mcp requires both
--automation-read-root and --automation-write-root`. With `--automation-read-root
/ --automation-write-root /` it answers `initialize`. `anicraft-cli mcp` 0.3.0
makes both roots required arguments (clap error without them), even with
`--bridge`.

- `modules/common.nix` `mcpArgs`: add `figcraft` and `anicraft` with the same
  `--automation-read-root / --automation-write-root /` list photocraft has.
  Factor the list into one `let` binding (`roots`) shared by the three, so
  the comment explaining `/` is written once.
- `AGENTS.md` "MCP" trap: name figcraft and anicraft beside photocraft, and
  correct "drop them when you switch an app to `--connect`, `--attach` or
  `--bridge`": anicraft requires roots even with `--bridge`, and figcraft's
  `--attach` is confined by the attached app.
- `skills/craftapps/SKILL.md` file-roots paragraph: list the apps whose
  default carries roots.

This alone turns the `mcp` check, and so the update workflow, green again.

### 2. Three new apps: anicraft, materialcraft, texturecraft

All three follow the generic layout: `bin/<app>`, `bin/<app>-cli`,
`share/{applications,icons,metainfo,mime,doc}` (anicraft and figcraft also
ship `share/{man,bash-completion,fish,zsh}`, which `cp -r bin share` already
installs; anicraft's extra top-level `anicraft-portable` marker file is not
copied and not needed). Each release has Linux x86_64 and aarch64 tarballs,
the universal DMG and the macOS CLI zip, so all three systems resolve.

| App | Version | Title / description for `APPS` | MCP default | Tools |
|---|---|---|---|---|
| anicraft | 0.3.0 | AniCraft, "Animate-style 2D animation editor" | roots (above) | 5 |
| materialcraft | 0.4.1 | MaterialCraft, "Substance Designer-style node-based material designer" | `mcp` | 20 |
| texturecraft | 0.6.1 | TextureCraft, "Substance Painter-style 3D texture painting" | `mcp` | 22 |

Steps follow AGENTS.md "Adding a new Craft app" exactly:

- `scripts/update.py` `APPS`: three rows (sorted).
- `python3 scripts/update.py` (all apps) writes the three new entries and
  the five bumps (effectcraft 0.26.0, figcraft 0.19.0, pdfcraft 0.23.2,
  soundcraft 0.21.0, vectorcraft 0.25.1, plus whatever is newer on the day).
  No hand edits.
- No change to `package.nix`, `default.nix` or `flake.nix`: packages,
  module switches, the `cli`/`mcp` checks and `default` all derive from
  `apps.json`.
- Docs: README and llms.txt app tables and counts (14 → 17); AGENTS.md
  "fourteen" → "seventeen"; `docs/GPU.md` gets `ANICRAFT_GPU_BINNING`
  (found by `strings`; the other two have only the generic wgpu switches).
- Skill: `skills/craftapps/SKILL.md` bridge flag, routing rows and intents
  (2D animation, procedural PBR materials, 3D texture painting), with the
  `description` kept under 1,024 characters; one line each in
  `skills/craftapps/routing.md`.

### 3. Update workflow: fail loudly

`.github/workflows/update.yml` gains `issues: write` and two final steps:

- `if: failure()`: find the open issue labelled `update-failure`; comment
  the run URL on it, or create it (title "Daily Craft app update is
  failing", label created with `gh label create --force`). One issue, not
  one per day.
- `if: success()`: close the open `update-failure` issue with a comment
  linking the green run.

GitHub mails the repo owner on issue creation, which is the same-day
notice the intent asks for. No new secrets, no third-party action.

### 4. solidcraft stays out of this task

solidcraft is from tangency-labs, not storytold. `update.py` assumes
`storytold/<app>` and the docs describe the storytold apps, so adding it
changes the scope of the repo. That decision stays with #36 / PR #46,
which this task does not touch.

### 5. Live test on p620

p620 is this host and already imports the flake through
`~/.config/nixos` (`features.craftapps`, every app on by default, MCP and
skill on). The manager, not an agent:

1. `nix flake check -L` on the branch (x86_64-linux).
2. `sudo nixos-rebuild switch --flake ~/.config/nixos#p620
   --override-input nix-craftapps path:<repo> --no-write-lock-file`. This
   installs the branch without editing or committing nixos-config.
3. For each of the 17 apps: `timeout 8 <app>` in the live Wayland session
   (124 = stayed up), `<app>-cli --version`, and an MCP `initialize` with
   the args from `/etc/craftapps/mcp.json`.
4. Report a per-app table. Rollback: `sudo nixos-rebuild switch --flake
   ~/.config/nixos#p620` (back to the locked input) or `--rollback`.

Bumping nixos-config's lock after merge is a separate change, as before.

## Alternatives rejected

- **Make `update.yml` skip apps that fail the checks** so one app cannot
  block the rest. It needs per-app check attributes and partial updates,
  and it hides a broken app instead of reporting it. The alert in design 3
  fixes the real failure (silence) with two steps.
- **`--compact` for the new apps.** They list 5 to 22 tools (≤14 KB); the
  flag exists only for pdfcraft and lightcraft's 163 and 388.
- **Narrower roots (`$HOME`) for figcraft and anicraft.** The other servers
  are unrestricted, and photocraft already uses `/`; one rule for all.
  Users can tighten via `apps.<name>.mcp.args`.
- **Adopt PR #46 here.** Out of storytold scope (design 4).
- **Deploy by bumping nixos-config's lock to the branch.** That commits
  to nixos-config for a test; `--override-input` tests the same closure
  with nothing to revert.

## Risks

- Darwin: the three DMGs are not opened on a Mac. `package.nix` reads
  `CFBundleExecutable` generically, and CI's macos-latest runner builds
  them, but GUI launch on a Mac stays untested (#21).
- aarch64-linux tarball layout is assumed equal to x86_64; the
  ubuntu-24.04-arm CI runner builds and runs the CLIs.
- The MCP check runs the new servers headless in the sandbox; materialcraft
  and texturecraft may want a GPU for some tools, but `initialize` does not.
- p620 switch: a bad closure affects the live desktop. Mitigated by the
  generation rollback; nothing else on p620 changes because nixos-config's
  lock is untouched.
- Every `enableAll`/`features.craftapps` consumer gets three more apps and
  MCP servers on their next lock bump (razer included).
- Upstream may ship again before implementation; the updater takes
  whatever is latest, and the checks gate it.

## Verification

- `python3 scripts/update.py --self-test` passes.
- `python3 scripts/update.py --check` exits 0 after the update.
- `nix flake check -L` passes locally, then on all three CI runners.
- `nix run nixpkgs#actionlint -- .github/workflows/*.yml` clean.
- The alert steps are not run on the branch: a dispatch there would also
  push `update/craft-apps` and open a real update PR. They are checked by
  actionlint and by running their `gh` commands read-only (issue search)
  against the repo. After merge, one manual `workflow_dispatch` of
  `update` must be green and leave no open `update-failure` issue.
- p620 live test table: 17/17 GUIs stay up (exit 124), 17/17 CLIs print
  the expected version, 17/17 MCP servers answer `initialize`.

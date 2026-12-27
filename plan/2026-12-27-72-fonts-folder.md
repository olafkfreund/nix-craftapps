---
status: approved
issue: 72
tiers:
  1: "standard: a changed system rule plus a one-time removal, with a VM check that fails before it"
  2: "light: documentation in three files"
reviewers:
  - "codex (plan): agent-team plan review; step 1 is standard"
  - "codex (diff): agent-team diff review"
files:
  - plan/2026-12-27-72-fonts-folder.md
  - modules/nixos.nix
  - flake.nix
  - README.md
  - docs/GPU.md
  - AGENTS.md
dependencies: []
---

# Plan: `/usr/share/fonts` becomes a real folder

## Why

`linkFonts` makes `/usr/share/fonts` a symlink. Apps built on WebKitGTK 6.0 run their pages in a
sandbox that mounts that path, and the sandbox tool (bubblewrap) refuses a symlink there. Such an
app aborts at start. Found with aether 5.2.0, which nixarchy wants to ship.

## Proposed outcome

- **O1.** With `linkFonts` on, bubblewrap can mount `/usr/share/fonts`.
- **O2.** The Craft apps still find every system font there.
- **O3.** A machine that already has the old symlink gets the folder at its next switch, with no manual step.

## Design

`/usr/share/fonts` becomes a folder that holds one link, `system`, to
`/run/current-system/sw/share/X11/fonts`. Measured on 2026-12-27: aether runs with this layout, and
EffectCraft opens the same 423 font files as with the symlink.

`systemd-tmpfiles` does not replace a symlink with a folder ("already exists and is not a
directory"), so a short activation script first removes `/usr/share/fonts`, only when it is a
symlink to exactly our old target. Activation runs before the tmpfiles rules are applied.

Rejected:

- A tmpfiles `r` rule for the removal: from the second run on it exits 73, "Directory not empty".
- A bind mount: more moving parts, and it pins the fonts of one system version.
- Turning `linkFonts` off: the Craft apps' text tools then find no fonts there.
- Turning WebKit's sandbox off: it protects against hostile web content.

The link inside uses a plain `L` rule, not `L+`: `L+` deletes whatever is in its place, `L` leaves it.
A `/usr/share/fonts` folder that someone made themselves is kept, with our link added to it.

Limits:

- With `system.nixos-init.enable`, activation scripts do not run at boot. The change then happens at
  the next switch. That option is off by default.
- Going back to an older version is less gentle: its `L+` rule replaces the whole folder with the
  symlink and deletes what is in it. See Rollback.

## Done when

| Outcome | Proven by | When |
|---|---|---|
| O1 bubblewrap can mount the path | the new VM check | pre-merge |
| O2 fonts are still found | the VM check compares all font files seen through the old and the new layout; EffectCraft's font list is compared under both | pre-merge |
| O3 the old symlink is replaced | the VM check boots with the old rule and switches to the new one | pre-merge |

## Steps

1. `modules/nixos.nix:18-29`: replace the `L+ /usr/share/fonts` rule with
   `d /usr/share/fonts 0755 root root -` and `L /usr/share/fonts/system`; add the activation script;
   correct the option's description. `flake.nix`, beside the `module` check: correct its message, and
   add a NixOS VM check for x86_64-linux that
   - boots a system with the old rule and shows that
     `bwrap --ro-bind / / --ro-bind /usr/share/fonts /usr/share/fonts true` fails,
   - switches to the new rule with `switch-to-configuration test`, and expects a real folder, the exact
     link target, a working `bwrap`, and the same non-empty set of font files,
   - boots the new system with the old symlink on disk, and expects the same,
   - puts a file in a `/usr/share/fonts` folder of its own, switches again, and expects it kept.

   → verify by building that check; it must fail with the old rule in place of the new one
   Deps: none
   Traps: the `module` check matches any rule containing `/usr/share/fonts`, so it alone proves
   nothing; if GitHub's runner has no KVM, the check stays out of `nix flake check` and runs locally
   Skills: none
2. `README.md` (Fonts, Uninstalling, Troubleshooting) and `docs/GPU.md:33,166`: describe the folder,
   and remove it with `sudo rm /usr/share/fonts/system` and `sudo rmdir /usr/share/fonts`.
   `AGENTS.md`: the `modules/nixos.nix` line → verify by `git grep -n '/usr/share/fonts'`, every hit read
   Deps: 1
   Traps: none
   Skills: none

## Post-merge

1. Bump `nix-craftapps` in `nixos_config` and deploy p620 and razer, without a reboot. Check that
   `/usr/share/fonts` is a folder, EffectCraft lists its fonts, and aether starts.

## Tests

The new VM check, `nix flake check`, and the same check with the old rule, which must fail.
Not covered: a Craft app window on a real desktop.

## Rollback

Look in `/usr/share/fonts` first: `ls -A` must show only `system`. If it shows anything else, move that
away, because the old rule deletes it. Then revert the commit and switch; the symlink comes back.

## Deviations

- The user's-own-file test runs on the upgraded machine, not a fresh one: only that machine has a switch command.
- The uninstall text says to check the link's target before removing it (diff review F1).

## Evidence

Both CI runs are on GitHub, on 2026-12-27; the red one is a temporary branch with only `modules/nixos.nix` put back.

- 1: `nix flake check -L` → run 52181983844 at 1c7d5e0: `fonts-folder` passed, 3 of 3 subtests, all three systems green
- 1 red: `nix flake check -L` → run 52181986506, old rule: `test ! -L /usr/share/fonts` failed after the switch
- 2: `git grep -n '/usr/share/fonts'` → every hit read; README, docs/GPU.md and AGENTS.md describe the folder
- O1: `nix flake check -L` → `bwrap` mounts the folder in all three subtests, and refuses the old symlink
- O2: `nix flake check -L` → the same files before and after the switch
- O2: `effectcraft-cli mcp`, `list_fonts` → 423 font files opened and the same list with the symlink and with the folder
- O3: `nix flake check -L` → replaced by a switch and by a boot

## Review triage

- codex-plan r1: 4 findings
- codex-plan r1 F1 [blocker] going back can delete local fonts; `L+` on the child has the same risk => fixed (plan/2026-12-27-72-fonts-folder.md)
- codex-plan r1 F2 [blocker] the VM check supplied the order it should prove; nixos-init is an exception => fixed (plan/2026-12-27-72-fonts-folder.md)
- codex-plan r1 F3 [blocker] one font file does not prove that every font is found => fixed (plan/2026-12-27-72-fonts-folder.md)
- codex-plan r1 F4 the uninstall section and docs/GPU.md were missing => fixed (plan/2026-12-27-72-fonts-folder.md)
- codex-diff r1: 2 findings
- codex-diff r1 F1 the uninstall text could remove a link that is not ours => fixed (1c7d5e0)
- codex-diff r1 F2 the test compared only .ttf files => fixed (1c7d5e0)

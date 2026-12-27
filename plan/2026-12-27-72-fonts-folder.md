---
status: draft
issue: 72
tiers:
  1: "standard: a changed system rule plus a one-time removal, with a VM check that fails before it"
  2: "light: documentation in two files"
reviewers:
  - "codex (plan): agent-team plan review; step 1 is standard"
  - "codex (diff): agent-team diff review"
files:
  - plan/2026-12-27-72-fonts-folder.md
  - modules/nixos.nix
  - flake.nix
  - README.md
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

Risk: low. A `/usr/share/fonts` that someone made themselves is not touched.

## Done when

| Outcome | Proven by | When |
| --- | --- | --- |
| O1 bubblewrap can mount the path | the new VM check | pre-merge |
| O2 fonts are still found | the VM check finds a font file under the folder | pre-merge |
| O3 the old symlink is replaced | the VM check starts from the old symlink and activates again | pre-merge |

## Steps

1. `modules/nixos.nix:23-29`: replace the `L+ /usr/share/fonts` rule with
   `d /usr/share/fonts 0755 root root -` and `L+ /usr/share/fonts/system`; add the activation script.
   `flake.nix`, beside the `module` check: a NixOS VM check for x86_64-linux only. It puts the old
   symlink back, runs the activation and the tmpfiles service, then runs
   `bwrap --ro-bind / / --ro-bind /usr/share/fonts /usr/share/fonts true` and looks for a font file.
   → verify by building that check; it must fail with the old rule
   Deps: none
   Traps: the `module` check matches any rule containing `/usr/share/fonts`, so it alone proves
   nothing; if GitHub's runner has no KVM, the check stays out of `nix flake check` and runs locally
   Skills: none
2. `README.md`, "Fonts" and "Troubleshooting": describe the folder and how to remove it after turning
   the option off. `AGENTS.md`: the `modules/nixos.nix` line → verify by
   `grep -n '/usr/share/fonts' README.md AGENTS.md`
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

Revert the commit. The old `L+` rule may not replace the non-empty folder; if so, delete it by hand.

## Deviations

None yet.

## Evidence

## Review triage

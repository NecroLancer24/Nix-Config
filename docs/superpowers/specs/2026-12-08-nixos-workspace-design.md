# Design: NixOS workspace configuration for viras

Date: 2026-12-08
Status: awaiting approval

## Intent

Make `/home/viras/Nix-Config` the real source of truth for this machine's NixOS
and home-manager setup, tuned as a development workspace:

- minimal KDE Plasma instead of GNOME (no bloat, important features stay)
- fish as the default shell, foot as the terminal
- Neovim with AstroNvim for Next.js work
- Docker Compose for apps and databases
- git tracking every change

The existing `/etc/nixos` configuration stays untouched as the fallback until the
repo config is ready to take over.

## Goals

1. Repo config can be activated on this machine with
   `nixos-rebuild switch --flake .#Necro-NixOS` (explicit attribute; hostname
   auto-selection can't match while the machine is called `nixos`).
2. Minimal KDE Plasma 6 desktop with SDDM, default KDE apps excluded.
3. fish as login shell; foot as terminal; starship/zoxide kept.
4. Neovim + AstroNvim (pinned) with a Nix-provided Next.js toolchain.
5. Docker + docker compose enabled; `viras` in the `docker` group.
6. Nix flakes enabled in the NixOS config (`nix.settings.experimental-features`).
7. GNOME/GDM modules and the nixvim wiring removed.

## Non-goals

- Activating the config in this session (needs sudo password; can be done by the
  user afterwards).
- Touching `/etc/nixos` (it stays the install-time fallback).
- Migrating apps/databases into Compose files (this design only makes Docker
  available).
- Renaming the flake host `Necro-NixOS` or this machine's hostname.
- Merging this machine's hardware-configuration (LUKS, btrfs subvolumes, GRUB)
  into the repo - required *before* any switch on this machine, but a later step.

## Anti-goals

- Shipping the full KDE application suite (Kate, Elisa, Discover, games, ...).
- Fighting AstroNvim inside nixvim.
- Breaking existing home modules (starship, zoxide, git, direnv, nix-index).
- A switch that could brick boot because the repo's boot/filesystem settings
  don't match this machine.

## Constraints

- Machine: NixOS x86_64-linux, LUKS + btrfs, hostname `nixos`, installed at
  stateVersion 26.11 (repo currently says 24.11).
- `nix run` fails here: hostname `nixos` vs flake host `Necro-NixOS`; activation
  uses the explicit attribute instead.
- `nix flake show` fails for x86_64-darwin: nixpkgs 26.11 dropped support, while
  `vira.hs` still builds CI for aarch64-darwin. Leaving darwin alone for now.
- Flakes are not enabled system-wide on this machine, so CLI commands need
  `--extra-experimental-features 'nix-command flakes'` until the config is
  activated.

## Approaches (picked by the user, "all A")

| Decision | Alternatives considered | Picked |
|---|---|---|
| Config source of truth | edit `/etc/nixos` directly | Repo, switch from it later |
| Minimal KDE | hand-picked Plasma packages | plasma6 module + `excludePackages` |
| Shell/terminal | - | fish via home-manager + login shell; foot via home-manager |
| Editor | nixvim hand-built AstroNvim-like | plain neovim, AstroNvim self-managed, toolchain from Nix |
| Containers | podman + compose compat | Docker + docker compose |

## The design

### NixOS side (`modules/nixos/`)

- `gui/gnome.nix` deleted; new `gui/plasma.nix`:
  - `services.displayManager.sddm.enable = true`
  - `services.desktopManager.plasma6.enable = true`
  - `environment.plasma6.excludePackages` with the bloat list
    (`kate`, `elisa`, `discover`, `khelpcenter`, `kmail`, `kontact`,
    `konversation`, `kdeconnect-kde`, `akregator`, `dragon`, `kdenlive`,
    `kget`, `kmix`, `krdc`, `krfb`, `ktorrent`, `okular`, `sweeper`,
    `print-manager`, ...) - final list trimmed in implementation.
  - `gui/default.nix` imports `./plasma.nix` instead of `./gnome.nix`.
- `default.nix` gains:
  - `nix.settings.experimental-features = [ "nix-command" "flakes" ]`
  - `nixpkgs.config.allowUnfree = true`
- New `docker.nix`:
  - `virtualisation.docker.enable = true`
  - `environment.systemPackages = [ pkgs.docker-compose ]`
  - every `myusers` user gets `extraGroups = [ "docker" ]`
- `common/myusers.nix`: add `wheel` and `networkmanager` groups (matching the
  running machine, otherwise a switch would drop sudo/network control).
- Port the important machine settings into the repo (from `/etc/nixos`):
  - NetworkManager, PipeWire + rtkit, timezone `Asia/Jakarta`,
    locales `en_US.UTF-8` + `id_ID.UTF-8`, keymap `us`
  - `programs.nix-ld` with the same libraries
  - Firefox (existing browser; drop google-chrome as bloat)
- CUPS/printing kept (`services.printing.enable`, `print-manager` stays in
  Plasma) - it works on the machine today and is a feature, not bloat.

My calls:

- `services.xserver.enable = true` stays (XWayland/X11 apps).
- `system.stateVersion = "26.11"` and `home.stateVersion = "26.11"` to match
  this machine's install (repo currently says 24.11 for both); easy to
  override if this config is meant for another machine.
- `home-manager.backupFileExtension = "hm-backup"` so the first takeover of
  existing dotfiles (e.g. `~/.bashrc`) doesn't fail or silently overwrite.

### Home side (`modules/home/`)

- `shell.nix`: add `programs.fish.enable`; remove the zsh block; keep bash
  minimal; starship and zoxide stay (they hook into fish automatically).
- NixOS user shell: `users.users.viras.shell = pkgs.fish` (login shell).
- New `foot.nix`: `programs.foot.enable` with small settings (font, pad),
  guarded with `lib.mkIf pkgs.stdenv.isLinux` since `modules/home/default.nix`
  auto-imports it and CI still builds aarch64-darwin.
- `neovim/`: `nixvim.nix` + `default.nix` replaced by `astronvim.nix`:
  - `programs.neovim.enable` with `extraPackages`:
    nodejs, typescript-language-server, tailwindcss-language-server,
    prettier, eslint-lsp (package names verified during planning),
    ripgrep, fd
  - AstroNvim template vendored in `modules/home/neovim/astronvim/`
    (init.lua pinned to an AstroNvim tag, community.lua, plugins/*.lua)
    deployed as `xdg.configFile."nvim"` (recursive)
  - Mason's `ensure_installed` emptied; LSP binaries come from Nix.
- `flake.nix`: drop the `nixvim` input; delete `modules/flake/neovim.nix`.
  `flake.lock` regenerated.

### Git

Already done: repo initialized on `master`, identity
`NecroLancer24 <razantegar7@gmail.com>`, first commit `c5bdf9c`. Implementation
lands as reviewable commits (one per area: kde, shell/terminal, neovim, docker,
misc).

## Acceptance

The plan is done when
`nix build .#nixosConfigurations.<host>.config.system.build.toplevel` succeeds
for the repo host (and the home-manager configuration evaluates). Actually
switching the machine is the user's step, after the hardware merge.

## What is left to the builder

- Exact `excludePackages` list and foot font settings.
- Exact eslint/tailwind LSP package names in nixpkgs.
- The AstroNvim plugin file set to vendor (start from the official template,
  trimmed).
- Whether to keep the `zsh` block in `shell.nix` (design drops it).
- Open question for the user: keep hostname `Necro-NixOS` in the repo (first
  switch renames the machine, then `nix run` works) or rename the repo host to
  `nixos` (machine name stays, activation always uses `.#Necro-NixOS`).

## Risks

- A switch on this machine before hardware/boot settings are merged could break
  booting - activation is deliberately out of scope here.
- `stateVersion` mismatch (repo 24.11 vs machine 26.11) must be settled before
  activation.
- AstroNvim installs plugins at first launch (lazy.nvim), so it is not fully
  Nix-pinned; the AstroNvim version itself is pinned.

# NixOS Workspace Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the Nix-Config repo into viras's real workspace config: minimal KDE Plasma, fish + foot, Neovim with AstroNvim for Next.js, Docker Compose, flakes enabled - built on a side branch, verified by `nix build`, then merged to `master`.

**Architecture:** Pure NixOS/home-manager module work in the existing repo. Each task touches one area, is verified by evaluating the NixOS configuration, and is committed separately on branch `nixos-workspace`. The full system toplevel is built once at the end; only a green build allows the merge to `master`.

**Tech Stack:** Nix flakes (nixos-unified), NixOS 26.11 (nixpkgs-unstable), home-manager, KDE Plasma 6, fish, foot, AstroNvim v7, Docker + Compose.

**Spec:** `docs/superpowers/specs/2026-12-08-nixos-workspace-design.md`

## Global Constraints

- Run every command from the repo root `/home/viras/Nix-Config`.
- Flakes are not enabled system-wide: every nix command MUST be
  `nix --extra-experimental-features 'nix-command flakes' <cmd>`.
- NEVER run `nixos-rebuild switch` / `nix run` in this plan. Verification is
  `nix eval` and `nix build` only.
- Do NOT touch `/etc/nixos`.
- Keep hostname `Necro-NixOS` (repo host stays as is; activation uses the
  explicit attribute `.#Necro-NixOS`).
- All work happens on branch `nixos-workspace`; `master` is only merged into
  after the final build passes.
- `system.stateVersion` and `home.stateVersion` become `"26.11"`.
- Printing (CUPS + `print-manager`) stays.
- Commit after every task.

## Review Focus

1. First home-manager takeover with existing dotfiles (`~/.bashrc`, ...) - must
   not fail or silently overwrite: `backupFileExtension = "hm-backup"` (Task 5).
2. Losing `sudo`/network after a switch because the repo user lacks `wheel` /
   `networkmanager` groups (Task 5).
3. fish as login shell: `/etc/shells` must know fish or logins break
   (Task 6).
4. AstroNvim's Mason trying to install LSPs behind Nix's back - Mason stays
   disabled; LSP binaries come from `extraPackages` (Task 7).
5. Boot breakage from switching before the hardware-configuration merge - the
   plan never switches, only builds (Task 8).

---

## File Structure

```
modules/nixos/
  default.nix           # imports all of the below + openssh (existing)
  nix.nix               # NEW: flakes, allowUnfree, nix-ld
  locale.nix            # NEW: timezone, locales, keymap
  audio.nix             # NEW: pipewire + rtkit
  network.nix           # NEW: NetworkManager
  printing.nix          # NEW: CUPS
  packages.nix          # NEW: small system package set
  docker.nix            # NEW: docker + compose + docker group
  gui/default.nix       # MODIFY: import plasma instead of gnome
  gui/plasma.nix        # NEW (replaces gui/gnome.nix, which is deleted)
  common/myusers.nix    # MODIFY: extra groups, fish shell, backup extension
modules/home/
  shell.nix             # MODIFY: fish in, zsh out
  foot.nix              # NEW
  packages.nix          # MODIFY: nerd font + fontconfig
  neovim/astronvim.nix  # NEW (replaces neovim/nixvim.nix + neovim/default.nix)
  neovim/astronvim/     # NEW: vendored AstroNvim v7 template
modules/flake/neovim.nix # DELETE
flake.nix               # MODIFY: drop nixvim input
configurations/nixos/Necro-NixOS/configuration.nix  # MODIFY: stateVersion
configurations/home/viras.nix                       # MODIFY: stateVersion
```

---

### Task 1: Branch + Nix daemon settings

**Files:**
- Create: `modules/nixos/nix.nix`
- Modify: `modules/nixos/default.nix`

**Interfaces:**
- Produces: flakes enabled for every later nix command on the machine;
  `pkgs` may contain unfree packages; nix-ld available for prebuilt binaries.

- [ ] **Step 1: Create the working branch**

```bash
git checkout master
git checkout -b nixos-workspace
```

- [ ] **Step 2: Write `modules/nixos/nix.nix`**

```nix
{ pkgs, ... }:
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;

  # Run prebuilt binaries (npm global installs etc.)
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      zstd
      curl
      openssl
    ];
  };
}
```

- [ ] **Step 3: Import it in `modules/nixos/default.nix`**

Add `./nix.nix` to the `imports` list (keep the existing
`flake.inputs.self.nixosModules.common` and `services.openssh.enable`).

- [ ] **Step 4: Verify by evaluation**

Run:
```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.nix.settings.experimental-features --json
```
Expected: `["nix-command","flakes"]`

- [ ] **Step 5: Commit**

```bash
git add modules/nixos/nix.nix modules/nixos/default.nix
git commit -m "nixos: enable flakes, unfree packages and nix-ld"
```

---

### Task 2: Machine essentials (locale, audio, network, printing, packages)

**Files:**
- Create: `modules/nixos/locale.nix`, `modules/nixos/audio.nix`,
  `modules/nixos/network.nix`, `modules/nixos/printing.nix`,
  `modules/nixos/packages.nix`
- Modify: `modules/nixos/default.nix` (imports)

**Interfaces:**
- Consumes: nothing.
- Produces: NetworkManager, PipeWire, Asia/Jakarta timezone, en_US + id_ID
  locales, `us` keymap, CUPS - matching what `/etc/nixos` runs today.

- [ ] **Step 1: Write `modules/nixos/locale.nix`**

```nix
{
  time.timeZone = "Asia/Jakarta";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "id_ID.UTF-8";
    LC_IDENTIFICATION = "id_ID.UTF-8";
    LC_MEASUREMENT = "id_ID.UTF-8";
    LC_MONETARY = "id_ID.UTF-8";
    LC_NAME = "id_ID.UTF-8";
    LC_NUMERIC = "id_ID.UTF-8";
    LC_PAPER = "id_ID.UTF-8";
    LC_TELEPHONE = "id_ID.UTF-8";
    LC_TIME = "id_ID.UTF-8";
  };
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };
}
```

- [ ] **Step 2: Write `modules/nixos/audio.nix`**

```nix
{
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
}
```

- [ ] **Step 3: Write `modules/nixos/network.nix`**

```nix
{
  networking.networkmanager.enable = true;
}
```

- [ ] **Step 4: Write `modules/nixos/printing.nix`**

```nix
{
  services.printing.enable = true;
}
```

- [ ] **Step 5: Write `modules/nixos/packages.nix`**

```nix
{ pkgs, ... }:
{
  programs.firefox.enable = true;
  environment.systemPackages = with pkgs; [
    git
    wget
    curl
  ];
}
```

- [ ] **Step 6: Import all five in `modules/nixos/default.nix`**

```nix
imports = [
  flake.inputs.self.nixosModules.common
  ./audio.nix
  ./locale.nix
  ./network.nix
  ./nix.nix
  ./packages.nix
  ./printing.nix
];
```

- [ ] **Step 7: Verify by evaluation**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.networking.networkmanager.enable
```
Expected: `true`

- [ ] **Step 8: Commit**

```bash
git add modules/nixos/
git commit -m "nixos: port machine essentials (locale, audio, network, printing, packages)"
```

---

### Task 3: Minimal KDE Plasma instead of GNOME

**Files:**
- Delete: `modules/nixos/gui/gnome.nix`
- Create: `modules/nixos/gui/plasma.nix`
- Modify: `modules/nixos/gui/default.nix`

**Interfaces:**
- Produces: SDDM + Plasma 6 desktop; every package name below exists in the
  locked nixpkgs `kdePackages` set.

- [ ] **Step 1: Write `modules/nixos/gui/plasma.nix`**

```nix
{ pkgs, ... }:
{
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # Minimal Plasma: drop the full KDE application suite.
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    akregator
    discover
    dragon
    elisa
    kate
    kdenlive
    kdeconnect-kde
    kget
    khelpcenter
    kmail
    kmix
    kontact
    konversation
    krdc
    krfb
    ktorrent
    okular
    sweeper
  ];
}
```

- [ ] **Step 2: Point `modules/nixos/gui/default.nix` at Plasma**

```nix
{
  imports = [
    ./plasma.nix
  ];
  services.xserver.enable = true;
}
```

- [ ] **Step 3: Delete the GNOME module**

```bash
git rm modules/nixos/gui/gnome.nix
```

- [ ] **Step 4: Verify by evaluation**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.services.desktopManager.plasma6.enable
```
Expected: `true`

- [ ] **Step 5: Commit**

```bash
git add modules/nixos/gui/
git commit -m "nixos: replace GNOME with minimal KDE Plasma 6 + SDDM"
```

---

### Task 4: Docker + Compose

**Files:**
- Create: `modules/nixos/docker.nix`
- Modify: `modules/nixos/default.nix` (import)

**Interfaces:**
- Consumes: `config.myusers` (defined in `modules/nixos/common/myusers.nix`).
- Produces: `docker` and `docker-compose` binaries; every myusers account in
  the `docker` group.

- [ ] **Step 1: Write `modules/nixos/docker.nix`**

```nix
{ pkgs, lib, config, ... }:
{
  virtualisation.docker.enable = true;
  environment.systemPackages = [ pkgs.docker-compose ];

  # Let our users talk to the daemon.
  users.users = lib.genAttrs config.myusers (_: {
    extraGroups = [ "docker" ];
  });
}
```

- [ ] **Step 2: Import it in `modules/nixos/default.nix`**

Add `./docker.nix` to `imports`.

- [ ] **Step 3: Verify by evaluation**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.users.users.viras.extraGroups --json
```
Expected: JSON list containing `"docker"`.

- [ ] **Step 4: Commit**

```bash
git add modules/nixos/docker.nix modules/nixos/default.nix
git commit -m "nixos: enable docker + docker compose for myusers"
```

---

### Task 5: Users, home-manager takeover, stateVersion

**Files:**
- Modify: `modules/nixos/common/myusers.nix`
- Modify: `configurations/nixos/Necro-NixOS/configuration.nix`
- Modify: `configurations/home/viras.nix`

**Interfaces:**
- Consumes: `config.myusers`.
- Produces: users with `wheel` + `networkmanager`; fish as their login shell;
  home-manager backs up conflicting files as `*.hm-backup`; stateVersion 26.11.

- [ ] **Step 1: Extend the user definition in `modules/nixos/common/myusers.nix`**

Inside `users.users = mapListToAttrs config.myusers (name: ...)`, extend the
Linux attribute set:

```nix
} // lib.optionalAttrs pkgs.stdenv.isLinux {
  isNormalUser = true;
  extraGroups = [ "wheel" "networkmanager" ];
  shell = pkgs.fish;
}
```

- [ ] **Step 2: Set the backup extension for home-manager**

In the same file, extend the `home-manager` block:

```nix
home-manager = {
  backupFileExtension = "hm-backup";
  users = mapListToAttrs config.myusers (name: {
    imports = [ (self + /configurations/home/${name}.nix) ];
  });
};
```

- [ ] **Step 3: Update `system.stateVersion`**

In `configurations/nixos/Necro-NixOS/configuration.nix`:
`system.stateVersion = "26.11";` (was 24.11 - this machine was installed at
26.11).

- [ ] **Step 4: Update `home.stateVersion`**

In `configurations/home/viras.nix`: `home.stateVersion = "26.11";`

- [ ] **Step 5: Verify by evaluation**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.home-manager.backupFileExtension
```
Expected: `"hm-backup"`

- [ ] **Step 6: Commit**

```bash
git add modules/nixos/common/myusers.nix configurations/
git commit -m "nixos: user groups, fish login shell, hm backup extension, stateVersion 26.11"
```

---

### Task 6: fish, foot, fonts

**Files:**
- Modify: `modules/home/shell.nix`
- Create: `modules/home/foot.nix`
- Modify: `modules/home/packages.nix`
- Modify: `modules/nixos/default.nix` (`programs.fish.enable` for `/etc/shells`)

**Interfaces:**
- Consumes: user shell already set to `pkgs.fish` (Task 5).
- Produces: fish configured via home-manager (starship/zoxide hook it
  automatically), foot terminal with a Nerd Font, `~/.config/fish` managed.

- [ ] **Step 1: Rewrite the shell module `modules/home/shell.nix`**

```nix
{ ... }:
{
  programs = {
    # Fallback shell, system scripts.
    bash.enable = true;

    fish = {
      enable = true;
      interactiveShellInit = ''
        set -g fish_greeting
      '';
    };

    # Type `z <pat>` to cd to some directory
    zoxide.enable = true;

    # Better shell prompt! (hooks into fish automatically)
    starship = {
      enable = true;
      settings = {
        username = {
          style_user = "blue bold";
          style_root = "red bold";
          format = "[$user]($style) ";
          disabled = false;
          show_always = true;
        };
        hostname = {
          ssh_only = false;
          ssh_symbol = "🌐 ";
          format = "on [$hostname](bold red) ";
          trim_at = ".local";
          disabled = false;
        };
      };
    };
  };
}
```

(The zsh block is deliberately dropped - fish is the shell now.)

- [ ] **Step 2: Make fish a valid login shell system-wide**

In `modules/nixos/default.nix` add next to the openssh line:

```nix
programs.fish.enable = true;
```

- [ ] **Step 3: Write `modules/home/foot.nix`**

```nix
{ pkgs, lib, ... }:
{
  # Linux-only terminal; the home module folder is shared with darwin builds.
  programs.foot = lib.mkIf pkgs.stdenv.isLinux {
    enable = true;
    settings = {
      main = {
        font = "JetBrainsMono Nerd Font:size=10";
        pad = "8x8";
      };
    };
  };
}
```

- [ ] **Step 4: Add the Nerd Font in `modules/home/packages.nix`**

Add inside the file's attribute set:

```nix
fonts.fontconfig.enable = true;
```
and in `home.packages`: `nerd-fonts.jetbrains-mono`.

- [ ] **Step 5: Verify by evaluation**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.home-manager.users.viras.programs.fish.enable
```
Expected: `true`

- [ ] **Step 6: Commit**

```bash
git add modules/home modules/nixos/default.nix
git commit -m "home: fish as shell, foot terminal, nerd font"
```

---

### Task 7: Neovim with AstroNvim (v7)

**Files:**
- Delete: `modules/home/neovim/default.nix`, `modules/home/neovim/nixvim.nix`, `modules/flake/neovim.nix`
- Create: `modules/home/neovim/astronvim.nix`, `modules/home/neovim/astronvim/**`
- Modify: `flake.nix`

**Interfaces:**
- Consumes: `git` on PATH (home-manager `programs.git`, already enabled).
- Produces: `~/.config/nvim` managed read-only by home-manager; LSP binaries
  (ts_ls, tailwindcss, eslint, cssls, html, jsonls) from Nix; Mason disabled.

- [ ] **Step 1: Vendor the AstroNvim template**

Template commit: `84b6c9957f7aa36611b963f017bc082a6d60e64f`
(`https://raw.githubusercontent.com/AstroNvim/template/84b6c99<full sha>/<path>`).

Copy into `modules/home/neovim/astronvim/`:
`init.lua`, `lua/polish.lua`, `lua/plugins/astrocore.lua`,
`lua/plugins/astrolsp.lua`, `lua/plugins/astroui.lua`,
`lua/plugins/mason.lua`, `lua/plugins/none-ls.lua`,
`lua/plugins/treesitter.lua`, `lua/plugins/user.lua`, and
`lua/lazy_setup.lua` - but NOT `lua/community.lua`.

- [ ] **Step 2: Adapt `lua/lazy_setup.lua`**

- Remove the line `{ import = "community" },`.
- Keep `version = "^7"` for `AstroNvim/AstroNvim` (the pin).

- [ ] **Step 3: Activate `lua/plugins/astrolsp.lua`**

- Delete the first line `if true then return {} end -- WARN: ...`.
- Set `opts.servers` to:

```lua
servers = {
  "ts_ls",
  "tailwindcss",
  "eslint",
  "cssls",
  "html",
  "jsonls",
},
```

- Leave everything else at template defaults (Mason stays disabled;
  `lua/plugins/mason.lua` keeps its inert guard).

- [ ] **Step 4: Write `modules/home/neovim/astronvim.nix`**

```nix
{ pkgs, ... }:
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    extraPackages = with pkgs; [
      # Next.js toolchain, available on PATH for AstroLSP
      nodejs
      typescript-language-server
      tailwindcss-language-server
      vscode-langservers-extracted # eslint, css, html, json
      prettier
      ripgrep
      fd
    ];
  };

  xdg.configFile."nvim" = {
    source = ./astronvim;
    recursive = true;
  };
}
```

- [ ] **Step 5: Delete the nixvim wiring**

```bash
git rm -r modules/home/neovim/default.nix modules/home/neovim/nixvim.nix modules/flake/neovim.nix
```

- [ ] **Step 6: Drop the nixvim input from `flake.nix`**

Remove:
```nix
nixvim.url = "github:nix-community/nixvim";
nixvim.inputs.nixpkgs.follows = "nixpkgs";
nixvim.inputs.flake-parts.follows = "flake-parts";
```

- [ ] **Step 7: Regenerate `flake.lock`**

```bash
nix --extra-experimental-features 'nix-command flakes' flake lock
```
Expected: lock updates, `nixvim` node disappears.

- [ ] **Step 8: Verify by evaluation**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.home-manager.users.viras.xdg.configFile.\"nvim\".source
```
Expected: a `/nix/store/...` path.

- [ ] **Step 9: Commit**

```bash
git add -A
git commit -m "home: replace nixvim with AstroNvim v7 + Next.js toolchain"
```

---

### Task 8: Full build, then merge to master

**Files:** none (verification only).

- [ ] **Step 1: Evaluate the whole configuration**

```bash
nix --extra-experimental-features 'nix-command flakes' eval \
  .#nixosConfigurations.Necro-NixOS.config.system.build.toplevel.drvPath
```
Expected: a `.drv` path, no evaluation errors.

- [ ] **Step 2: Build the system toplevel**

```bash
nix --extra-experimental-features 'nix-command flakes' build \
  .#nixosConfigurations.Necro-NixOS.config.system.build.toplevel
```
Expected: `result` symlink appears, exit code 0. This may substitute/build
several GB - run it with a long timeout or in the background.

- [ ] **Step 3: Only if the build is green - merge to master**

```bash
git checkout master
git merge --no-ff nixos-workspace -m "Merge branch 'nixos-workspace'"
```

- [ ] **Step 4: Report**

Summarize what was verified (evaluation + full build) and what was NOT done
(no activation - the machine still runs `/etc/nixos`), and remind the user
that hardware-configuration must be merged before switching.

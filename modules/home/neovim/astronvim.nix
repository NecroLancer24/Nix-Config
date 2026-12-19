{ pkgs, lib, ... }:
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    extraPackages = with pkgs; [
      # --- Common -------------------------------------------------------
      ripgrep
      fd
      nodejs # runtime for many language servers
      # treesitter parser builds
      tree-sitter
      gcc

      # --- Web: Next.js / TypeScript -------------------------------------
      typescript-language-server
      tailwindcss-language-server
      vscode-langservers-extracted # eslint, css, html, json
      emmet-language-server
      prettier

      # --- PHP: Laravel --------------------------------------------------
      php
      phpactor # PHP LSP - swap for intelephense if you prefer
      phpPackages.composer
      phpPackages.php-cs-fixer # Pint is a php-cs-fixer wrapper
      blade-formatter

      # --- Rust ----------------------------------------------------------
      rust-analyzer
      rustc
      cargo
      clippy
      rustfmt
    ];
  };

  # Seed ~/.config/nvim once from this repo; afterwards it is a normal
  # writable directory - edit it directly, no rebuild needed.
  home.activation.astronvimConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ ! -e "$HOME/.config/nvim/init.lua" ]; then
      mkdir -p "$HOME/.config/nvim"
      cp -r --no-preserve=mode ${./astronvim}/. "$HOME/.config/nvim/"
    fi
  '';
}

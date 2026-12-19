{ pkgs, ... }:
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    # Python3 provider with pynvim, for plugins written in Python.
    withPython3 = true;

    # Language tooling must be on Neovim's PATH to be usable.
    # Your nvim config itself lives in ~/.config/nvim (editable, no rebuild).
    extraPackages = with pkgs; [
      # --- Common -------------------------------------------------------
      ripgrep
      fd
      nodejs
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
      phpactor
      phpPackages.composer
      phpPackages.php-cs-fixer
      blade-formatter

      # --- Rust ----------------------------------------------------------
      rust-analyzer
      rustc
      cargo
      clippy
      rustfmt
    ];
  };
}

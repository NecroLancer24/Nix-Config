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
      # treesitter parser builds
      tree-sitter
      gcc
    ];
  };

  xdg.configFile."nvim" = {
    source = ./astronvim;
    recursive = true;
  };
}

{ pkgs, ... }:
{
  programs.tmux = {
    enable = true;
    terminal = "tmux-256color";
    historyLimit = 10000;
    baseIndex = 1;
    mouse = true;
    keyMode = "vi";
    escapeTime = 0;

    plugins = with pkgs.tmuxPlugins; [
      sensible
      yank
      catppuccin
    ];

    extraConfig = ''
      # --- prefix ----------------------------------------------------------
      set -g prefix C-a
      unbind C-b
      bind C-a send-prefix

      # --- theme -----------------------------------------------------------
      set -g @catppuccin_flavor "mocha"
      set -g @catppuccin_window_status_style "rounded"

      # --- status bar ------------------------------------------------------
      set -g status-interval 5
      set -g status-position bottom
      set -g status-left-length 40
      set -g status-right-length 60
      # prefix indicator: bar label flips while the prefix key is held
      set -g status-left "#{?client_prefix,#[bg=#f38ba8]#[fg=#1e1e2e]#[bold] PREFIX ,#[bg=#89b4fa]#[fg=#1e1e2e]#[bold] #S }#[bg=#1e1e2e]#[fg=#cdd6f4] "
      # battery widget (script below) + clock
      set -g status-right "#(~/.local/bin/tmux-battery) #[fg=#cdd6f4]| %H:%M "

      # --- copy mode: vim-style ---------------------------------------------
      setw -g mode-keys vi
      bind -T copy-mode-vi v send-keys -X begin-selection
      bind -T copy-mode-vi V send-keys -X select-line
      bind -T copy-mode-vi C-v send-keys -X rectangle-toggle
      bind -T copy-mode-vi y send-keys -X copy-selection-and-cancel
      bind -T copy-mode-vi Escape send-keys -X cancel

      # --- behaviour -------------------------------------------------------
      # new windows start in the current pane's directory
      bind c new-window -c "#{pane_current_path}"

      set -g renumber-windows on
      set -g focus-events on
      setw -g aggressive-resize on
      set -g pane-border-status off
    '';
  };

  # Battery widget for the tmux status bar (reads BAT0 on this machine).
  home.file.".local/bin/tmux-battery" = {
    executable = true;
    text = ''
      #!/bin/sh
      for bat in /sys/class/power_supply/BAT*; do
        [ -d "$bat" ] || continue
        cap=$(cat "$bat/capacity" 2>/dev/null) || continue
        st=$(cat "$bat/status" 2>/dev/null)
        case "$st" in
          Charging) icon="⚡" ;;
          Full)     icon="🔌" ;;
          *)        icon="🔋" ;;
        esac
        color="#[fg=green]"
        [ "$cap" -lt 50 ] && color="#[fg=yellow]"
        [ "$cap" -lt 20 ] && color="#[fg=red]"
        printf '%s%s %s%%' "$color" "$icon" "$cap"
        exit 0
      done
      printf '#[fg=green]🔌 AC'
    '';
  };
}

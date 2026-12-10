# tmux defaults (prefix C-a, vi keys, mouse). Used by desktops via regular-programs.nix
# and by headless boxes via coding-agents.nix.
{...}: {
  programs.tmux = {
    enable = true;
    shortcut = "a";
    mouse = true;
    baseIndex = 1;
    historyLimit = 50000;
    escapeTime = 10;
    keyMode = "vi";
    terminal = "tmux-256color";
    extraConfig = ''
      set -g renumber-windows on
      set -g focus-events on
      set -ga terminal-overrides ",*:RGB"
      set -g pane-border-status top
      set -g pane-border-format "#{?@agent_sidebar, agents , #{pane_index}: #{b:pane_current_path} }"
      bind | split-window -h -c "#{pane_current_path}"
      bind - split-window -v -c "#{pane_current_path}"
      bind c new-window -c "#{pane_current_path}"
      setw -g monitor-activity on
    '';
  };
}

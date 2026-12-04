-- Rex configuration, migrated from Ghostty, tmux and workmux.
-- Sources:
--   ~/.config/ghostty/config.ghostty (+ config-tmux.ghostty, config-zsh.ghostty)
--   ~/.config/tmux/*.conf
-- Apply changes with: rex config reload
--
-- Modules (beside this file):
--   util.lua        shared helpers: terminal process, vim detection, pane directory
--   actions.lua     general custom actions: send_text, kill_session_confirm
--   keys.lua        key bindings migrated from Ghostty and tmux
--   navigation.lua  vim-aware pane navigation (tmux navigation.conf)
--   pickers.lua     floating pickers, lazygit and lazydocker (tmux pickers.conf)
--   config_reader.lua  sesh.toml and workmux files, read through yq
--   sessions.lua    find, create and select sessions from layouts
--   projects.lua    project picker and last session (replaces sesh)
--   worktrees.lua   worktree new and open from .workmux*.yaml (replaces workmux)
--   options.lua     app settings, applied per machine with "Apply Options"

require('actions')
require('keys')
require('navigation')
require('pickers')
require('projects')
require('worktrees')
require('options')

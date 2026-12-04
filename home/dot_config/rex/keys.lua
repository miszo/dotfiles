-- Key bindings migrated from Ghostty and tmux.
-- cmd+k keeps Rex's default (session.switch, the session picker) by choice;
-- Ghostty's clear-screen behaviour on cmd+k is intentionally not migrated.

local util = require('util')
local prefix = util.prefix

-- Ghostty: config.ghostty -----------------------------------------------------
-- keybind=super+ctrl+d=new_split:right
rex.bind('ctrl+cmd+d', 'pane.split', { direction = 'right' })
-- keybind=super+alt+d=new_split:down
rex.bind('alt+cmd+d', 'pane.split', { direction = 'down' })
-- keybind=super+shift+r=reload_config
rex.bind('shift+cmd+r', 'client.config.reload')
-- keybind=super+enter=unbind (replaces Rex default: pane.split.auto)
-- Unbound, Rex sends cmd+enter as ESC [27;9;13~, which zsh prints as text. Under
-- Ghostty + tmux, programs received ESC CR (alt+enter), so send that instead.
rex.bind('cmd+enter', 'send_text', { text = '\27\r' })
-- keybind=super+ctrl+f=unbind (replaces Rex default: client.window.fullscreen.toggle)
rex.unbind('ctrl+cmd+f')

-- Ghostty: config-tmux.ghostty --------------------------------------------------
-- keybind=super+n=text:\x02c (tmux new-window; replaces Rex default: session.new)
rex.bind('cmd+n', 'client.tab.new')

-- Ghostty: config-zsh.ghostty ---------------------------------------------------
-- These replace Rex's default pane.send_key bindings on the same keys.
-- keybind=alt+right=text:\x1be
rex.bind('alt+right', 'send_text', { text = '\27e' })
-- keybind=alt+left=text:\x1bb
rex.bind('alt+left', 'send_text', { text = '\27b' })
-- keybind=alt+backspace=text:\x17
rex.bind('alt+backspace', 'send_text', { text = '\23' })
-- keybind=alt+delete=text:\x1b\x7f
rex.bind('alt+delete', 'send_text', { text = '\27\127' })
-- keybind=super+left=text:\x01
rex.bind('cmd+left', 'send_text', { text = '\1' })
-- keybind=super+right=text:\x05
rex.bind('cmd+right', 'send_text', { text = '\5' })
-- keybind=super+backspace=text:\x15
rex.bind('cmd+backspace', 'send_text', { text = '\21' })

-- tmux (prefix: util.PREFIX) ---------------------------------------------------
-- Press the prefix twice to send it to the terminal.
rex.bind(prefix(util.PREFIX), 'pane.send_key', { key = util.PREFIX })

-- keys.conf:2  bind r source-file ~/.tmux.conf
rex.bind(prefix('r'), 'client.config.reload')
-- keys.conf:5  bind \\ split-window -h
rex.bind(prefix('\\'), 'pane.split', { direction = 'right' })
-- keys.conf:6  bind - split-window -v
rex.bind(prefix('-'), 'pane.split', { direction = 'down' })
-- keys.conf:15 bind-key q kill-pane
rex.bind(prefix('q'), 'pane.close')
-- keys.conf:17 bind-key X confirm-before kill-session
rex.bind(prefix('shift+x'), 'kill_session_confirm')

-- pickers.conf:27 bind -n M-S-H previous-window
rex.bind('alt+shift+h', 'client.tab.previous')
-- pickers.conf:28 bind -n M-S-L next-window
rex.bind('alt+shift+l', 'client.tab.next')

-- tmux built-in defaults that the tmux config relies on without binding them.
rex.bind(prefix('z'), 'pane.zoom') -- resize-pane -Z
rex.bind(prefix('c'), 'client.tab.new') -- new-window
rex.bind(prefix('n'), 'client.tab.next') -- next-window
rex.bind(prefix('p'), 'client.tab.previous') -- previous-window
for i = 1, 9 do -- select-window -t :i (base-index 1)
  rex.bind(prefix(i), 'client.tab.goto', { index = i })
end
rex.bind(prefix('x'), 'pane.close') -- kill-pane
rex.bind(prefix(','), 'client.tab.rename') -- rename-window
rex.bind(prefix('['), 'pane.copy_mode.enter') -- copy-mode
rex.bind(prefix('o'), 'pane.focus_next') -- select-pane -t :.+
rex.bind(prefix('s'), 'session.switch') -- choose-tree -s

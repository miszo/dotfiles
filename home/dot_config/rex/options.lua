-- Rex app settings kept in this config so every machine can apply the same values.
-- Rex 1.0.1 has no load-time setting for app options (rex.set covers resume rules
-- only), so the "Apply Options" action queues the matching client.setting.* actions.
-- Run it from the command palette on each machine after chezmoi apply. Running it
-- again changes nothing. On a new machine, run "Import Synced Themes" first.
local M = {}

-- Rex reads $REX_CONFIG, else $XDG_CONFIG_HOME/rex/init.lua, else ~/.config/rex/init.lua.
local rex_config = os.getenv('REX_CONFIG')
local this_dir = rex_config and rex_config:match('^(.*)/[^/]+$')
  or ((os.getenv('XDG_CONFIG_HOME') or (os.getenv('HOME') .. '/.config')) .. '/rex')

-- Ghostty theme files beside this config, imported by import_themes.
M.theme_dir = this_dir .. '/themes'
M.themes = { dark = 'Catppuccin Mocha', light = 'Catppuccin Latte' }

-- client.setting.<name> and its value, in the order they are applied.
M.settings = {
  -- Interface
  { 'interface.appearance.scheme', 'dark' },
  { 'interface.appearance.tint', true },
  { 'interface.toolbar.layout', 'right' },
  { 'interface.tabs.color', 'always' },
  { 'interface.tabs.shell_icon_theme', 'default' },
  { 'interface.panes.density', 'compact' },

  -- Typography
  { 'terminal.typography.font', 'MonoLisaCode' },
  { 'terminal.typography.size', 14 },
  { 'terminal.advanced_fonts.fallback_fonts', 'Symbols Nerd Font Mono' },
  { 'terminal.advanced_fonts.ligatures', true },
  { 'terminal.advanced_fonts.bold_italic', 'both' },
  { 'terminal.advanced_fonts.smoothing', false },

  -- Colors
  { 'terminal.colors.contrast', true },
  { 'terminal.colors.palette', false },
  { 'terminal.colors.display_p3', false },

  -- Cursor, scrolling, selection
  { 'terminal.cursor.style', 'block' },
  { 'terminal.cursor.force', false },
  { 'terminal.cursor.shaders', false },
  { 'terminal.scrolling.smooth', true },
  { 'terminal.selection.copy_on_select', true },
  { 'terminal.selection.foreground', 'theme' },

  -- Remote hosts
  { 'remote_hosts.ssh.agent', '1password' },
}

-- Client actions without a value, applied after the settings.
M.actions = {
  'client.sidebar.activity.by_priority',
}

rex.action({
  name = 'apply_options',
  title = 'Apply Options',
  category = 'Options',
  keywords = 'settings sync options preferences font theme',
  run = function(ctx, args)
    for _, setting in ipairs(M.settings) do
      rex.client.queue('client.setting.' .. setting[1], { value = setting[2] })
    end
    for _, action in ipairs(M.actions) do
      rex.client.queue(action)
    end
    -- Themes last: a name the app cannot match should not block the settings above.
    rex.client.queue('client.setting.themes.dark.palette', { value = M.themes.dark })
    rex.client.queue('client.setting.themes.light.palette', { value = M.themes.light })
  end,
})

rex.action({
  name = 'import_themes',
  title = 'Import Synced Themes',
  category = 'Options',
  keywords = 'theme import catppuccin ghostty',
  run = function(ctx, args)
    for _, name in pairs(M.themes) do
      rex.client.queue('client.theme.import', { path = M.theme_dir .. '/' .. name })
    end
  end,
})

return M

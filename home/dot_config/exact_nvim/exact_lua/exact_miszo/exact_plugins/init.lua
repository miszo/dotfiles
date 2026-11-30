---@param repo string
local function gh(repo)
  return 'https://github.com/' .. repo
end

require('miszo.plugins.build')

vim.pack.add({
  -- UI
  { src = gh('catppuccin/nvim'), name = 'catppuccin' },
  gh('nvim-mini/mini.icons'),
  gh('folke/snacks.nvim'),
  gh('nvim-lualine/lualine.nvim'),
  gh('folke/which-key.nvim'),
  gh('rachartier/tiny-cmdline.nvim'),
}, { confirm = false })

if #vim.api.nvim_get_runtime_file('lua/miszo/plugins/local.lua', false) > 0 then
  require('miszo.plugins.local')
end

require('miszo.plugins.ui')

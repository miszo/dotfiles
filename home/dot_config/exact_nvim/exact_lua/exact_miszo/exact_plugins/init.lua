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
  -- Treesitter
  { src = gh('nvim-treesitter/nvim-treesitter'), version = 'main' },
  { src = gh('nvim-treesitter/nvim-treesitter-textobjects'), version = 'main' },
  gh('nvim-treesitter/nvim-treesitter-context'),
  gh('windwp/nvim-ts-autotag'),
  gh('RRethy/nvim-treesitter-endwise'),
  gh('LiadOz/nvim-dap-repl-highlights'),
  gh('Wansmer/treesj'),
  gh('alker0/chezmoi.vim'),
  -- LSP
  gh('mason-org/mason.nvim'),
  gh('WhoIsSethDaniel/mason-tool-installer.nvim'),
  gh('b0o/SchemaStore.nvim'),
  gh('folke/lazydev.nvim'),
  gh('rachartier/tiny-inline-diagnostic.nvim'),
  gh('rachartier/tiny-code-action.nvim'),
  -- Completion
  { src = gh('saghen/blink.cmp'), version = vim.version.range('1') },
  gh('rafamadriz/friendly-snippets'),
  -- Libraries
  gh('nvim-lua/plenary.nvim'),
}, { confirm = false })

if #vim.api.nvim_get_runtime_file('lua/miszo/plugins/local.lua', false) > 0 then
  require('miszo.plugins.local')
end

require('miszo.plugins.ui')
require('miszo.plugins.treesitter')
require('miszo.plugins.lsp')
require('miszo.plugins.completion')

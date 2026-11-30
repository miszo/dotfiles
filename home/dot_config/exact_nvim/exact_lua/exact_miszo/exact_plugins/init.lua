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
  -- Editor
  gh('MagicDuck/grug-far.nvim'),
  gh('folke/flash.nvim'),
  gh('folke/trouble.nvim'),
  gh('stevearc/quicker.nvim'),
  gh('folke/todo-comments.nvim'),
  gh('chaoren/vim-wordmotion'),
  gh('vinnymeller/swagger-preview.nvim'),
  gh('rgroli/other.nvim'),
  gh('nvim-mini/mini.bracketed'),
  gh('nvim-mini/mini.move'),
  gh('stevearc/oil.nvim'),
  gh('mbbill/undotree'),
  gh('folke/persistence.nvim'),
  gh('numToStr/Navigator.nvim'),
  -- Coding
  gh('nvim-mini/mini.pairs'),
  gh('nvim-mini/mini.surround'),
  gh('nvim-mini/mini.ai'),
  gh('nvim-mini/mini.hipatterns'),
  gh('gbprod/yanky.nvim'),
  gh('danymat/neogen'),
  gh('monaqa/dial.nvim'),
  gh('ThePrimeagen/refactoring.nvim'),
  gh('lewis6991/async.nvim'),
  -- Formatting, linting, git
  gh('stevearc/conform.nvim'),
  gh('mfussenegger/nvim-lint'),
  gh('lewis6991/gitsigns.nvim'),
  gh('tpope/vim-fugitive'),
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
require('miszo.plugins.editor')
require('miszo.plugins.coding')
require('miszo.plugins.format')
require('miszo.plugins.git')

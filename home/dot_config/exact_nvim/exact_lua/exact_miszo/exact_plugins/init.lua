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
  -- AI
  gh('zbirenbaum/copilot.lua'),
  gh('copilotlsp-nvim/copilot-lsp'),
  gh('folke/sidekick.nvim'),
  -- Debugging and testing
  gh('mfussenegger/nvim-dap'),
  gh('rcarriga/nvim-dap-ui'),
  gh('theHamsta/nvim-dap-virtual-text'),
  gh('jay-babu/mason-nvim-dap.nvim'),
  gh('leoluz/nvim-dap-go'),
  gh('nvim-neotest/neotest'),
  gh('nvim-neotest/nvim-nio'),
  gh('nvim-neotest/neotest-jest'),
  gh('marilari88/neotest-vitest'),
  gh('arthur944/neotest-bun'),
  gh('AkisArou/neotest-nodejs'),
  gh('fredrikaverpil/neotest-golang'),
  gh('olimorris/neotest-rspec'),
  gh('lawrence-laz/neotest-zig'),
  -- Languages and tools
  gh('olexsmir/gopher.nvim'),
  { src = gh('fredrikaverpil/godoc.nvim'), version = vim.version.range('*') },
  gh('adibhanna/laravel.nvim'),
  gh('adibhanna/phprefactoring.nvim'),
  gh('tpope/vim-rails'),
  gh('dmmulroy/ts-error-translator.nvim'),
  gh('typed-rocks/ts-worksheet-neovim'),
  gh('midoBB/nvim-quicktype'),
  gh('MeanderingProgrammer/render-markdown.nvim'),
  gh('selimacerbas/mdkite.nvim'),
  gh('selimacerbas/kitehost.nvim'),
  gh('tpope/vim-dadbod'),
  gh('kristijanhusak/vim-dadbod-completion'),
  gh('kristijanhusak/vim-dadbod-ui'),
  gh('miszo/package-info.nvim'),
  gh('mrjones2014/op.nvim'),
  -- Libraries
  gh('nvim-lua/plenary.nvim'),
  gh('MunifTanjim/nui.nvim'),
}, { confirm = false })

require('miszo.plugins.ui')
require('miszo.plugins.treesitter')
require('miszo.plugins.lsp')
require('miszo.plugins.completion')
require('miszo.plugins.editor')
require('miszo.plugins.coding')
require('miszo.plugins.format')
require('miszo.plugins.git')
require('miszo.plugins.ai')
require('miszo.plugins.debug')
require('miszo.plugins.test')
require('miszo.plugins.lang')

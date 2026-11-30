---@diagnostic disable: missing-fields
---@module 'lazy'
---@type LazySpec[]
local which_key_icons = Miszo.config.icons.ui.which_key
return {
  {
    'folke/which-key.nvim',
    dependencies = { 'nvim-mini/mini.icons' },
    ---@type wk.Config
    opts = {
      preset = 'helix',
      spec = {
        {
          mode = { 'n', 'v' },
          { '<leader><tab>', group = 'tabs' },
          { '<leader>a', group = 'ai sidekick' },
          { '<leader>c', group = 'code' },
          { '<leader>d', group = 'debug' },
          { '<leader>dp', group = 'profiler' },
          { '<leader>f', group = 'file/find' },
          { '<leader>g', group = 'git' },
          { '<leader>gh', group = 'hunks' },
          { '<leader>m', group = 'markdown' },
          { '<leader>mp', group = 'markdown preview' },
          { '<leader>q', group = 'quit/session' },
          { '<leader>s', group = 'search' },
          { '<leader>u', group = 'ui', icon = { icon = which_key_icons.ui, color = 'cyan' } },
          {
            '<leader>x',
            group = 'diagnostics/quickfix',
            icon = { icon = which_key_icons.diagnostics, color = 'green' },
          },
          { '[', group = 'prev' },
          { ']', group = 'next' },
          { 'g', group = 'goto' },
          { 'gs', group = 'surround' },
          { 'z', group = 'fold' },
          {
            '<leader>b',
            group = 'buffer',
            expand = function()
              return require('which-key.extras').expand.buf()
            end,
          },
          {
            '<leader>w',
            group = 'windows',
            proxy = '<c-w>',
            expand = function()
              return require('which-key.extras').expand.win()
            end,
          },
          -- better descriptions
          { 'gx', desc = 'Open with system app' },
          { '<leader>W', group = 'TSWorksheet', icon = which_key_icons.worksheet },
        },
      },
    },
    keys = {
      {
        '<leader>?',
        function()
          require('which-key').show({ global = false })
        end,
        desc = 'Buffer Keymaps (which-key)',
      },
      {
        '<c-w><space>',
        function()
          require('which-key').show({ keys = '<c-w>', loop = true })
        end,
        desc = 'Window Hydra Mode (which-key)',
      },
    },
  },
}

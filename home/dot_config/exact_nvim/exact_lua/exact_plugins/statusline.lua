---@mode 'lazy'
---@type LazySpec[]
return {
  {
    'nvim-lualine/lualine.nvim',
    event = 'VeryLazy',
    dependencies = {
      'nvim-mini/mini.icons',
      'catppuccin/nvim',
    },
    init = function()
      vim.g.lualine_laststatus = vim.o.laststatus
      if vim.fn.argc(-1) > 0 then
        -- set an empty statusline till lualine loads
        vim.o.statusline = ' '
      else
        -- hide the statusline on the starter page
        vim.o.laststatus = 0
      end
    end,

    opts = function()
      local lualine_require = require('lualine_require')
      lualine_require.require = require

      local icons = Miszo.config.icons
      vim.o.laststatus = vim.g.lualine_laststatus

      local opts = {
        options = {
          globalstatus = true,
          theme = 'catppuccin-mocha',
          icons_enabled = true,
          component_separators = { left = '', right = '' },
          section_separators = { left = '', right = '' },
          disabled_filetypes = { 'snacks_dashboard' },
        },
        extensions = { 'lazy' },
        sections = {
          lualine_a = { 'mode' },
          lualine_b = { 'branch' },
          lualine_c = {
            {
              'diagnostics',
              symbols = {
                error = icons.diagnostics.Error,
                warn = icons.diagnostics.Warn,
                info = icons.diagnostics.Info,
                hint = icons.diagnostics.Hint,
              },
            },
            { Miszo.util.statusline.pretty_path() },
          },
          lualine_x = {
            {
              Miszo.util.statusline.macro_recording,
              cond = Miszo.util.statusline.is_recording_macro,
              color = function()
                return { fg = Snacks.util.color('Constant') }
              end,
            },
            'copilot',
            --- Sidekick CLI status
            {
              function()
                local status = require('sidekick.status').cli()
                return Miszo.config.icons.statusline.ai_sidekick .. (#status > 1 and #status or '')
              end,
              cond = function()
                return #require('sidekick.status').cli() > 0
              end,
              color = function()
                return { fg = Snacks.util.color('Special') }
              end,
            },
            {
              function()
                return Miszo.config.icons.statusline.debugger .. require('dap').status()
              end,
              cond = function()
                return package.loaded['dap'] and require('dap').status() ~= ''
              end,
              color = function()
                return { fg = Snacks.util.color('Debug') }
              end,
            },
            {
              require('lazy.status').updates,
              cond = require('lazy.status').has_updates,
              color = function()
                return { fg = Snacks.util.color('Special') }
              end,
            },
            {
              'diff',
              symbols = {
                added = icons.git.added,
                modified = icons.git.modified,
                removed = icons.git.removed,
              },
              source = function()
                local gitsigns = vim.b.gitsigns_status_dict
                if gitsigns then
                  return {
                    added = gitsigns.added,
                    modified = gitsigns.changed,
                    removed = gitsigns.removed,
                  }
                end
              end,
            },
          },
          lualine_y = { 'progress' },
          lualine_z = { 'location' },
        },
      }

      return opts
    end,
    config = function(_, opts)
      require('lualine').setup(opts)
    end,
  },
}

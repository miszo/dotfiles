---@module 'lazy'
---@type LazySpec[]
return {
  {
    name = 'native-lsp',
    dir = vim.fn.stdpath('config'),
    event = 'LazyFile',
    dependencies = {
      'mason-org/mason.nvim',
      'saghen/blink.cmp',
      'mrjones2014/codesettings.nvim',
    },
    config = vim.schedule_wrap(function()
      -- setup auto formatting with lsp
      Miszo.util.formatting.register(Miszo.util.lsp.formatter())

      vim.diagnostic.config({
        virtual_text = false,
        virtual_lines = false,
        underline = true,
        severity_sort = true,
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = Miszo.config.icons.diagnostics.Error,
            [vim.diagnostic.severity.WARN] = Miszo.config.icons.diagnostics.Warn,
            [vim.diagnostic.severity.INFO] = Miszo.config.icons.diagnostics.Info,
            [vim.diagnostic.severity.HINT] = Miszo.config.icons.diagnostics.Hint,
          },
          numhl = { [vim.diagnostic.severity.ERROR] = 'ErrorMsg', [vim.diagnostic.severity.WARN] = 'WarningMsg' },
        },
      })

      vim.lsp.config('lua_ls', {
        before_init = function(_, config)
          local codesettings = require('codesettings')
          config = codesettings.with_local_settings(config.name, config)
        end,
      })

      local mason_lsp_spec = Miszo.util.plugins.get('mason.nvim') or {}
      local mason_lsp_enable = type(mason_lsp_spec.lsp_enable) == 'function' and mason_lsp_spec.lsp_enable() or {}
      local non_mason_lsp_enable = { 'ruby_lsp' }
      local enable_lsp = vim.list_extend({}, mason_lsp_enable)
      vim.list_extend(enable_lsp, non_mason_lsp_enable)

      vim.lsp.enable(enable_lsp, true)

      local typescript_lsp = Miszo.util.lsp.get_typescript_server()
      if vim.lsp.is_enabled and vim.lsp.is_enabled('denols') and vim.lsp.is_enabled(typescript_lsp) then
        ---@param server string
        local resolve = function(server)
          local markers, root_dir = vim.lsp.config[server].root_markers, vim.lsp.config[server].root_dir
          vim.lsp.config(server, {
            root_dir = function(bufnr, on_dir)
              local is_deno = vim.fs.root(bufnr, { 'deno.json', 'deno.jsonc' }) ~= nil
              if is_deno == (server == 'denols') then
                if root_dir then
                  return root_dir(bufnr, on_dir)
                elseif type(markers) == 'table' then
                  local root = vim.fs.root(bufnr, markers)
                  return root and on_dir(root)
                end
              end
            end,
          })
        end
        resolve('denols')
        resolve(typescript_lsp)
      end

      vim.api.nvim_create_user_command(
        'LspCapabilities',
        ':checkhealth lsp-capabilities',
        { desc = 'Show LSP capabilities' }
      )

      local eslint_formatter = Miszo.util.lsp.formatter({
        name = 'eslint: lsp',
        primary = false,
        priority = 200,
        filter = 'eslint',
      })
      Miszo.util.formatting.register(eslint_formatter)
    end),
  },
  {
    'rachartier/tiny-inline-diagnostic.nvim',
    event = 'VeryLazy',
    priority = 1000,
    ---@module 'tiny-inline-diagnostic'
    ---@type PluginConfig
    opts = {
      options = {
        use_icons_from_diagnostic = false,
        set_arrow_to_diag_color = true,
        multilines = {
          enabled = true,
          always_show = true,
          trim_whitespaces = true,
          tabstop = 4,
        },
        format = Miszo.util.diagnostics.format,
        virt_texts = {
          priority = 5120,
        },
      },
    },
    config = function(_, opts)
      require('tiny-inline-diagnostic').setup(opts)
      vim.diagnostic.open_float = Miszo.util.diagnostics.open_float

      Miszo.util.diagnostics.create_rerender_command()
    end,
  },
  {
    'rachartier/tiny-code-action.nvim',
    dependencies = {
      {
        'folke/snacks.nvim',
        opts = {
          terminal = {},
        },
      },
    },
    event = 'LspAttach',
    opts = {
      backend = 'delta',
      backend_opts = {
        delta = {
          header_lines_to_remove = 4,
          args = {
            '--line-numbers',
          },
        },
      },
      picker = {
        'snacks',
        opts = {
          layout = { preset = 'dropdown' },
        },
      },
    },
  },
}

---@diagnostic disable: missing-fields

-- Mason installs LSP servers, linters and formatters.
require('mason').setup({
  ui = {
    border = vim.o.winborder,
  },
})
require('mason-tool-installer').setup({
  ensure_installed = Miszo.config.mason.ensure_installed,
  run_on_start = true,
  integrations = {
    ['mason-lspconfig'] = false,
    ['mason-null-ls'] = false,
  },
})
vim.keymap.set('n', '<leader>cm', '<cmd>Mason<cr>', { desc = 'Mason' })

-- Neovim Lua API types for lua_ls. lua_ls ships the luv types under ${3rd}.
require('lazydev').setup({
  integrations = {
    cmp = false,
  },
  library = {
    { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
    { path = '${3rd}/luassert/library', words = { 'assert' } },
    { path = '${3rd}/busted/library', words = { 'describe' } },
    { path = 'snacks.nvim', words = { 'Snacks' } },
    -- Rex terminal config API types (~/.config/rex/types), loaded only in buffers that call it.
    {
      path = vim.fs.joinpath(vim.env.XDG_CONFIG_HOME or vim.fn.expand('~/.config'), 'rex', 'types'),
      words = { '%f[%w_]rex%.' },
    },
  },
})

-- Diagnostics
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
  -- vim.diagnostic.status() (statusline): the sign icon and count per severity, most severe first.
  -- %$Group$ takes only the group's colours, so the statusline background stays.
  status = {
    format = function(counts)
      local icons = vim.diagnostic.config().signs.text
      local parts = {}
      for _, name in ipairs({ 'Error', 'Warn', 'Info', 'Hint' }) do
        local severity = vim.diagnostic.severity[name:upper()]
        if counts[severity] then
          parts[#parts + 1] = ('%%$DiagnosticSign%s$%s%d'):format(name, icons[severity], counts[severity])
        end
      end
      return table.concat(parts, ' ')
    end,
  },
})

require('tiny-inline-diagnostic').setup({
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
})
vim.diagnostic.open_float = Miszo.util.diagnostics.open_float
Miszo.util.diagnostics.create_rerender_command()

-- Code action picker with delta previews
require('tiny-code-action').setup({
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
})

-- Formatting through LSP (conform registers its own formatter)
Miszo.util.formatting.register(Miszo.util.lsp.formatter())
Miszo.util.formatting.register(Miszo.util.lsp.formatter({
  name = 'eslint: lsp',
  primary = false,
  priority = 200,
  filter = 'eslint',
}))

-- Servers: configs live in lsp/*.lua
local servers = vim.tbl_keys(Miszo.config.mason.lsp_servers)
vim.list_extend(servers, { 'ruby_lsp' }) -- not installed through Mason
vim.lsp.enable(servers)

vim.api.nvim_create_user_command('LspCapabilities', ':checkhealth lsp-capabilities', {
  desc = 'Show LSP capabilities',
})

-- LSP progress as progress messages: ui2 shows them in the message window,
-- and Neovim forwards them to the terminal's native progress bar.
vim.api.nvim_create_autocmd('LspProgress', {
  group = vim.api.nvim_create_augroup('miszo.lsp_progress', { clear = true }),
  callback = function(ev)
    local value = ev.data.params.value
    if type(value) ~= 'table' or not value.kind then
      return
    end
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    local name = client and client.name or 'lsp'
    local done = value.kind == 'end'
    local text = value.message or (done and 'done') or ''
    vim.api.nvim_echo({ { text } }, false, {
      kind = 'progress',
      id = ('miszo.lsp_progress.%s.%s'):format(ev.data.client_id, ev.data.params.token),
      source = name,
      title = value.title or name,
      status = done and 'success' or 'running',
      percent = value.percentage,
    })
  end,
})

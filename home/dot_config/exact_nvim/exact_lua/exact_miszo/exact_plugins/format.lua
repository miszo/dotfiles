-- Formatting (conform.nvim) and linting (nvim-lint)

local formatter_root_markers = {
  oxfmt = {
    '.oxfmtrc.json',
    '.oxfmtrc.jsonc',
    'oxfmt.config.ts',
    'oxfmt.config.mts',
    'oxfmt.config.cts',
    'oxfmt.config.js',
    'oxfmt.config.mjs',
    'oxfmt.config.cjs',
  },
  biome = { 'biome.json', 'biome.jsonc' },
  prettier = {
    '.prettierrc',
    '.prettierrc.json',
    '.prettierrc.yml',
    '.prettierrc.yaml',
    '.prettierrc.json5',
    '.prettierrc.js',
    '.prettierrc.cjs',
    '.prettierrc.mjs',
    '.prettierrc.toml',
    'prettier.config.js',
    'prettier.config.cjs',
    'prettier.config.mjs',
  },
}

-- Formatter config files are looked up from the buffer's directory upwards when formatting,
-- so each file uses its own project's formatter.
---@param formatter string
---@param bufnr integer
local function has_formatter_config(formatter, bufnr)
  local path = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
  return vim.fs.find(formatter_root_markers[formatter], { upward = true, path = path })[1] ~= nil
end

---@param bufnr integer
local get_js_formatter = function(bufnr)
  local has_oxfmt_config = has_formatter_config('oxfmt', bufnr)
  local has_biome_config = has_formatter_config('biome', bufnr)
  local has_prettier_config = has_formatter_config('prettier', bufnr)

  if has_oxfmt_config then
    return { 'oxfmt' }
  end

  if has_biome_config then
    return { 'biome-check' }
  end

  if has_prettier_config then
    return { 'prettierd', lsp_format = 'fallback' }
  end

  -- fallback to lsp formatting
  return { lsp_format = 'fallback' }
end

local ft_with_js_formatter = {
  'astro',
  'svelte',
  'graphql',
  'javascriptreact',
  'typescriptreact',
  'vue',
  'javascript',
  'json',
  'jsonc',
  'json5',
  'typescript',
}

local ft_with_prettier = {
  'markdown',
  'markdown.mdx',
  'handlebars',
  'yaml',
  'css',
  'less',
  'scss',
  'html',
  'eruby',
}

local sql_ft = { 'sql', 'mysql', 'plsql' }

---@param bufnr integer
local prettier_or_lsp = function(bufnr)
  local has_prettier_config = has_formatter_config('prettier', bufnr)
  if has_prettier_config then
    return { 'prettierd', lsp_format = 'fallback' }
  end
  return { lsp_format = 'fallback' }
end

local opts = {}
opts.formatters_by_ft = {
  go = { 'goimports', 'gofmt' },
  lua = { 'stylua' },
  ruby = { 'rubocop' },
  python = { 'isort', 'black' },
  php = { 'pint' },
  sh = { 'shfmt' },
  bash = { 'shfmt' },
}
for _, ft in ipairs(ft_with_js_formatter) do
  opts.formatters_by_ft[ft] = get_js_formatter
end
for _, ft in ipairs(ft_with_prettier) do
  opts.formatters_by_ft[ft] = prettier_or_lsp
end
for _, ft in ipairs(sql_ft) do
  opts.formatters_by_ft[ft] = { 'sqlfluff' }
end
opts.default_format_opts = {
  timeout_ms = 3000,
  async = false, -- not recommended to change
  quiet = false, -- not recommended to change
  lsp_format = 'fallback', -- not recommended to change
}
opts.formatters = {
  injected = { options = { ignore_errors = true } },
  sqlfluff = {
    args = { 'format', '--dialect=ansi', '-' },
  },
  oxfmt = {
    require_cwd = true,
  },
  biome = {
    require_cwd = true,
  },
  prettierd = {
    condition = function(_, ctx)
      return has_formatter_config('prettier', ctx.buf)
    end,
  },
}
require('conform').setup(opts)

Miszo.util.formatting.register({
  name = 'conform.nvim',
  priority = 100,
  primary = true,
  format = function(buf)
    require('conform').format({ bufnr = buf })
  end,
  sources = function(buf)
    local ret = require('conform').list_formatters(buf)
    ---@param v conform.FormatterInfo
    return vim.tbl_map(function(v)
      return v.name
    end, ret)
  end,
})

vim.keymap.set({ 'n', 'v' }, '<leader>cf', function()
  require('conform').format({ timeout_ms = 3000 })
end, { desc = 'Format buffer' })
vim.keymap.set({ 'n', 'v' }, '<leader>cF', function()
  require('conform').format({ formatters = { 'injected' }, timeout_ms = 3000 })
end, { desc = 'Format Injected Langs' })

-- nvim-lint
local function debounce(ms, fn)
  local timer = vim.uv.new_timer()

  if not timer then
    -- If timer creation fails, fallback to immediate execution
    vim.notify('Failed to create timer, executing function immediately.', vim.log.levels.WARN, { title = 'nvim-lint' })
    return function(...)
      local argv = { ... }
      fn(unpack(argv))
    end
  end
  return function(...)
    local argv = { ... }
    timer:start(ms, 0, function()
      timer:stop()
      vim.schedule_wrap(fn)(unpack(argv))
    end)
  end
end

local ft_with_js_linter = {
  'astro',
  'svelte',
  'graphql',
  'javascriptreact',
  'typescriptreact',
  'vue',
  'javascript',
  'json',
  'jsonc',
  'typescript',
}

local lint = require('lint')
-- golangci-lint exits with code 1-3 when it finds issues, so ignore exit codes.
-- Loading nvim-lint's golangcilint module runs `golangci-lint version` and `go env GOMOD`,
-- so it is wrapped in a function that nvim-lint resolves on the first Go lint.
lint.linters.golangcilint = function()
  local linter = require('lint.linters.golangcilint')
  linter = type(linter) == 'function' and linter() or linter
  linter.ignore_exitcode = true
  return linter
end

-- Configure Laravel Pint for linting (using --test mode)
local pint_mason_path = Miszo.util.mason.get_package_install_path('pint')
local pint_cmd = vim.fn.executable(pint_mason_path) == 1 and pint_mason_path or 'pint'

lint.linters.pint = {
  cmd = pint_cmd,
  stdin = false,
  args = { '--test' },
  stream = 'stderr', -- Pint outputs diagnostics to stderr
  ignore_exitcode = true,
  parser = function(output)
    local diagnostics = {}

    if not output or output == '' then
      return diagnostics
    end

    -- Check if output contains style issues
    -- Pint outputs human-readable format by default when there are issues
    if string.find(output, 'FAIL') or string.find(output, 'differs') then
      table.insert(diagnostics, {
        lnum = 0,
        col = 0,
        message = 'Code style issues found - run formatter to fix',
        severity = vim.diagnostic.severity.WARN,
        source = 'pint',
      })
    end

    return diagnostics
  end,
}

-- Configure linters by filetype (using Mason-managed tools)
lint.linters_by_ft = {
  -- Go
  go = { 'golangcilint' },

  -- Lua
  -- lua = { 'luacheck' },

  -- Shell
  sh = { 'shellcheck' },
  bash = { 'shellcheck' },
  zsh = { 'shellcheck' },

  -- PHP/Laravel
  php = { 'pint' },

  -- SQL
  sql = { 'sqlfluff' },
}

-- JavaScript/TypeScript linters - make sure we don't any linters that conflict with the LSP
for _, ft in ipairs(ft_with_js_linter) do
  lint.linters_by_ft[ft] = {}
end

local function try_lint()
  if vim.opt_local.modifiable:get() then
    -- Only lint if linters are available for this filetype
    local linters = lint.linters_by_ft[vim.bo.filetype]
    if linters and #linters > 0 then
      lint.try_lint()
    end
  end
end

-- Auto-lint on save and text changes
local lint_augroup = vim.api.nvim_create_augroup('miszo/lint', { clear = true })
vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'InsertLeave' }, {
  group = lint_augroup,
  callback = debounce(100, try_lint),
})

-- Manual linting command
vim.keymap.set('n', '<leader>cl', function()
  lint.try_lint()
  vim.notify('Linting...', vim.log.levels.INFO, { title = 'nvim-lint' })
end, { desc = 'Trigger linting for current file' })

-- print linters available for current filetype
vim.keymap.set('n', '<leader>cL', function()
  local linters = lint.linters_by_ft[vim.bo.filetype]
  if linters and #linters > 0 then
    vim.notify('Available linters: ' .. table.concat(linters, ', '), vim.log.levels.INFO, { title = 'nvim-lint' })
  else
    vim.notify('No linters available for this filetype', vim.log.levels.WARN, { title = 'nvim-lint' })
  end
end, { desc = 'Show available linters for current filetype' })

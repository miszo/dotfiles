---@type table<string, string>
local lsp_servers = {
  angularls = 'angular-language-server',
  astro = 'astro-language-server',
  bashls = 'bash-language-server',
  copilot = 'copilot-language-server',
  biome = 'biome',
  css_variables = 'css-variables-language-server',
  cssls = 'css-lsp',
  cssmodules_ls = 'cssmodules-language-server',
  docker_compose_language_service = 'docker-compose-language-service',
  dockerls = 'dockerfile-language-server',
  eslint = 'eslint-lsp',
  gopls = 'gopls',
  intelephense = 'intelephense',
  jsonls = 'json-lsp',
  lua_ls = 'lua-language-server',
  marksman = 'marksman',
  oxfmt = 'oxfmt',
  oxlint = 'oxlint',
  phpactor = 'phpactor',
  prismals = 'prisma-language-server',
  svelte = 'svelte-language-server',
  tailwindcss = 'tailwindcss-language-server',
  tsc = 'tsc',
  yamlls = 'yaml-language-server',
  zls = 'zls',
}

local lsp_ensure_installed = vim.tbl_values(lsp_servers)

---@type string[]
local linters_ensure_installed = {
  'erb-lint',
  'golangci-lint',
  'hadolint',
  'luacheck',
  'markdownlint-cli2',
  'phpcs',
  'shellcheck',
  'sqlfluff',
}

---@type string[]
local formatters_ensure_installed = {
  'black',
  'blade-formatter',
  'erb-formatter',
  'gofumpt',
  'goimports',
  'isort',
  'markdown-toc',
  'php-cs-fixer',
  'prettierd',
  'rubocop',
  'shfmt',
  'stylua',
}
-- Mason installs pint with Composer, which only the non-work machine has (PHP comes from mise there).
if vim.fn.executable('composer') == 1 then
  formatters_ensure_installed[#formatters_ensure_installed + 1] = 'pint'
end

-- Tools gopher.nvim runs (:GoTagAdd, :GoImpl, :GoIfErr, :GoTestAdd). json2go (:GoJson) is not in the
-- Mason registry; mise installs it (go:olexsmir.xyz/json2go/cmd/json2go).
---@type string[]
local go_tools_ensure_installed = {
  'gomodifytags',
  'gotests',
  'iferr',
  'impl',
}

---@type string[]
local ensure_installed = vim.list_extend({}, lsp_ensure_installed)
vim.list_extend(ensure_installed, linters_ensure_installed)
vim.list_extend(ensure_installed, formatters_ensure_installed)
vim.list_extend(ensure_installed, go_tools_ensure_installed)
-- Debug adapters (configured by hand in plugins/debug.lua)
vim.list_extend(ensure_installed, require('miszo.config.data.dap').ensure_installed)

local M = {
  lsp_servers = lsp_servers,
  ensure_installed = ensure_installed,
}

return M

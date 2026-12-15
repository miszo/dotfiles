local cmp = require('miszo.util.cmp')
local config_files = require('miszo.util.config_files')
local dap = require('miszo.util.dap')
local diagnostics = require('miszo.util.diagnostics')
local formatting = require('miszo.util.formatting')
local icons = require('miszo.util.icons')
local lsp = require('miszo.util.lsp')
local local_util = require('miszo.util.local')
local mason = require('miszo.util.mason')
local mini = require('miszo.util.mini')
local mux = require('miszo.util.mux')
local pack = require('miszo.util.pack')
local root = require('miszo.util.root')
local session = require('miszo.util.session')
local statusline = require('miszo.util.statusline')
local treesitter = require('miszo.util.treesitter')
local zen = require('miszo.util.zen')

local M = {
  cmp = cmp,
  config_files = config_files,
  dap = dap,
  diagnostics = diagnostics,
  formatting = formatting,
  icons = icons,
  lsp = lsp,
  ['local'] = local_util,
  mason = mason,
  mini = mini,
  mux = mux,
  pack = pack,
  root = root,
  session = session,
  statusline = statusline,
  treesitter = treesitter,
  zen = zen,
}

root.setup()

return M

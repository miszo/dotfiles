local dap = require('miszo.config.data.dap')
local f_types = require('miszo.config.data.filetypes')
local icons = require('miszo.config.data.icons')
local kind_filter = require('miszo.config.data.kind_filter')
local mason = require('miszo.config.data.mason')
local tailwind = require('miszo.config.data.tailwind')
local treesitter = require('miszo.config.data.treesitter')

local M = {
  buftypes = f_types.buftypes,
  dap = dap,
  filetypes = f_types.filetypes,
  icons = icons,
  kind_filter = kind_filter,
  mason = mason,
  tailwind = tailwind,
  treesitter = treesitter,
}

return M

---@class Miszo
---@field config table Data tables from `miszo.config.data` (icons, filetypes, ...).
---@field util table Helpers from `miszo.util` (root, lsp, formatting, ...).
_G.Miszo = {}

Miszo.config = require('miszo.config.data')
Miszo.util = require('miszo.util')

return Miszo

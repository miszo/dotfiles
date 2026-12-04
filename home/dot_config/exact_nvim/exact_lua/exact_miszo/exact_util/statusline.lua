-- Statusline sections for mini.statusline (set up in plugins/ui.lua).
-- Coloured items use `MiszoStatusline*` groups: the source group's foreground on the
-- MiniStatuslineFilename background, so they do not break the bar's background.
local M = {}

local icons = Miszo.config.icons

-- Coloured items: group suffix -> highlight group the foreground comes from
local colors = {
  Error = 'DiagnosticError',
  Warn = 'DiagnosticWarn',
  Info = 'DiagnosticInfo',
  Hint = 'DiagnosticHint',
  Added = 'GitSignsAdd',
  Changed = 'GitSignsChange',
  Removed = 'GitSignsDelete',
  Macro = 'Constant',
  CopilotOk = 'DiagnosticSignHint',
  CopilotWarn = 'Constant',
  CopilotOff = 'Comment',
  Sidekick = 'Special',
  Debug = 'Debug',
  Modified = 'MatchParen',
}

--- Define the MiszoStatusline* groups. Runs on setup and after every colorscheme change.
function M.set_highlights()
  local function hl(name, opts)
    return vim.api.nvim_get_hl(0, vim.tbl_extend('force', { name = name, link = false }, opts or {}))
  end
  local base = hl('MiniStatuslineFilename')
  for name, source in pairs(colors) do
    local fg = hl(source).fg
    vim.api.nvim_set_hl(0, 'MiszoStatusline' .. name, { fg = fg, bg = base.bg, bold = name == 'Modified' })
  end
  vim.api.nvim_set_hl(0, 'MiszoStatuslineFile', { fg = base.fg, bg = base.bg, bold = true })
  -- Branch and progress: the mode colour on surface0 (PmenuSel's background), like lualine's
  -- catppuccin theme does for its b and y sections.
  local sub_bg = hl('PmenuSel').bg
  for _, mode in ipairs({ 'Normal', 'Insert', 'Visual', 'Replace', 'Command', 'Other' }) do
    vim.api.nvim_set_hl(0, 'MiszoStatuslineSub' .. mode, { fg = hl('MiniStatuslineMode' .. mode).bg, bg = sub_bg })
  end
end

--- The branch/progress group for a mode group from MiniStatusline.section_mode().
---@param mode_hl string e.g. MiniStatuslineModeInsert
---@return string
function M.sub_hl(mode_hl)
  return (mode_hl:gsub('^MiniStatuslineMode', 'MiszoStatuslineSub'))
end

--- `text` in the MiszoStatusline<name> group, then back to `restore`. `%` in text is escaped.
---@param text string
---@param name string
---@param restore? string
---@return string
local function colored(text, name, restore)
  text = text:gsub('%%', '%%%%')
  return ('%%#MiszoStatusline%s#%s%%#%s#'):format(name, text, restore or 'MiniStatuslineFilename')
end

local group = vim.api.nvim_create_augroup('miszo/statusline', { clear = true })

-- Neovim does not redraw the statusline on a mode change, so entering Visual Line or Visual
-- Block mode kept showing NORMAL until something else redrew it (lualine did this itself).
-- Scheduled: a redraw inside ModeChanged moved the cursor one column left in Snacks picker inputs
-- (typing "test" gave "estt").
vim.api.nvim_create_autocmd('ModeChanged', {
  group = group,
  callback = vim.schedule_wrap(function()
    vim.cmd.redrawstatus()
  end),
})

vim.api.nvim_create_autocmd({ 'RecordingEnter', 'RecordingLeave' }, {
  group = group,
  -- Scheduled: during RecordingLeave reg_recording() still returns the register
  callback = vim.schedule_wrap(function()
    vim.cmd.redrawstatus()
  end),
})

---@return string
function M.macro_recording()
  local register = vim.fn.reg_recording()
  return register ~= '' and colored(('recording @%s'):format(register), 'Macro') or ''
end

--- Diagnostic counts for the current buffer, coloured by severity.
---@return string
function M.diagnostics()
  local counts = vim.diagnostic.count(0)
  local parts = {}
  for _, s in ipairs({ { 'ERROR', 'Error' }, { 'WARN', 'Warn' }, { 'INFO', 'Info' }, { 'HINT', 'Hint' } }) do
    local n = counts[vim.diagnostic.severity[s[1]]]
    if n and n > 0 then
      parts[#parts + 1] = colored(icons.diagnostics[s[2]] .. n, s[2])
    end
  end
  return table.concat(parts, ' ')
end

--- Git diff counts from gitsigns, coloured.
---@return string
function M.diff()
  local status = vim.b.gitsigns_status_dict
  if not status then
    return ''
  end
  local parts = {}
  for _, s in ipairs({
    { 'added', 'Added', 'added' },
    { 'changed', 'Changed', 'modified' },
    { 'removed', 'Removed', 'removed' },
  }) do
    local n = status[s[1]]
    if n and n > 0 then
      parts[#parts + 1] = colored(icons.git[s[3]] .. n, s[2])
    end
  end
  return table.concat(parts, ' ')
end

--- Copilot language server status, as tracked by sidekick.
---@return string
function M.copilot()
  local status = package.loaded['sidekick'] and require('sidekick.status').get()
  if not status then
    return ''
  end
  if status.kind == 'Error' or status.kind == 'Warning' then
    return colored(icons.statusline.copilot_warning, 'CopilotWarn')
  elseif status.kind == 'Inactive' then
    return colored(icons.statusline.copilot_stopped, 'CopilotOff')
  end
  return colored(icons.statusline.copilot, 'CopilotOk')
end

--- Attached sidekick CLI sessions.
---@return string
function M.sidekick()
  if not package.loaded['sidekick'] then
    return ''
  end
  local sessions = require('sidekick.status').cli()
  if #sessions == 0 then
    return ''
  end
  return colored(icons.statusline.ai_sidekick .. (#sessions > 1 and #sessions or ''), 'Sidekick')
end

--- Active debug session.
---@return string
function M.dap()
  local status = package.loaded['dap'] and require('dap').status() or ''
  return status ~= '' and colored(icons.statusline.debugger .. status, 'Debug') or ''
end

--- File path relative to the cwd (or the project root), shortened to `length` parts, with the
--- file name in bold and a modified/readonly marker. Adapted from LazyVim's lualine.pretty_path.
---@param opts? { length?: number }
---@return string
function M.pretty_path(opts)
  opts = vim.tbl_extend('force', { length = 4 }, opts or {})
  local path = vim.fn.expand('%:p') --[[@as string]]
  if path == '' then
    return ''
  end

  local cwd = Miszo.util.root.cwd()
  local project_root = Miszo.util.root.get({ normalize = true })
  if cwd ~= '' and path:find(cwd, 1, true) == 1 then
    path = path:sub(#cwd + 2)
  elseif project_root ~= '' and path:find(project_root, 1, true) == 1 then
    path = path:sub(#project_root + 2)
  end

  local sep = package.config:sub(1, 1)
  local parts = vim.split(path, '[\\/]')
  if opts.length > 0 and #parts > opts.length then
    parts = { parts[1], '…', unpack(parts, #parts - opts.length + 2, #parts) }
  end

  local name = table.remove(parts)
  local dir = #parts > 0 and (table.concat(parts, sep) .. sep):gsub('%%', '%%%%') or ''
  if vim.bo.modified then
    name = colored(name .. ' ' .. icons.file.modified:gsub('%s+$', ''), 'Modified')
  else
    name = colored(name, 'File')
  end
  local readonly = vim.bo.readonly and colored(' ' .. icons.file.readonly:gsub('%s+$', ''), 'Modified') or ''
  return dir .. name .. readonly
end

return M

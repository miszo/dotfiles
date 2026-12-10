local filetypes_excluded_from_cursorline = {
  'snacks_picker_input',
  'snacks_picker_results',
  'snacks_dashboard',
}

local filetypes_to_close_with_q = {
  'PlenaryTestPopup',
  'codecompanion',
  'checkhealth',
  'dbout',
  'git',
  'gitsigns-blame',
  'grug-far',
  'help',
  'lspinfo',
  'neotest-output',
  'neotest-output-panel',
  'neotest-summary',
  'notify',
  'nvim-pack',
  'qf',
  'startuptime',
  'tsplayground',
  'snacks_dashboard',
}

-- Panel windows that :only (<C-w>o) and :fclose leave open ('winpinned').
local filetypes_to_pin = {
  'dap-repl',
  'dapui_breakpoints',
  'dapui_console',
  'dapui_scopes',
  'dapui_stacks',
  'dapui_watches',
  'neotest-summary',
  'sidekick_terminal',
}

local filetypes_to_skip_line_numbering = {
  'mason',
  'snacks_picker_input',
  'snacks_picker_results',
}

local filetypes_excluded_from_line_numbering = vim.list_extend({}, filetypes_to_close_with_q)
vim.list_extend(filetypes_excluded_from_line_numbering, filetypes_to_skip_line_numbering)

local filetypes_to_skip_smartcolumn = {
  'markdown',
  'mdx',
}

local filetypes_excluded_from_smartcolumn = vim.list_extend({}, filetypes_excluded_from_line_numbering)
vim.list_extend(filetypes_excluded_from_smartcolumn, filetypes_to_skip_smartcolumn)

local buftypes_excluded_from_line_numbering = {
  'nofile',
  'terminal',
}

local M = {
  filetypes = {
    to_close_with_q = filetypes_to_close_with_q,
    to_pin = filetypes_to_pin,
    excluded_from_cursorline = filetypes_excluded_from_cursorline,
    excluded_from_line_numbering = filetypes_excluded_from_line_numbering,
    excluded_from_smartcolumn = filetypes_excluded_from_smartcolumn,
  },
  buftypes = {
    excluded_from_line_numbering = buftypes_excluded_from_line_numbering,
  },
}

return M

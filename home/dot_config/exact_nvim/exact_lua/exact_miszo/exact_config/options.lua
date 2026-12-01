-- Built-in runtime plugins that are not used.
for _, plugin in ipairs({
  'netrw',
  'netrwPlugin',
  'netrwSettings',
  'netrwFileHandlers',
  'gzip',
  'zip',
  'zipPlugin',
  'tar',
  'tarPlugin',
  'getscript',
  'getscriptPlugin',
  'vimball',
  'vimballPlugin',
  '2html_plugin',
  'logipat',
  'rrhelper',
  'spellfile_plugin',
  'matchit',
}) do
  vim.g['loaded_' .. plugin] = 1
end

-- Floating cmdline and messages (experimental ui2).
-- ui2 looks up the trigger before the kind, so 'typed_cmd' decides where replies to typed commands
-- go, and the kind targets apply to every other message. Do not add a '' key: it would match the
-- empty trigger of every non-typed message and override all kind targets.
-- Kinds that are not listed fall back to 'cmd'. 'pager' takes focus, so it is reserved for output
-- that needs scrolling or copying.
vim.o.cmdheight = 0
if vim.fn.has('nvim-0.13') == 1 then
  -- 0.13 moves the cmdline height, the message timeout and the pager key to 'messagesopt', and
  -- raises an error on the old ui2 config keys. Completion messages arrive as 'progress'.
  vim.opt.messagesopt:append({ 'maxheight:50', 'timeout:5000', 'pager:<CR>' })
  require('vim._core.ui2').enable({
    enable = true,
    msg = {
      targets = {
        -- Errors and long output: scrollable pager.
        emsg = 'pager',
        echoerr = 'pager',
        lua_error = 'pager',
        rpc_error = 'pager',
        shell_cmd = 'pager',
        shell_err = 'pager',
        shell_out = 'pager',
        list_cmd = 'pager',
        verbose = 'pager',
        -- Trigger: replies to typed commands stay in the cmdline. Long output is collapsed there,
        -- and <CR> opens it in the pager.
        typed_cmd = 'cmd',
        -- Short status replies: cmdline.
        search_cmd = 'cmd',
        search_count = 'cmd',
        wildlist = 'cmd',
        confirm = 'cmd',
        empty = 'cmd',
        -- Status messages: ephemeral message window.
        echo = 'msg',
        echomsg = 'msg',
        lua_print = 'msg',
        bufwrite = 'msg',
        undo = 'msg',
        quickfix = 'msg',
        wmsg = 'msg',
        shell_ret = 'msg',
        progress = 'msg',
      },
      dialog = { height = 0.5 },
      msg = { height = 0.3 },
      pager = { height = 0.5 },
    },
  })
else
  require('vim._core.ui2').enable({
    enable = true,
    msg = {
      targets = {
        -- Errors and long output: scrollable pager.
        emsg = 'pager',
        echoerr = 'pager',
        lua_error = 'pager',
        rpc_error = 'pager',
        shell_cmd = 'pager',
        shell_err = 'pager',
        shell_out = 'pager',
        list_cmd = 'pager',
        verbose = 'pager',
        -- Trigger: replies to typed commands stay in the cmdline. Long output is collapsed there,
        -- and <CR> opens it in the pager.
        typed_cmd = 'cmd',
        -- Short status replies: cmdline.
        search_cmd = 'cmd',
        search_count = 'cmd',
        completion = 'cmd',
        wildlist = 'cmd',
        confirm = 'cmd',
        empty = 'cmd',
        -- Status messages: ephemeral message window.
        echo = 'msg',
        echomsg = 'msg',
        lua_print = 'msg',
        bufwrite = 'msg',
        undo = 'msg',
        quickfix = 'msg',
        wmsg = 'msg',
        shell_ret = 'msg',
        progress = 'msg',
      },
      cmd = { height = 0.5 },
      dialog = { height = 0.5 },
      msg = { height = 0.3, timeout = 5000 },
      pager = { height = 0.5 },
    },
  })
end

vim.opt.listchars = {
  space = '·',
  -- eol = '↲',
  nbsp = '␣',
  trail = '·',
  precedes = '←',
  extends = '→',
  tab = '¬ ',
  conceal = '※',
}

vim.opt.fillchars = {
  foldopen = '',
  foldclose = '',
  fold = ' ',
  foldsep = ' ',
  diff = '╱',
  eob = ' ',
}

vim.spell = true
vim.g.mapleader = ' '
vim.g.maplocalleader = '\\'

vim.scriptencoding = 'utf-8'
vim.o.encoding = 'utf-8'
vim.o.fileencoding = 'utf-8'

vim.o.signcolumn = 'yes'
vim.o.number = true
vim.o.relativenumber = true

-- only set clipboard if not in ssh, to make sure the OSC 52
-- integration works automatically. Requires Neovim >= 0.10.0
vim.o.clipboard = vim.env.SSH_TTY and '' or 'unnamedplus' -- Sync with system clipboard

vim.o.autowrite = true
vim.o.completeopt = 'menu,menuone,noselect'
vim.o.conceallevel = 2 -- Hide text in markdown, etc.
vim.o.confirm = true -- Confirm before overwriting files
vim.o.cursorline = true -- Highlight the current line
vim.o.expandtab = true -- Use spaces instead of tabs

vim.o.smoothscroll = true
vim.o.foldlevel = 99 -- Open all folds by default
vim.o.foldtext = ''

vim.o.grepformat = '%f:%l:%c:%m' -- Format for grep results
vim.o.grepprg = 'rg --vimgrep'

vim.o.ignorecase = true -- Ignore case in search patterns
vim.o.smartcase = true -- Override ignorecase if search pattern contains uppercase letters

vim.o.inccommand = 'nosplit' -- Show live command preview
vim.o.jumpoptions = 'view' -- Jump to previous location in jump list
vim.o.laststatus = 3 -- Global status line
vim.o.linebreak = true -- Break long lines at word boundaries
vim.o.list = true -- Show whitespace characters
vim.o.mouse = 'a' -- Enable mouse support in all modes
vim.o.pumblend = 10 -- Make popup menu slightly transparent
vim.o.pumheight = 10 -- Limit popup menu height
vim.o.scrolloff = 20 -- Keep 20 lines visible above/below cursor-
vim.opt.sessionoptions = { 'buffers', 'curdir', 'tabpages', 'winsize', 'help', 'globals', 'skiprtp', 'folds' } -- Options to save in session files
vim.o.shiftround = true -- Round indent to multiple of 'shiftwidth'
vim.o.shiftwidth = 2 -- Number of spaces for each indentation level
vim.o.showmode = false -- Don't show mode in command line
vim.o.showcmdloc = 'statusline'
vim.o.smartindent = true -- Smart indentation
vim.o.splitbelow = true -- New horizontal splits appear below the current window
vim.o.splitkeep = 'cursor' -- Keep the same cursor position when splitting windows
vim.o.splitright = true -- New vertical splits appear to the right of the current window
vim.o.statuscolumn = [[%!v:lua.require'snacks.statuscolumn'.get()]]
vim.o.tabstop = 2 -- Number of spaces for a tab character
vim.o.termguicolors = true -- Enable true color support
vim.o.timeoutlen = 300 -- Time to wait for a mapped sequence to complete
vim.o.undofile = true -- Enable persistent undo
vim.o.undolevels = 10000 -- Number of undo levels to keep
vim.o.updatetime = 200 -- Time in milliseconds to wait before triggering CursorHold
vim.o.virtualedit = 'block' -- Allow cursor to move in block mode
vim.o.wildmode = 'longest:full,full' -- Use longest common prefix for command completion
vim.o.wildignore = '*/node_modules/*'
vim.o.winborder = 'rounded'
vim.o.winminwidth = 5 -- Minimum width of a window
vim.o.wrap = false -- Disable line wrapping

vim.o.formatexpr = 'v:lua.Miszo.util.formatting.formatexpr()'

-- Undercurl
vim.cmd([[let &t_Cs = "\e[4:3m"]])
vim.cmd([[let &t_Ce = "\e[4:0m"]])

-- Add asterisks in block comments
vim.opt.formatoptions:append({ 'r' })

vim.filetype.add({ filename = { Podfile = 'ruby' } })

vim.lsp.log.set_level(vim.lsp.log.levels.OFF)

---@diagnostic disable: missing-fields

-- catppuccin
---@type CatppuccinOptions
require('catppuccin').setup({
  flavour = 'mocha',
  transparent_background = false,
  term_colors = true,
  styles = {
    comments = { 'italic' },
    conditionals = {},
    functions = { 'italic' },
    keywords = {},
    strings = {},
    variables = {},
    numbers = {},
    operators = {},
    types = {},
  },
  lsp_styles = {
    virtual_text = {
      errors = { 'italic' },
      hints = { 'italic' },
      warnings = { 'italic' },
      information = { 'italic' },
      ok = { 'italic' },
    },
    underlines = {
      errors = { 'undercurl' },
      hints = { 'undercurl' },
      warnings = { 'undercurl' },
      information = { 'undercurl' },
      ok = { 'undercurl' },
    },
    inlay_hints = {
      background = true,
    },
  },
  integrations = {
    blink_cmp = true,
    dadbod_ui = true,
    flash = true,
    grug_far = true,
    gitsigns = true,
    indent_blankline = { enabled = true },
    lsp_trouble = true,
    mason = true,
    markdown = true,
    mini = true,
    native_lsp = {
      enabled = true,
      underlines = {
        errors = { 'undercurl' },
        hints = { 'undercurl' },
        warnings = { 'undercurl' },
        information = { 'undercurl' },
      },
      inlay_hints = { background = true },
    },
    neotest = true,
    notify = true,
    render_markdown = true,
    semantic_tokens = true,
    snacks = true,
    treesitter = true,
    treesitter_context = true,
    which_key = true,
  },
  highlight_overrides = {
    all = function(c)
      return {
        SnacksIndent = { link = 'Whitespace' },
        SnacksIndentScope = { fg = c.text },
        SnacksPickerGitStatusIgnored = { link = 'NonText' },
        NormalFloat = { bg = c.base },
        FloatBorder = { bg = c.base },
        FloatTitle = { bg = c.base },
        SidekickDiffAdd = { link = 'DiffAdd' },
        SidekickDiffDelete = { link = 'DiffDelete' },
      }
    end,
  },
})
vim.cmd.colorscheme('catppuccin-mocha')

-- mini.icons
local mini_icons = require('mini.icons')
mini_icons.setup(Miszo.util.icons.get_icons())
mini_icons.mock_nvim_web_devicons()

-- snacks.nvim
---@class snacks.bigfile.Config
local bigfile = { enabled = true }

local dashboard_icons = Miszo.config.icons.ui.dashboard

---@class snacks.dashboard.Config
local dashboard = {
  width = 80,
  preset = {
    header = [[
       ████ ██████           █████      ██                     
      ███████████             █████                             
      █████████ ███████████████████ ███   ███████████   
     █████████  ███    █████████████ █████ ██████████████   
    █████████ ██████████ █████████ █████ █████ ████ █████   
  ███████████ ███    ███ █████████ █████ █████ ████ █████  
 ██████  █████████████████████ ████ █████ █████ ████ ██████ 
     ]],
    ---@type snacks.dashboard.Item[]
    keys = {
      {
        icon = dashboard_icons.find,
        key = 'f',
        desc = 'Find File',
        action = ":lua Snacks.dashboard.pick('files')",
      },
      { icon = dashboard_icons.new, key = 'n', desc = 'New File', action = ':ene | startinsert' },
      {
        icon = dashboard_icons.search,
        key = 't',
        desc = 'Find Text',
        action = ":lua Snacks.dashboard.pick('live_grep')",
      },
      {
        icon = dashboard_icons.recent,
        key = 'r',
        desc = 'Recent Files',
        action = ":lua Snacks.dashboard.pick('oldfiles')",
      },
      { icon = dashboard_icons.session, key = 's', desc = 'Restore Session', section = 'session' },
      {
        icon = dashboard_icons.config,
        key = 'c',
        desc = 'Config',
        action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
      },
      {
        icon = dashboard_icons.git,
        key = 'g',
        desc = 'Lazygit',
        action = ':lua Snacks.lazygit()',
        enabled = function()
          local has_lazygit = vim.fn.executable('lazygit') == 1
          if not has_lazygit or vim.fn.executable('git') ~= 1 then
            return false
          end
          local output = vim.fn.system({ 'git', 'rev-parse', '--is-inside-work-tree' })
          return vim.v.shell_error == 0 and vim.trim(output) == 'true'
        end,
      },
      { icon = dashboard_icons.lazy, key = 'l', desc = 'Update Plugins', action = ':lua vim.pack.update()' },
      { icon = dashboard_icons.mason, key = 'm', desc = 'Mason', action = ":lua require('mason.ui').open()" },
      {
        icon = dashboard_icons.treesitter,
        key = 'T',
        desc = 'Treesitter',
        action = ':checkhealth nvim-treesitter',
      },
      { icon = dashboard_icons.quit, key = 'q', desc = 'Quit', action = ':qa' },
    },
  },
  sections = {
    { section = 'header' },
    { icon = dashboard_icons.keys, title = 'Keymaps', section = 'keys', indent = 2, padding = 1 },
    { icon = dashboard_icons.files, title = 'Recent Files', section = 'recent_files', indent = 2, padding = 1 },
    { icon = dashboard_icons.projects, title = 'Projects', section = 'projects', indent = 2, padding = 1 },
  },
}

---@class snacks.image.Config
local image = {
  enabled = true,
}

---@class snacks.indent.Config
local indent = {
  enabled = true,
  blank = nil,
  only_scope = true,
  only_current = true,
  chunk = {
    enabled = true,
  },
}

---@class snacks.input.Config
local input = {
  enabled = true,
}

---@class snacks.lazygit.Config
local lazygit = {
  enabled = true,
  win = {
    border = vim.o.winborder,
  },
}

---@class snacks.gitbrowse.Config
local gitbrowse = {}
local gitlab_host = vim.env.GITLINKER_GITLAB_HOST ---@type string|nil
if gitlab_host and gitlab_host ~= '' then
  gitbrowse.url_patterns = {
    [vim.pesc(gitlab_host)] = {
      branch = '/-/tree/{branch}',
      file = '/-/blob/{branch}/{file}#L{line_start}-{line_end}',
      permalink = '/-/blob/{commit}/{file}#L{line_start}-{line_end}',
      commit = '/-/commit/{commit}',
    },
  }
end

---@class snacks.notifier.Config
local notifier = {
  enabled = true,
  style = 'fancy',
}

---@class snacks.explorer.Config
local explorer = {
  replace_netrw = true,
  trash = true,
}

---@class snacks.picker.Config
local picker = {
  enabled = true,
  -- trouble_open (send picker results to Trouble) comes from trouble.nvim
  actions = vim.tbl_extend('force', require('trouble.sources.snacks').actions, {
    sidekick_send = function(...)
      return require('sidekick.cli.picker.snacks').send(...)
    end,
  }),
  sources = {
    explorer = {
      hidden = true,
      layout = {
        preset = 'sidebar',
        layout = {
          position = 'right',
          min_width = 60,
          width = 60,
        },
      },
    },
    files = {
      hidden = true,
    },
    files_with_symbols = {
      multi = { 'files', 'symbols' },
      filter = {
        ---@param p snacks.Picker
        ---@param filter snacks.picker.Filter
        transform = function(p, filter)
          local symbol_pattern = filter.pattern:match('^.-@(.*)$')
          -- store the current file buffer
          if filter.source_id ~= 2 then
            local item = p:current()
            if item and item.file then
              filter.meta.buf = vim.fn.bufadd(item.file)
            end
          end

          if symbol_pattern and filter.meta.buf then
            filter.pattern = symbol_pattern
            filter.current_buf = filter.meta.buf
            filter.source_id = 2
          else
            filter.source_id = 1
          end
        end,
      },
    },
    git_files = {
      hidden = true,
    },
    grep = {
      hidden = true,
    },
    recent = {
      hidden = true,
    },
  },
  win = {
    input = {
      keys = {
        ['<M-a>'] = {
          'sidekick_send',
          mode = { 'n', 'i' },
        },
        ['<c-t>'] = {
          'trouble_open',
          mode = { 'n', 'i' },
        },
      },
    },
  },
}

---@class snacks.quickfile.Config
local quickfile = {
  enabled = true,
}

local scratch_delete_all = function()
  local items = Snacks.scratch.list()
  local count = #items

  if count == 0 then
    vim.notify('No scratch buffers to delete', 'info')
    return
  end

  for _, item in ipairs(items) do
    os.remove(item.file)
  end

  vim.notify('Deleted ' .. count .. ' scratch buffer(s)', 'info')
end

---@type snacks.win.Keys
local scratch_delete_buffer = {
  '<C-d>',
  function(self)
    local buf_name = vim.api.nvim_buf_get_name(self.buf)
    os.remove(buf_name)
    vim.api.nvim_buf_delete(self.buf, { force = true })
    vim.notify('Deleted scratch buffer' .. buf_name, 'info')
  end,
  desc = 'Delete buffer',
  mode = { 'n', 'x' },
}

---@type snacks.win.Config
local ts_win = {
  keys = {
    ['source'] = {
      '<C-s>',
      '<cmd>Tsw rt=bun show_variables=true show_order=true<cr>',
      desc = 'Execute buffer',
      mode = { 'n', 'x' },
    },
    ['delete'] = scratch_delete_buffer,
  },
}

---@type snacks.win.Config
local lua_win = {
  keys = {
    ['source'] = {
      '<C-s>',
      function(self)
        local name = 'scratch.' .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(self.buf), ':e')
        Snacks.debug.run({ buf = self.buf, name = name })
      end,
      desc = 'Source buffer',
      mode = { 'n', 'x' },
    },
    ['delete'] = scratch_delete_buffer,
  },
}

---@class snacks.scratch.Config
local scratch = {
  enabled = true,
  root = vim.fn.stdpath('data') .. '/scratch',
  name = 'Scratch',
  actions = {},
  win = {
    width = 0.5,
    height = 0.9,
    style = 'scratch',
  },
  ft = function()
    if vim.bo.buftype == '' and vim.bo.filetype ~= '' then
      return vim.bo.filetype
    end
    return 'typescript'
  end,
  ---@type table<string, snacks.win.Config>
  win_by_ft = {
    lua = lua_win,
    typescript = ts_win,
    javascript = ts_win,
  },
}

---@class snacks.statuscolumn.Config
local statuscolumn = {
  enabled = true,
  folds = {
    open = true,
  },
}

---@class snacks.terminal.Config
local terminal = {
  win = {
    style = 'terminal',
  },
}

---@class snacks.words.Config
local words = {
  enabled = true,
}

---@class snacks.zen.Config
local zen = {
  enabled = true,
  toggles = {
    dim = true,
    git_signs = true,
    mini_diff_signs = true,
    diagnostics = true,
    inlay_hints = false,
  },
  on_open = Miszo.util.zen.on_zen_open,
  on_close = Miszo.util.zen.on_zen_close,
  show = {
    statusline = false,
    tabline = false,
  },
  ---@class snacks.win.Config
  win = {
    style = 'zen',
    backdrop = {
      bg = require('snacks.util').color('Normal', 'bg'),
      trasparent = false,
      blend = 0,
    },
  },
}

require('snacks').setup({
  bigfile = bigfile,
  dashboard = dashboard,
  explorer = explorer,
  gitbrowse = gitbrowse,
  image = image,
  indent = indent,
  input = input,
  lazygit = lazygit,
  picker = picker,
  quickfile = quickfile,
  scratch = scratch,
  statuscolumn = statuscolumn,
  words = words,
  notifier = notifier,
  zen = zen,
})

-- Globals for debugging
_G.dd = function(...)
  Snacks.debug.inspect(...)
end
_G.bt = function()
  Snacks.debug.backtrace()
end
vim.print = _G.dd -- Override print to use snacks for `:=` command

-- Create some toggle mappings
Snacks.toggle.option('spell', { name = 'Spelling' }):map('<leader>us')
Snacks.toggle.option('wrap', { name = 'Wrap' }):map('<leader>uw')
Snacks.toggle.option('relativenumber', { name = 'Relative Number' }):map('<leader>uL')
Snacks.toggle.diagnostics():map('<leader>ud')
Snacks.toggle.line_number():map('<leader>ul')
Snacks.toggle
  .option('conceallevel', { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 })
  :map('<leader>uc')
Snacks.toggle.treesitter():map('<leader>uT')
Snacks.toggle.option('background', { off = 'light', on = 'dark', name = 'Dark Background' }):map('<leader>ub')
Snacks.toggle.inlay_hints():map('<leader>uh')
Snacks.toggle.indent():map('<leader>ug')
Snacks.toggle.dim():map('<leader>uD')
Snacks.toggle.zoom():map('<leader>wm'):map('<leader>uZ')
Snacks.toggle.zen():map('<leader>uz')

--stylua: ignore start
local snacks_keys = {
  -- Top Pickers & Explorer
  {'<leader><space>', function() Snacks.picker.smart() end, desc = 'Smart Find Files'},
  {'<leader>,', function() Snacks.picker.buffers() end, desc = 'Buffers'},
  {'<leader>/', function() Snacks.picker.grep() end, desc = 'Grep'},
  {'<leader>:', function() Snacks.picker.command_history() end, desc = 'Command History'},
  {'<leader>e', function() Snacks.explorer() end, desc = 'File Explorer'},
  -- find
  {'<leader>fb', function() Snacks.picker.buffers() end, desc = 'Buffers'},
  {'<leader>fc', function() Snacks.picker.files({cwd = vim.fn.stdpath('config')}) end, desc = 'Find Config File'},
  {'<leader>ff', function() Snacks.picker.files() end, desc = 'Find Files'},
  {'<leader>fg', function() Snacks.picker.git_files() end, desc = 'Find Git Files'},
  {'<leader>fp', function() Snacks.picker.projects() end, desc = 'Projects'},
  {'<leader>fr', function() Snacks.picker.recent() end, desc = 'Recent'},
  {'<leader>fR', function() Snacks.picker.resume() end, desc = 'Resume'},
  {'<leader>fN', function() Snacks.notifier.show_history() end, desc = 'Notification History'},
  {'<leader>fP', function() Snacks.picker.notifications() end, desc = 'Notifications'},
  -- git
  {'<leader>gl', function() Snacks.picker.git_log() end, desc = 'Git Log'},
  {'<leader>gL', function() Snacks.picker.git_log_line() end, desc = 'Git Log Line'},
  {'<leader>gs', function() Snacks.picker.git_status() end, desc = 'Git Status'},
  {'<leader>gS', function() Snacks.picker.git_stash() end, desc = 'Git Stash'},
  {'<leader>gd', function() Snacks.picker.git_diff() end, desc = 'Git Diff (Hunks)'},
  {'<leader>gf', function() Snacks.picker.git_log_file() end, desc = 'Git Log File'},
  -- Grep
  {'<leader>sb', function() Snacks.picker.lines() end, desc = 'Buffer Lines'},
  {'<leader>sB', function() Snacks.picker.grep_buffers() end, desc = 'Grep Open Buffers'},
  {'<leader>sg', function() Snacks.picker.grep() end, desc = 'Grep'},
  {'<leader>sw', function() Snacks.picker.grep_word() end, desc = 'Visual selection or word', mode = {'n', 'x'}},
  -- search
  {'<leader>s"', function() Snacks.picker.registers() end, desc = 'Registers'},
  {'<leader>s/', function() Snacks.picker.search_history() end, desc = 'Search History'},
  {'<leader>sa', function() Snacks.picker.autocmds() end, desc = 'Autocmds'},
  {'<leader>sb', function() Snacks.picker.lines() end, desc = 'Buffer Lines'},
  {'<leader>sc', function() Snacks.picker.command_history() end, desc = 'Command History'},
  {'<leader>sC', function() Snacks.picker.commands() end, desc = 'Commands'},
  {'<leader>sd', function() Snacks.picker.diagnostics() end, desc = 'Diagnostics'},
  {'<leader>sD', function() Snacks.picker.diagnostics_buffer() end, desc = 'Buffer Diagnostics'},
  {'<leader>sh', function() Snacks.picker.help() end, desc = 'Help Pages'},
  {'<leader>sH', function() Snacks.picker.highlights() end, desc = 'Highlights'},
  {'<leader>in', function() Snacks.picker.icons() end, desc = 'Browse Nerd Icons'},
  {'<leader>si', function() Snacks.picker.icons() end, desc = 'Icons'},
  {'<leader>sj', function() Snacks.picker.jumps() end, desc = 'Jumps'},
  {'<leader>sk', function() Snacks.picker.keymaps() end, desc = 'Keymaps'},
  {'<leader>sl', function() Snacks.picker.loclist() end, desc = 'Location List'},
  {'<leader>sm', function() Snacks.picker.marks() end, desc = 'Marks'},
  {'<leader>sM', function() Snacks.picker.man() end, desc = 'Man Pages'},
  {'<leader>sp', function() Snacks.picker.files({ cwd = vim.fn.stdpath('data') .. '/site/pack/core/opt' }) end, desc = 'Find Plugin File'},
  {'<leader>sq', function() Snacks.picker.qflist() end, desc = 'Quickfix List'},
  {'<leader>su', function() Snacks.picker.undo() end, desc = 'Undo History'},
  {'<leader>uC', function() Snacks.picker.colorschemes() end, desc = 'Colorschemes'},
  -- Other
  {'<leader>z', function() Snacks.zen() end, desc = 'Toggle Zen Mode'},
  {'<leader>Z', function() Snacks.zen.zoom() end, desc = 'Toggle Zoom'},
  {'<leader>.', function() Snacks.scratch() end, desc = 'Toggle Scratch Buffer'},
  {'<leader>S', function() Snacks.scratch.select() end, desc = 'Select Scratch Buffer'},
  {'<leader>bs', scratch_delete_all, desc = 'Delete all scratch buffers'},
  {'<leader>cR', function() Snacks.rename.rename_file() end, desc = 'Rename File'},
  {'<leader>gB', function() Snacks.gitbrowse() end, desc = 'Git Browse', mode = {'n', 'v'}},
  {
    '<leader>gy',
    function()
      Snacks.gitbrowse({
        notify = false,
        what = 'permalink',
        open = function(url)
          vim.fn.setreg('+', url)
          vim.notify(url, vim.log.levels.INFO, { title = 'Git URL copied' })
        end,
      })
    end,
    desc = 'Copy Git File Permalink',
    mode = {'n', 'v'},
  },
  {'<leader>gg', function() Snacks.lazygit() end, desc = 'Lazygit'},
  {'<leader>un', function() Snacks.notifier.hide() end, desc = 'Dismiss All Notifications'},
  {'<c-/>', function() Snacks.terminal(nil, terminal) end, desc = 'Toggle Terminal'},
  {'<c-_>', function() Snacks.terminal(nil, terminal) end, desc = 'which_key_ignore'},
  {']]', function() Snacks.words.jump(vim.v.count1) end, desc = 'Next Reference', mode = {'n', 't'}},
  {'[[', function() Snacks.words.jump(-vim.v.count1) end, desc = 'Prev Reference', mode = {'n', 't'}},
  {
    '<leader>N',
    desc = 'Neovim News',
    function()
      Snacks.win({
        file = vim.api.nvim_get_runtime_file('doc/news.txt', false)[1],
        width = 0.6,
        height = 0.6,
        wo = {
          spell = false,
          wrap = false,
          signcolumn = 'yes',
          statuscolumn = ' ',
          conceallevel = 3,
        },
      })
    end,
  },
}
--stylua: ignore end
for _, key in ipairs(snacks_keys) do
  vim.keymap.set(key.mode or 'n', key[1], key[2], { desc = key.desc })
end

-- which-key
local which_key_icons = Miszo.config.icons.ui.which_key
---@type wk.Config
require('which-key').setup({
  preset = 'helix',
  spec = {
    {
      mode = { 'n', 'v' },
      { '<leader><tab>', group = 'tabs' },
      { '<leader>a', group = 'ai sidekick' },
      { '<leader>c', group = 'code' },
      { '<leader>d', group = 'debug' },
      { '<leader>dp', group = 'profiler' },
      { '<leader>f', group = 'file/find' },
      { '<leader>g', group = 'git' },
      { '<leader>gh', group = 'hunks' },
      { '<leader>m', group = 'markdown' },
      { '<leader>mp', group = 'markdown preview' },
      { '<leader>q', group = 'quit/session' },
      { '<leader>s', group = 'search' },
      { '<leader>u', group = 'ui', icon = { icon = which_key_icons.ui, color = 'cyan' } },
      {
        '<leader>x',
        group = 'diagnostics/quickfix',
        icon = { icon = which_key_icons.diagnostics, color = 'green' },
      },
      { '[', group = 'prev' },
      { ']', group = 'next' },
      { 'g', group = 'goto' },
      { 'gs', group = 'surround' },
      { 'z', group = 'fold' },
      {
        '<leader>b',
        group = 'buffer',
        expand = function()
          return require('which-key.extras').expand.buf()
        end,
      },
      {
        '<leader>w',
        group = 'windows',
        proxy = '<c-w>',
        expand = function()
          return require('which-key.extras').expand.win()
        end,
      },
      -- better descriptions
      { 'gx', desc = 'Open with system app' },
      { '<leader>W', group = 'TSWorksheet', icon = which_key_icons.worksheet },
    },
  },
})
vim.keymap.set('n', '<leader>?', function()
  require('which-key').show({ global = false })
end, { desc = 'Buffer Keymaps (which-key)' })
vim.keymap.set('n', '<c-w><space>', function()
  require('which-key').show({ keys = '<c-w>', loop = true })
end, { desc = 'Window Hydra Mode (which-key)' })

-- tiny-cmdline: centred floating cmdline on top of ui2
require('tiny-cmdline').setup({
  position = {
    y = '20%',
  },
  -- Keep blink.cmp's cmdline menu attached to the floating cmdline
  on_reposition = require('tiny-cmdline').adapters.blink,
})

-- lualine
local icons = Miszo.config.icons

-- Copilot status for the current buffer from sidekick (it handles the server's didChangeStatus).
-- nil when no Copilot client is attached.
---@return { icon: string, hl: string }?
local function copilot_status()
  local status = package.loaded['sidekick'] and require('sidekick.status').get()
  if not status then
    return nil
  end
  if status.kind == 'Error' or status.kind == 'Warning' then
    return { icon = icons.statusline.copilot_warning, hl = 'Constant' }
  elseif status.kind == 'Inactive' then
    return { icon = icons.statusline.copilot_stopped, hl = 'Comment' }
  end
  return { icon = icons.statusline.copilot, hl = 'DiagnosticSignHint' }
end
require('lualine').setup({
  options = {
    globalstatus = true,
    theme = 'catppuccin-mocha',
    icons_enabled = true,
    component_separators = { left = '', right = '' },
    section_separators = { left = '', right = '' },
    disabled_filetypes = { 'snacks_dashboard' },
  },
  sections = {
    lualine_a = { 'mode' },
    lualine_b = { 'branch' },
    lualine_c = {
      {
        'diagnostics',
        symbols = {
          error = icons.diagnostics.Error,
          warn = icons.diagnostics.Warn,
          info = icons.diagnostics.Info,
          hint = icons.diagnostics.Hint,
        },
      },
      { Miszo.util.statusline.pretty_path() },
    },
    lualine_x = {
      {
        Miszo.util.statusline.macro_recording,
        cond = Miszo.util.statusline.is_recording_macro,
        color = function()
          return { fg = Snacks.util.color('Constant') }
        end,
      },
      -- Copilot language server status, as tracked by sidekick
      {
        function()
          return copilot_status().icon
        end,
        cond = function()
          return copilot_status() ~= nil
        end,
        color = function()
          -- lualine also calls this once during setup, before sidekick is loaded
          local status = copilot_status()
          return { fg = Snacks.util.color(status and status.hl or 'Comment') }
        end,
      },
      -- Sidekick CLI sessions
      {
        function()
          local status = require('sidekick.status').cli()
          return icons.statusline.ai_sidekick .. (#status > 1 and #status or '')
        end,
        cond = function()
          return #require('sidekick.status').cli() > 0
        end,
        color = function()
          return { fg = Snacks.util.color('Special') }
        end,
      },
      -- Debug session
      {
        function()
          return icons.statusline.debugger .. require('dap').status()
        end,
        cond = function()
          return package.loaded['dap'] and require('dap').status() ~= ''
        end,
        color = function()
          return { fg = Snacks.util.color('Debug') }
        end,
      },
      {
        'diff',
        symbols = {
          added = icons.git.added,
          modified = icons.git.modified,
          removed = icons.git.removed,
        },
        source = function()
          local gitsigns = vim.b.gitsigns_status_dict
          if gitsigns then
            return {
              added = gitsigns.added,
              modified = gitsigns.changed,
              removed = gitsigns.removed,
            }
          end
        end,
      },
    },
    lualine_y = { 'progress' },
    lualine_z = { 'location' },
  },
})

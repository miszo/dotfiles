---@diagnostic disable: missing-fields
-- Navigation, search, lists, files, sessions

---@param keys table[] lazy-style key specs: { lhs, rhs, desc = ..., mode = ..., expr = ... }
local function set_keys(keys)
  for _, key in ipairs(keys) do
    vim.keymap.set(key.mode or 'n', key[1], key[2], { desc = key.desc, expr = key.expr, silent = key.silent })
  end
end

-- grug-far: search and replace across files
require('grug-far').setup({ headerMaxWidth = 80 })
-- grug-far adds its <localleader> mappings after its buffer is entered, so which-key's cached
-- trigger list for that buffer misses them and `\` falls back to 'timeoutlen'. Registering a
-- buffer-local group once setup has finished (FileType fires before the mappings exist) makes
-- which-key rebuild the buffer's triggers.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('miszo.grug_far_which_key', { clear = true }),
  pattern = 'grug-far',
  callback = function(ev)
    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(ev.buf) then
        require('which-key').add({ { '<localleader>', group = 'grug-far', buffer = ev.buf } })
      end
    end)
  end,
})
set_keys({
  {
    '<leader>sr',
    function()
      local grug = require('grug-far')
      local ext = vim.bo.buftype == '' and vim.fn.expand('%:e')
      local files_filter = ext and ext ~= '' and '*.' .. ext or nil
      local frontend_exts = { 'js', 'jsx', 'ts', 'tsx', 'mjs', 'cjs', 'mts', 'cts', 'astro', 'svelte', 'vue' }
      if vim.tbl_contains(frontend_exts, ext) then
        files_filter = '*.{' .. table.concat(frontend_exts, ',') .. '}'
      end

      grug.open({
        transient = true,
        prefills = {
          filesFilter = files_filter,
        },
      })
    end,
    mode = { 'n', 'v' },
    desc = 'Search and Replace',
  },
  {
    '<leader>sR',
    ':GrugFarWithin<cr>',
    mode = { 'v', 'x' },
    desc = 'Search and Replace whithin selection',
  },
})

-- flash: labelled jumps and treesitter selection
require('flash').setup({})
set_keys({
  {
    's',
    mode = { 'n', 'x', 'o' },
    function()
      require('flash').jump()
    end,
    desc = 'Flash',
  },
  {
    'S',
    mode = { 'n', 'o', 'x' },
    function()
      require('flash').treesitter()
    end,
    desc = 'Flash Treesitter',
  },
  {
    'r',
    mode = 'o',
    function()
      require('flash').remote()
    end,
    desc = 'Remote Flash',
  },
  {
    'R',
    mode = { 'o', 'x' },
    function()
      require('flash').treesitter_search()
    end,
    desc = 'Treesitter Search',
  },
  {
    '<c-s>',
    mode = { 'c' },
    function()
      require('flash').toggle()
    end,
    desc = 'Toggle Flash Search',
  },
  {
    '<c-space>',
    mode = { 'n', 'o', 'x' },
    function()
      require('flash').treesitter({
        actions = {
          ['<c-space>'] = 'next',
          ['<BS>'] = 'prev',
        },
      })
    end,
    desc = 'Treesitter Incremental Selection',
  },
})

-- trouble: diagnostics, quickfix and symbol lists (snacks picker integration lives in ui.lua)
require('trouble').setup({
  modes = {
    lsp = {
      win = { position = 'right' },
    },
  },
})
set_keys({
  { '<leader>xx', '<cmd>Trouble diagnostics toggle<cr>', desc = 'Diagnostics (Trouble)' },
  { '<leader>xX', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>', desc = 'Buffer Diagnostics (Trouble)' },
  { '<leader>xL', '<cmd>Trouble loclist toggle<cr>', desc = 'Location List (Trouble)' },
  { '<leader>xQ', '<cmd>Trouble qflist toggle<cr>', desc = 'Quickfix List (Trouble)' },
  {
    '[q',
    function()
      if require('trouble').is_open() then
        require('trouble').prev({ skip_groups = true, jump = true })
      else
        local ok, err = pcall(vim.cmd.cprev)
        if not ok then
          vim.notify(err, vim.log.levels.ERROR)
        end
      end
    end,
    desc = 'Previous Trouble/Quickfix Item',
  },
  {
    ']q',
    function()
      if require('trouble').is_open() then
        require('trouble').next({ skip_groups = true, jump = true })
      else
        local ok, err = pcall(vim.cmd.cnext)
        if not ok then
          vim.notify(err, vim.log.levels.ERROR)
        end
      end
    end,
    desc = 'Next Trouble/Quickfix Item',
  },
})

-- quicker: editable quickfix; > and < only apply inside the quickfix window
require('quicker').setup({
  keys = {
    {
      '>',
      function()
        require('quicker').expand({ before = 2, after = 2, add_to_existing = true })
      end,
      desc = 'Expand quickfix context',
    },
    {
      '<',
      function()
        require('quicker').collapse()
      end,
      desc = 'Collapse quickfix context',
    },
  },
})
vim.keymap.set('n', '<leader>xq', function()
  require('quicker').toggle()
end, { desc = 'Quickfix List (Quicker)' })
vim.keymap.set('n', '<leader>xl', function()
  require('quicker').toggle({ list = 'loclist' })
end, { desc = 'Location List (Quicker)' })

-- todo-comments
require('todo-comments').setup({})
set_keys({
  {
    ']t',
    function()
      require('todo-comments').jump_next()
    end,
    desc = 'Next Todo Comment',
  },
  {
    '[t',
    function()
      require('todo-comments').jump_prev()
    end,
    desc = 'Previous Todo Comment',
  },
  { '<leader>xt', '<cmd>Trouble todo toggle<cr>', desc = 'Todo (Trouble)' },
  {
    '<leader>xT',
    '<cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<cr>',
    desc = 'Todo/Fix/Fixme (Trouble)',
  },
  {
    '<leader>st',
    function()
      Snacks.picker.todo_comments()
    end,
    desc = 'Todo',
  },
  {
    '<leader>sT',
    function()
      Snacks.picker.todo_comments({ keywords = { 'TODO', 'FIX', 'FIXME' } })
    end,
    desc = 'Todo/Fix/Fixme',
  },
})

-- swagger-preview: OpenAPI preview in Swagger UI
require('swagger-preview').setup({
  port = 9876,
  host = 'localhost',
})
require('which-key').add({ { '<leader>O', group = 'OpenAPI Swagger' } })
set_keys({
  {
    '<leader>Os',
    function()
      require('swagger-preview').start_server()
    end,
    desc = 'Open preview OpenAPI in Swagger UI',
  },
  {
    '<leader>Ox',
    function()
      require('swagger-preview').stop_server()
    end,
    desc = 'Stop preview OpenAPI in Swagger UI',
  },
  {
    '<leader>Ot',
    function()
      require('swagger-preview').toggle_server()
    end,
    desc = 'Toggle preview OpenAPI in Swagger UI',
  },
})

-- other.nvim: alternate files (source <-> test)
require('other-nvim').setup({
  mappings = {
    'angular',
    'rails',

    -- the "going back to source from tests" from the Rails builtin but with a _spec suffix
    {
      pattern = '(.+)/spec/(.*)/(.*)/(.*)_spec.rb',
      target = {
        { target = '%1/db/%3/%4.rb' },
        { target = '%1/app/%3/%4.rb' },
        { target = '%1/%3/%4.rb' },
      },
    },
    {
      pattern = '(.+)/spec/(.*)/(.*)_spec.rb',
      target = {
        { target = '%1/db/%2/%3.rb' },
        { target = '%1/app/%2/%3.rb' },
        { target = '%1/lib/%2/%3.rb' },
      },
    },
    {
      pattern = '(.+)/spec/(.*)/(.*)_(.*)_spec.rb',
      target = {
        { target = '%1/app/%4s/%3_%4.rb' },
      },
    },
    {
      pattern = '/lib/(.*)/(.*).rb',
      target = '/spec/lib/%1/%2_spec.rb',
      context = 'test',
    },
    -- Jest tests
    {
      pattern = '(.*)/(.*).ts$',
      target = '%1/%2.test.ts',
      context = 'test',
    },
    {
      pattern = '(.*)/(.*).tsx$',
      target = '%1/%2.test.tsx',
      context = 'test',
    },
    {
      pattern = '(.*)/(.*).js$',
      target = '%1/%2.test.js',
      context = 'test',
    },
    {
      pattern = '(.*)/(.*).jsx$',
      target = '%1/%2.test.jsx',
      context = 'test',
    },
    -- Back from tests to files
    {
      pattern = '(.*)/(.*).test.ts$',
      target = '%1/%2.ts',
      context = 'source',
    },
    {
      pattern = '(.*)/(.*).test.tsx$',
      target = '%1/%2.tsx',
      context = 'source',
    },
    {
      pattern = '(.*)/(.*).test.js$',
      target = '%1/%2.js',
      context = 'source',
    },
    {
      pattern = '(.*)/(.*).test.jsx$',
      target = '%1/%2.jsx',
      context = 'source',
    },
  },
  rememberBuffers = false,
  showMissingFiles = false,
})
vim.keymap.set('n', 'go', '<cmd>Other<CR>', { desc = 'Alternate file' })
vim.keymap.set('n', 'gV', '<cmd>OtherVSplit<CR>', { desc = 'Alternate file (vsplit)' })

-- mini.bracketed: [x / ]x motions
require('mini.bracketed').setup({
  file = { suffix = '' },
  window = { suffix = '' },
  quickfix = { suffix = '' },
  yank = { suffix = '' },
  treesitter = { suffix = 'n' },
})

-- mini.move: move lines and selections with Option+hjkl.
-- With the Polish Pro layout, Option+h/j/k/l types ķ ∆ Ż ł instead of sending Alt,
-- so those characters are the mappings; <M-hjkl> is kept for terminals that send Alt.
require('mini.move').setup({
  mappings = {
    left = 'ķ',
    right = 'ł',
    down = '∆',
    up = 'Ż',
    line_left = 'ķ',
    line_right = 'ł',
    line_down = '∆',
    line_up = 'Ż',
  },
  options = {
    reindent_linewise = true,
  },
})
for key, direction in pairs({ h = 'left', j = 'down', k = 'up', l = 'right' }) do
  vim.keymap.set('x', '<M-' .. key .. '>', function()
    MiniMove.move_selection(direction)
  end, { desc = 'Move selection ' .. direction })
  vim.keymap.set('n', '<M-' .. key .. '>', function()
    MiniMove.move_line(direction)
  end, { desc = 'Move line ' .. direction })
end

-- oil: directory buffers
local oil = require('oil')
-- Rows show icons only; gd toggles permissions, size and modification time,
-- each coloured with a syntax group from the colorscheme.
local detail_columns = {
  { 'permissions', highlight = 'Type' },
  { 'size', highlight = 'String' },
  { 'mtime', highlight = 'Keyword' },
  'icon',
}
local compact_columns = { 'icon' }
local details_visible = false

oil.setup({
  default_file_explorer = true,
  columns = compact_columns,
  keymaps_help = {
    border = vim.o.winborder,
  },
  delete_to_trash = true,
  watch_for_changes = true,
  use_default_keymaps = false,
  lsp_file_methods = {
    -- Enable or disable LSP file operations
    enabled = true,
    -- Time to wait for LSP file operations to complete before skipping
    timeout_ms = 3000,
    -- Set to true to autosave buffers that are updated with LSP willRenameFiles
    -- Set to "unmodified" to only save unmodified buffers
    autosave_changes = 'unmodified',
  },
  skip_confirm_for_simple_edits = true,
  prompt_save_on_select_new_entry = true,
  keymaps = {
    ['g?'] = { 'actions.show_help', mode = 'n' },
    ['<CR>'] = 'actions.select',
    ['<leader>\\'] = { 'actions.select', opts = { vertical = true } },
    ['<leader>-'] = { 'actions.select', opts = { horizontal = true } },
    ['<C-p>'] = 'actions.preview',
    ['<C-f>'] = 'actions.preview_scroll_down',
    ['<C-b>'] = 'actions.preview_scroll_up',
    ['<C-c>'] = { 'actions.close', mode = 'n' },
    ['q'] = { 'actions.close', mode = 'n' },
    ['<leader>u'] = 'actions.refresh',
    ['-'] = { 'actions.parent', mode = 'n' },
    ['<BS>'] = { 'actions.parent', mode = 'n' },
    ['_'] = { 'actions.open_cwd', mode = 'n' },
    ['`'] = { 'actions.cd', mode = 'n' },
    ['gs'] = { 'actions.change_sort', mode = 'n' },
    ['gx'] = 'actions.open_external',
    ['g.'] = { 'actions.toggle_hidden', mode = 'n' },
    ['g\\'] = { 'actions.toggle_trash', mode = 'n' },
    ['gd'] = {
      desc = 'Toggle file detail view',
      callback = function()
        details_visible = not details_visible
        require('oil').set_columns(details_visible and detail_columns or compact_columns)
      end,
    },
  },
  view_options = {
    show_hidden = true,
    is_hidden_file = function(name, _)
      local m = name:match('^%.')
      return m ~= nil
    end,
    is_always_hidden = function(name, _)
      return name == '.DS_Store' or name == 'thumbs.db' or name == '..'
    end,
  },
  float = {
    border = vim.o.winborder,
  },
  confirmation = {
    border = vim.o.winborder,
  },
})
vim.keymap.set('n', '-', '<cmd>Oil<cr>', { desc = 'Open parent directory' })

-- Use the FreeDesktop trash adapter for trash functionality
package.loaded['oil.adapters.trash'] = require('oil.adapters.trash.freedesktop')

-- Undo tree: Neovim's bundled nvim.undotree, loaded on first use. open() toggles the window.
vim.keymap.set('n', '<leader>fu', function()
  vim.cmd.packadd('nvim.undotree')
  require('undotree').open()
end, { desc = 'Undo tree' })

-- Sessions: mini.sessions with automatic saving per directory and branch (util/session.lua)
local session = Miszo.util.session
session.setup()
set_keys({
  { '<leader>qs', session.load, desc = 'Restore Session' },
  { '<leader>qS', session.select, desc = 'Select Session' },
  { '<leader>ql', session.load_last, desc = 'Restore Last Session' },
  { '<leader>qw', session.save, desc = 'Save Session' },
  { '<leader>qd', session.stop, desc = "Don't Save Current Session" },
})

-- Navigator: move between Neovim and tmux or Rex panes.
-- Navigator detects tmux and WezTerm itself; Rex needs a custom mux that moves
-- focus to the neighbouring Rex pane once Neovim reaches its edge.
local function rex_navigator_mux()
  local block = vim.env.REX_BLOCK
  if vim.env.TMUX or not block or block == '' then
    return nil
  end
  local rex = vim.env.REX_BIN_DIR and vim.fs.joinpath(vim.env.REX_BIN_DIR, 'rex') or 'rex'
  local directions = { h = 'left', j = 'down', k = 'up', l = 'right' }
  local mux = require('Navigator.mux.vi'):new()
  function mux:navigate(direction)
    local rex_direction = directions[direction]
    if rex_direction then
      local args = vim.json.encode({ direction = rex_direction, wrap = true })
      vim.system({ rex, 'api', 'call', '-s', block, 'session.focus_direction', args })
    end
    return self
  end
  return mux
end

require('Navigator').setup({ mux = rex_navigator_mux() or 'auto' })
set_keys({
  {
    '<C-w>h',
    '<C-\\><C-n><cmd>NavigatorLeft<cr>',
    desc = 'NavigatorLeft',
    silent = true,
    mode = { 'v', 'n', 'i', 't' },
  },
  {
    '<C-w>l',
    '<C-\\><C-n><cmd>NavigatorRight<cr>',
    desc = 'NavigatorRight',
    silent = true,
    mode = { 'v', 'n', 'i', 't' },
  },
  {
    '<C-w>k',
    '<C-\\><C-n><cmd>NavigatorUp<cr>',
    desc = 'NavigatorUp',
    silent = true,
    mode = { 'v', 'n', 'i', 't' },
  },
  {
    '<C-w>j',
    '<C-\\><C-n><cmd>NavigatorDown<cr>',
    desc = 'NavigatorDown',
    silent = true,
    mode = { 'v', 'n', 'i', 't' },
  },
})

-- Local plugin: copy file paths
require('local_plugins.yank-filepath.init').setup()

-- Ghostty's bundled Vim files (filetype and syntax for its config)
local ghostty_vimfiles = '/Applications/Ghostty.app/Contents/Resources/vim/vimfiles/'
if vim.uv.fs_stat(ghostty_vimfiles) then
  vim.opt.rtp:append(ghostty_vimfiles)
end

-- 1Password (op.nvim). Its build hook runs `make install`.
require('op').setup()

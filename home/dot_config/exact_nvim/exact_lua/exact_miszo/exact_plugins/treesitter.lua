-- Filetypes and language mappings for parsers that are not detected by default.
vim.filetype.add({
  extension = {
    mdx = 'mdx',
    godoc = 'godoc',
    ghostty = 'ghostty',
  },
  pattern = {
    ['.*%.blade%.php'] = 'blade',
    ['*.godoc'] = 'godoc',
    ['*.ghostty'] = 'ghostty',
  },
})
vim.treesitter.language.register('markdown', 'mdx')
vim.treesitter.language.register('godoc', 'godoc')
vim.treesitter.language.register('ghostty', 'ghostty')

-- Custom parsers. nvim-treesitter fires `User TSUpdate` whenever it loads its parser table,
-- so this autocmd must exist before anything requires `nvim-treesitter.parsers`.
vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('miszo.treesitter_parsers', { clear = true }),
  pattern = 'TSUpdate',
  callback = function()
    local parsers = require('nvim-treesitter.parsers')
    parsers.blade = {
      install_info = {
        url = 'https://github.com/EmranMR/tree-sitter-blade',
      },
    }
    parsers.just = {
      install_info = {
        url = 'https://github.com/IndianBoy42/tree-sitter-just',
        files = { 'src/parser.c', 'src/scanner.c' },
        branch = 'main',
      },
      maintainers = { '@IndianBoy42' },
    }
    parsers.godoc = {
      install_info = {
        url = 'https://github.com/fredrikaverpil/tree-sitter-godoc',
        files = { 'src/parser.c' },
        version = '*',
      },
      filetype = 'godoc',
    }
  end,
})

-- Registers the dap_repl parser; has to run before nvim-treesitter setup.
require('nvim-dap-repl-highlights').setup()

local TS = require('nvim-treesitter')
TS.setup({})
Miszo.util.treesitter.get_installed(true)

-- Install missing parsers. Building parsers needs the tree-sitter CLI (installed by the build hook).
if vim.fn.executable('tree-sitter') == 1 then
  -- get_installed() without a type also lists query-only languages such as html_tags.
  local installed = {}
  for _, lang in ipairs(TS.get_installed()) do
    installed[lang] = true
  end
  local missing = vim.tbl_filter(function(lang)
    return not installed[lang]
  end, Miszo.config.treesitter.ensure_installed)
  if #missing > 0 then
    TS.install(missing, { summary = true }):await(function()
      Miszo.util.treesitter.get_installed(true)
    end)
  end
else
  vim.notify('tree-sitter CLI not found; skipping parser installation', vim.log.levels.WARN)
end

-- Highlighting, indents and folds for every filetype with an installed parser.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('miszo.treesitter', { clear = true }),
  callback = function(ev)
    local ft = ev.match
    if not Miszo.util.treesitter.have(ft) then
      return
    end
    if Miszo.util.treesitter.have(ft, 'highlights') then
      pcall(vim.treesitter.start, ev.buf)
    end
    if Miszo.util.treesitter.have(ft, 'indents') then
      vim.bo[ev.buf].indentexpr = 'v:lua.Miszo.util.treesitter.indentexpr()'
    end
    if Miszo.util.treesitter.have(ft, 'folds') then
      vim.wo[0][0].foldmethod = 'expr'
      vim.wo[0][0].foldexpr = 'v:lua.Miszo.util.treesitter.foldexpr()'
    end
  end,
})

-- Angular templates
vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile' }, {
  group = vim.api.nvim_create_augroup('miszo.treesitter_angular', { clear = true }),
  pattern = { '*.component.html', '*.container.html' },
  callback = function()
    vim.treesitter.start(nil, 'angular')
  end,
})

-- Textobject motions
require('nvim-treesitter-textobjects').setup({})
local moves = {
  goto_next_start = { [']f'] = '@function.outer', [']c'] = '@class.outer', [']a'] = '@parameter.inner' },
  goto_next_end = { [']F'] = '@function.outer', [']C'] = '@class.outer', [']A'] = '@parameter.inner' },
  goto_previous_start = { ['[f'] = '@function.outer', ['[c'] = '@class.outer', ['[a'] = '@parameter.inner' },
  goto_previous_end = { ['[F'] = '@function.outer', ['[C'] = '@class.outer', ['[A'] = '@parameter.inner' },
}
for method, keymaps in pairs(moves) do
  for key, query in pairs(keymaps) do
    local desc = query:gsub('@', ''):gsub('%..*', '')
    desc = desc:sub(1, 1):upper() .. desc:sub(2)
    desc = (key:sub(1, 1) == '[' and 'Prev ' or 'Next ') .. desc
    desc = desc .. (key:sub(2, 2) == key:sub(2, 2):upper() and ' End' or ' Start')
    vim.keymap.set({ 'n', 'x', 'o' }, key, function()
      -- In diff mode, ]c/[c keep their built-in meaning (next/previous change).
      if vim.wo.diff and key:find('[cC]') then
        return vim.cmd('normal! ' .. key)
      end
      require('nvim-treesitter-textobjects.move')[method](query, 'textobjects')
    end, { desc = desc, silent = true })
  end
end

-- Closing tags for HTML and JSX
require('nvim-ts-autotag').setup({})

-- Sticky scope context
require('treesitter-context').setup({
  enable = true,
  max_lines = 6,
  trim_scope = 'outer',
})

-- Split/join code blocks
local treesj = require('treesj')
treesj.setup({
  use_default_keymaps = false,
})
vim.keymap.set('n', '<leader>M', function()
  treesj.toggle({ split = { recursive = true } })
end, { desc = 'Toggle split/join code block' })

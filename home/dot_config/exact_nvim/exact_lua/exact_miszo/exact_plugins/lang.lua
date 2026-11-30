---@diagnostic disable: missing-fields
-- Language extras: Go, PHP/Laravel, Ruby on Rails (vim-rails, no setup), TypeScript, Markdown, SQL, package.json

---@param keys table[] lazy-style key specs: { lhs, rhs, desc = ..., mode = ..., expr = ... }
local function set_keys(keys)
  for _, key in ipairs(keys) do
    vim.keymap.set(key.mode or 'n', key[1], key[2], { desc = key.desc, expr = key.expr, silent = key.silent })
  end
end

-- Go
require('gopher').setup({})
require('godoc').setup({
  adapters = {
    {
      name = 'go',
      opts = {
        command = 'GoDoc', -- the vim command to invoke Go documentation
        get_syntax_info = function()
          return {
            filetype = 'godoc', -- filetype of the documentation buffer
            language = 'godoc', -- tree-sitter parser, for syntax highlighting
          }
        end,
      },
    },
  },
  window = {
    type = 'vsplit', -- split | vsplit
  },
  picker = { type = 'snacks' },
})
vim.keymap.set('n', '<leader>gD', '<cmd>GoDoc<cr>', { desc = 'GoDoc' })

-- PHP / Laravel
require('laravel').setup({
  notifications = false,
  debug = false,
  keymaps = true,
})
require('phprefactoring').setup()

-- TypeScript
require('ts-error-translator').setup({
  auto_attach = true,
  servers = { 'angularls', 'astro', 'svelte', 'tsc' },
})
require('tsw').setup({})
---@param key string
---@param cmd string
---@param desc string
local function tsw_map(key, cmd, desc)
  vim.keymap.set('n', '<leader>W' .. key, cmd, { desc = desc, silent = true })
end
tsw_map('n', '<cmd>Tsw rt=node show_variables=true show_order=true<cr>', 'Run Tsw with Node')
tsw_map('d', '<cmd>Tsw rt=deno show_variables=true show_order=true<cr>', 'Run Tsw with Deno')
tsw_map('b', '<cmd>Tsw rt=bun show_variables=true show_order=true<cr>', 'Run Tsw with Bun')

-- quicktype: generate types from JSON
require('nvim-quicktype').setup({
  ---@type GlobalConfig
  global = {
    alphabetize_properties = true,
  },
  ---@module 'nvim-quicktype'
  ---@type FileTypeConfig[]
  filetypes = {
    typescript = {
      lang = 'typescript',
      additional_options = {
        ['prefer-types'] = true,
        ['prefer-unions'] = true,
        ['just-types'] = true,
      },
    },
  },
})
vim.keymap.set('n', '<leader>ct', '<cmd>QuickType<cr>', { desc = 'Generate types from JSON' })

-- Markdown: rendering and browser preview
local markdown_icons = Miszo.config.icons.ui.markdown
---@type render.md.UserConfig
require('render-markdown').setup({
  bullet = {
    -- Turn on / off list bullet rendering
    enabled = true,
  },
  checkbox = {
    -- Turn on / off checkbox state rendering
    enabled = true,
    -- Determines how icons fill the available space:
    --  inline:  underlying text is concealed resulting in a left aligned icon
    --  overlay: result is left padded with spaces to hide any additional text
    position = 'inline',
    unchecked = {
      -- Replaces '[ ]' of 'task_list_marker_unchecked'
      icon = '   ' .. markdown_icons.unchecked,
      -- Highlight for the unchecked icon
      highlight = 'RenderMarkdownUnchecked',
      -- Highlight for item associated with unchecked checkbox
      scope_highlight = nil,
    },
    checked = {
      -- Replaces '[x]' of 'task_list_marker_checked'
      icon = '   ' .. markdown_icons.checked,
      -- Highlight for the checked icon
      highlight = 'RenderMarkdownChecked',
      -- Highlight for item associated with checked checkbox
      scope_highlight = nil,
    },
  },
  latex = { enabled = false },
  html = {
    -- Turn on / off all HTML rendering
    enabled = true,
    comment = {
      -- Turn on / off HTML comment concealing
      conceal = false,
    },
  },
  heading = {
    sign = false,
    icons = markdown_icons.headings,
  },
})
require('mdkite').setup({
  port = 8421,
  open_browser = true,
  debounce_ms = 300,
})
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('miszo.mdkite_keys', { clear = true }),
  pattern = { 'markdown', 'markdown.mdx' },
  callback = function(ev)
    local function map(lhs, rhs, desc)
      vim.keymap.set('n', lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    map('<leader>mps', '<cmd>MdKite start<cr>', 'Markdown: Start preview')
    map('<leader>mpS', '<cmd>MdKite stop<cr>', 'Markdown: Stop preview')
    map('<leader>mpr', '<cmd>MdKite refresh<cr>', 'Markdown: Refresh preview')
  end,
})

-- SQL: dadbod and its UI (completion source registered in completion.lua)
local data_path = vim.fn.stdpath('data')

vim.g.db_ui_auto_execute_table_helpers = 1
vim.g.db_ui_save_location = data_path .. '/dadbod_ui'
vim.g.db_ui_show_database_icon = true
vim.g.db_ui_tmp_query_location = data_path .. '/dadbod_ui/tmp'
vim.g.db_ui_use_nerd_fonts = true
vim.g.db_ui_use_nvim_notify = true

-- NOTE: The default behavior of auto-execution of queries on save is disabled
-- this is useful when you have a big query that you don't want to run every time
-- you save the file running those queries can crash neovim to run use the
-- default keymap: <leader>S
vim.g.db_ui_execute_on_save = false
vim.keymap.set('n', '<leader>D', '<cmd>DBUIToggle<CR>', { desc = 'Toggle DBUI' })

-- package.json: versions and package actions
require('package-info').setup()
require('which-key').add({ { '<leader>n', group = 'Package Manager' } })
set_keys({
  {
    '<leader>ns',
    function()
      require('package-info').show()
    end,
    desc = 'Show versions',
  },
  {
    '<leader>nh',
    function()
      require('package-info').hide()
    end,
    desc = 'Hide versions',
  },
  {
    '<leader>nn',
    function()
      require('package-info').toggle()
    end,
    desc = 'Toggle versions',
  },
  {
    '<leader>nr',
    function()
      require('package-info').show({ force = true })
    end,
    desc = 'Refresh versions',
  },
  {
    '<leader>ni',
    function()
      require('package-info').install()
    end,
    desc = 'Install package',
  },
  {
    '<leader>nu',
    function()
      require('package-info').update()
    end,
    desc = 'Update package',
  },
  {
    '<leader>nd',
    function()
      require('package-info').delete()
    end,
    desc = 'Delete package',
  },
  {
    '<leader>nv',
    function()
      require('package-info').change_version()
    end,
    desc = 'Change version',
  },
})

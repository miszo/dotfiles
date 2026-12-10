---@diagnostic disable: missing-fields
-- Editing helpers: pairs, surround, textobjects, yank history, annotations, increments, refactoring, colour highlights

---@param keys table[] lazy-style key specs: { lhs, rhs, desc = ..., mode = ..., expr = ... }
local function set_keys(keys)
  for _, key in ipairs(keys) do
    vim.keymap.set(key.mode or 'n', key[1], key[2], { desc = key.desc, expr = key.expr, silent = key.silent })
  end
end

-- mini.pairs (with the treesitter/markdown-aware wrapper from miszo.util.mini)
Miszo.util.mini.pairs({
  modes = { insert = true, command = true, terminal = false },
  -- skip autopair when next character is one of these
  skip_next = [=[[%w%%%'%[%"%.%`%$]]=],
  -- skip autopair when the cursor is inside these treesitter nodes
  skip_ts = { 'string' },
  -- skip autopair when next character is closing pair
  -- and there are more closing pairs than opening pairs
  skip_unbalanced = true,
  -- better deal with markdown code blocks
  markdown = true,
})

-- mini.surround: mappings under gs*
require('mini.surround').setup({
  mappings = {
    add = 'gsa', -- Add surrounding in Normal and Visual modes
    delete = 'gsd', -- Delete surrounding
    find = 'gsf', -- Find surrounding (to the right)
    find_left = 'gsF', -- Find surrounding (to the left)
    highlight = 'gsh', -- Highlight surrounding
    replace = 'gsr', -- Replace surrounding
    update_n_lines = 'gsn', -- Update `n_lines`
  },
})

-- mini.ai: treesitter-aware textobjects
local ai = require('mini.ai')
local ai_opts = {
  n_lines = 500,
  custom_textobjects = {
    o = ai.gen_spec.treesitter({ -- code block
      a = { '@block.outer', '@conditional.outer', '@loop.outer' },
      i = { '@block.inner', '@conditional.inner', '@loop.inner' },
    }),
    f = ai.gen_spec.treesitter({ a = '@function.outer', i = '@function.inner' }), -- function
    c = ai.gen_spec.treesitter({ a = '@class.outer', i = '@class.inner' }), -- class
    t = { '<([%p%w]-)%f[^<%w][^<>]->.-</%1>', '^<.->().*()</[^/]->$' }, -- tags
    d = { '%f[%d]%d+' }, -- digits
    e = { -- Word with case
      { '%u[%l%d]+%f[^%l%d]', '%f[%S][%l%d]+%f[^%l%d]', '%f[%P][%l%d]+%f[^%l%d]', '^[%l%d]+%f[^%l%d]' },
      '^().*()$',
    },
    g = Miszo.util.mini.ai_buffer, -- buffer
    u = ai.gen_spec.function_call(), -- u for "Usage"
    U = ai.gen_spec.function_call({ name_pattern = '[%w_]' }), -- without dot in function name
  },
}
ai.setup(ai_opts)
Miszo.util.mini.ai_whichkey(ai_opts)

-- yanky: yank history and better put
require('yanky').setup({
  -- Yanks are highlighted by the TextYankPost autocmd (config/autocmds.lua)
  highlight = { on_yank = false, timer = 150 },
})
--stylua: ignore start
set_keys({
  {
    '<leader>P',
    function()
      Snacks.picker.yanky()
    end,
    mode = { 'n', 'x' },
    desc = 'Open Yank History',
  },
  { 'y', '<Plug>(YankyYank)', mode = { 'n', 'x' }, desc = 'Yank Text' },
  { 'p', '<Plug>(YankyPutAfter)', mode = { 'n', 'x' }, desc = 'Put Text After Cursor' },
  { 'P', '<Plug>(YankyPutBefore)', mode = { 'n', 'x' }, desc = 'Put Text Before Cursor' },
  { 'gp', '<Plug>(YankyGPutAfter)', mode = { 'n', 'x' }, desc = 'Put Text After Selection' },
  { 'gP', '<Plug>(YankyGPutBefore)', mode = { 'n', 'x' }, desc = 'Put Text Before Selection' },
  { '[y', '<Plug>(YankyCycleForward)', desc = 'Cycle Forward Through Yank History' },
  { ']y', '<Plug>(YankyCycleBackward)', desc = 'Cycle Backward Through Yank History' },
  { ']p', '<Plug>(YankyPutIndentAfterLinewise)', desc = 'Put Indented After Cursor (Linewise)' },
  { '[p', '<Plug>(YankyPutIndentBeforeLinewise)', desc = 'Put Indented Before Cursor (Linewise)' },
  { ']P', '<Plug>(YankyPutIndentAfterLinewise)', desc = 'Put Indented After Cursor (Linewise)' },
  { '[P', '<Plug>(YankyPutIndentBeforeLinewise)', desc = 'Put Indented Before Cursor (Linewise)' },
  { '>p', '<Plug>(YankyPutIndentAfterShiftRight)', desc = 'Put and Indent Right' },
  { '<p', '<Plug>(YankyPutIndentAfterShiftLeft)', desc = 'Put and Indent Left' },
  { '>P', '<Plug>(YankyPutIndentBeforeShiftRight)', desc = 'Put Before and Indent Right' },
  { '<P', '<Plug>(YankyPutIndentBeforeShiftLeft)', desc = 'Put Before and Indent Left' },
  { '=p', '<Plug>(YankyPutAfterFilter)', desc = 'Put After Applying a Filter' },
  { '=P', '<Plug>(YankyPutBeforeFilter)', desc = 'Put Before Applying a Filter' },
})
--stylua: ignore end

-- neogen: annotations, expanded with native snippets
require('neogen').setup({
  snippet_engine = 'nvim',
})
vim.keymap.set('n', '<leader>cn', function()
  require('neogen').generate()
end, { desc = 'Generate Annotations (Neogen)' })

-- dial: <C-a>/<C-x> with per-filetype groups
local dial_opts = (function()
  local augend = require('dial.augend')

  local logical_alias = augend.constant.new({
    elements = { '&&', '||' },
    word = false,
    cyclic = true,
  })

  local hexcolor_alias = augend.hexcolor.new({ case = 'lower' })

  local let_const_alias = augend.constant.new({
    elements = { 'let', 'const' },
    word = true,
    cyclic = true,
  })

  local ts_cast_alias = augend.constant.new({
    elements = { 'as', 'satisfies' },
    word = true,
    cyclic = true,
  })

  local ordinal_numbers = augend.constant.new({
    -- elements through which we cycle. When we increment, we go down
    -- On decrement we go up
    elements = {
      'first',
      'second',
      'third',
      'fourth',
      'fifth',
      'sixth',
      'seventh',
      'eighth',
      'ninth',
      'tenth',
    },
    -- if true, it only matches strings with word boundary. firstDate wouldn't work for example
    word = false,
    -- do we cycle back and forth (tenth to first on increment, first to tenth on decrement).
    -- Otherwise nothing will happen when there are no further values
    cyclic = true,
  })

  local weekdays = augend.constant.new({
    elements = {
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    },
    word = true,
    cyclic = true,
  })

  local months = augend.constant.new({
    elements = {
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    },
    word = true,
    cyclic = true,
  })

  local capitalized_boolean = augend.constant.new({
    elements = {
      'True',
      'False',
    },
    word = true,
    cyclic = true,
  })

  return {
    dials_by_ft = {
      css = 'css',
      vue = 'vue',
      javascript = 'typescript',
      typescript = 'typescript',
      typescriptreact = 'typescript',
      javascriptreact = 'typescript',
      json = 'json',
      lua = 'lua',
      markdown = 'markdown',
      sass = 'css',
      scss = 'css',
      less = 'css',
      python = 'python',
    },
    groups = {
      default = {
        augend.integer.alias.decimal, -- nonnegative decimal number (0, 1, 2, 3, ...)
        augend.integer.alias.decimal_int, -- nonnegative and negative decimal number
        augend.integer.alias.hex, -- nonnegative hex number  (0x01, 0x1a1f, etc.)
        augend.date.alias['%Y/%m/%d'], -- date (2022/02/19, etc.)
        ordinal_numbers,
        weekdays,
        months,
        capitalized_boolean,
        augend.constant.alias.bool, -- boolean value (true <-> false)
        logical_alias,
        augend.semver.alias.semver,
        augend.constant.new({ elements = { 'start', 'end' } }),
        augend.constant.new({ elements = { 'top', 'bottom' } }),
        augend.constant.new({ elements = { 'on', 'off' } }),
        augend.case.new({
          types = { 'PascalCase', 'camelCase', 'snake_case', 'kebab-case', 'SCREAMING_SNAKE_CASE' },
        }),
      },
      vue = {
        let_const_alias,
        ts_cast_alias,
        hexcolor_alias,
        logical_alias,
      },
      typescript = {
        let_const_alias,
        ts_cast_alias,
        hexcolor_alias,
        logical_alias,
      },
      javascript = {
        let_const_alias,
        hexcolor_alias,
        logical_alias,
      },
      css = {
        hexcolor_alias,
      },
      markdown = {
        augend.misc.alias.markdown_header, -- markdown header (##, ###, ####, etc.)
        augend.constant.new({
          elements = { '[ ]', '[x]' },
          word = false,
          cyclic = true,
        }),
        augend.misc.alias.markdown_header,
      },
      json = {
        augend.semver.alias.semver, -- versioning (v1.1.2)
      },
      lua = {
        augend.paren.alias.lua_str_literal, -- Lua string literal brackets ([], {}, etc.)
        augend.constant.new({
          elements = { 'and', 'or' },
          word = true, -- if false, "sand" is incremented into "sor", "doctor" into "doctand", etc.
          cyclic = true, -- "or" is incremented into "and".
        }),
      },
      python = {
        augend.constant.new({
          elements = { 'and', 'or' },
        }),
      },
    },
  }
end)()
for name, group in pairs(dial_opts.groups) do
  if name ~= 'default' then
    vim.list_extend(group, dial_opts.groups.default)
  end
end
require('dial.config').augends:register_group(dial_opts.groups)
---@param increment boolean
local function dial(increment)
  local group = dial_opts.dials_by_ft[vim.bo.filetype] or 'default'
  local map = require('dial.map')
  return increment and map.inc_normal(group) or map.dec_normal(group)
end
vim.keymap.set('n', '<C-a>', function()
  return dial(true)
end, { expr = true, desc = 'Increment' })
vim.keymap.set('n', '<C-x>', function()
  return dial(false)
end, { expr = true, desc = 'Decrement' })

-- refactoring
require('refactoring').setup({
  show_success_message = true,
})
require('which-key').add({ { '<leader>r', group = 'refactor', mode = { 'n', 'v' } } })
set_keys({
  {
    '<leader>rs',
    function()
      require('refactoring').select_refactor()
    end,
    mode = { 'n', 'x' },
    desc = 'Select Refactor',
  },
  {
    '<leader>ri',
    function()
      return require('refactoring').inline_var()
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Inline Variable',
  },
  {
    '<leader>rI',
    function()
      return require('refactoring').inline_func()
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Inline Function',
  },
  {
    '<leader>rf',
    function()
      return require('refactoring').extract_func()
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Extract Function',
  },
  {
    '<leader>rF',
    function()
      return require('refactoring').extract_func_to_file()
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Extract Function To File',
  },
  {
    '<leader>rx',
    function()
      return require('refactoring').extract_var()
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Extract Variable',
  },
  {
    '<leader>rP',
    function()
      return require('refactoring.debug').print_loc({ output_location = 'above' })
    end,
    expr = true,
    desc = 'Debug Print Location',
  },
  {
    '<leader>rp',
    function()
      return require('refactoring.debug').print_var({ output_location = 'below' })
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Debug Print Variable',
  },
  {
    '<leader>rc',
    function()
      return require('refactoring.debug').cleanup({ restore_view = true })
    end,
    mode = { 'n', 'x' },
    expr = true,
    desc = 'Debug Cleanup',
  },
})

-- mini.hipatterns: hex colours and Tailwind classes
local hipatterns_hl = {} ---@type table<string, true>
local hi = require('mini.hipatterns')
local opts = {
  -- custom LazyVim option to enable the tailwind integration
  tailwind = {
    enabled = true,
    ft = {
      'astro',
      'css',
      'heex',
      'html',
      'html-eex',
      'javascript',
      'javascriptreact',
      'rust',
      'svelte',
      'typescript',
      'typescriptreact',
      'vue',
    },
    -- full: the whole css class will be highlighted
    -- compact: only the color will be highlighted
    style = 'full',
  },
  highlighters = {
    hex_color = hi.gen_highlighter.hex_color({ priority = 2000 }),
    shorthand = {
      pattern = '()#%x%x%x()%f[^%x%w]',
      group = function(_, _, data)
        ---@type string
        local match = data.full_match
        -- don't color #add (use it too often as a private function in TS)
        if match == '#add' then
          return
        end
        local r, g, b = match:sub(2, 2), match:sub(3, 3), match:sub(4, 4)
        local hex_color = '#' .. r .. r .. g .. g .. b .. b

        return MiniHipatterns.compute_hex_color_group(hex_color, 'bg')
      end,
      extmark_opts = { priority = 2000 },
    },
  },
}
if type(opts.tailwind) == 'table' and opts.tailwind.enabled then
  -- reset hl groups when colorscheme changes
  vim.api.nvim_create_autocmd('ColorScheme', {
    callback = function()
      hipatterns_hl = {}
    end,
  })
  opts.highlighters.tailwind = {
    pattern = function()
      if not vim.tbl_contains(opts.tailwind.ft, vim.bo.filetype) then
        return
      end
      if opts.tailwind.style == 'full' then
        return '%f[%w:-]()[%w:-]+%-[a-z%-]+%-%d+()%f[^%w:-]'
      elseif opts.tailwind.style == 'compact' then
        return '%f[%w:-][%w:-]+%-()[a-z%-]+%-%d+()%f[^%w:-]'
      end
    end,
    group = function(_, _, m)
      ---@type string
      local match = m.full_match
      ---@type string, number
      local color, shade = match:match('[%w-]+%-([a-z%-]+)%-(%d+)')
      shade = tonumber(shade)
      local bg = vim.tbl_get(Miszo.config.tailwind.colors, color, shade)
      if bg then
        local hl = 'MiniHipatternsTailwind' .. color .. shade
        if not hipatterns_hl[hl] then
          hipatterns_hl[hl] = true
          local bg_shade = shade == 500 and 950 or shade < 500 and 900 or 100
          local fg = vim.tbl_get(Miszo.config.tailwind.colors, color, bg_shade)
          vim.api.nvim_set_hl(0, hl, { bg = '#' .. bg, fg = '#' .. fg })
        end
        return hl
      end
    end,
    extmark_opts = { priority = 2000 },
  }
end
hi.setup(opts)

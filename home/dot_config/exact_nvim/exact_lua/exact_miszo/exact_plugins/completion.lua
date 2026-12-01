-- blink.cmp with native snippets (vim.snippet); friendly-snippets is picked up from the runtimepath.
require('blink.cmp').setup({
  signature = { enabled = true },
  appearance = {
    use_nvim_cmp_as_default = false,
    nerd_font_variant = 'normal',
  },
  sources = {
    default = { 'dadbod', 'laravel', 'lazydev', 'lsp', 'path', 'snippets', 'buffer' },
    per_filetype = {
      sql = { 'snippets', 'dadbod', 'buffer' },
    },
    providers = {
      lazydev = {
        name = 'LazyDev',
        module = 'lazydev.integrations.blink',
        score_offset = 100,
      },
      laravel = {
        name = 'Laravel',
        module = 'laravel.blink_source',
      },
      cmdline = {
        -- Require 2 characters only for the command name itself; after a space or a trigger
        -- character such as `.` (`:lua vim.`), show completions straight away.
        min_keyword_length = function(ctx)
          if ctx.mode == 'cmdline' and not ctx.line:find(' ') then
            return 2
          end
          return 0
        end,
      },
      dadbod = {
        name = 'Dadbod',
        module = 'vim_dadbod_completion.blink',
        score_offset = 100,
      },
    },
  },
  -- Super-tab configuration
  keymap = {
    ['<C-f>'] = {},
    ['<C-space>'] = { 'show', 'show_documentation', 'hide_documentation' },
    ['<C-e>'] = { 'hide', 'fallback' },
    ['<CR>'] = { 'accept', 'fallback' },
    ['<Tab>'] = {
      Miszo.util.cmp.map({ 'snippet_forward', 'ai_nes', 'ai_accept' }),
      'fallback',
    },
    ['<S-Tab>'] = {
      'snippet_backward',
      'fallback',
    },
    ['<Up>'] = { 'select_prev', 'fallback' },
    ['<Down>'] = { 'select_next', 'fallback' },
    ['<C-p>'] = { 'select_prev', 'fallback' },
    ['<C-n>'] = { 'select_next', 'fallback' },
    ['<C-up>'] = { 'scroll_documentation_up', 'fallback' },
    ['<C-down>'] = { 'scroll_documentation_down', 'fallback' },
  },
  cmdline = {
    enabled = true,
    completion = { menu = { auto_show = true } },
    -- The 'cmdline' preset stays (Tab/S-Tab, C-n/C-p, C-y, C-e); the insert-mode keymap is not
    -- inherited because its Tab runs snippet and AI actions.
    keymap = {
      preset = 'cmdline',
      ['<CR>'] = { 'accept_and_enter', 'fallback' },
      ['<C-space>'] = { 'show', 'hide' },
      -- Arrows move through the menu while it is open, and recall history otherwise.
      ['<Up>'] = { 'select_prev', 'fallback' },
      ['<Down>'] = { 'select_next', 'fallback' },
      -- Left/Right edit the command line instead of selecting items (preset default).
      ['<Left>'] = {},
      ['<Right>'] = {},
      ['<C-e>'] = { 'hide' },
      ['<C-y>'] = { 'accept', 'fallback' },
    },
  },
  completion = {
    accept = { auto_brackets = { enabled = false } },
    menu = {
      border = nil,
      scrolloff = 1,
      scrollbar = false,
      draw = {
        columns = {
          { 'kind_icon' },
          { 'label', 'label_description', gap = 1 },
          { 'kind' },
          { 'source_name' },
        },
      },
    },
    documentation = {
      window = {
        border = vim.o.winborder,
        scrollbar = false,
        winhighlight = 'Normal:BlinkCmpDoc,FloatBorder:BlinkCmpDocBorder,EndOfBuffer:BlinkCmpDoc',
      },
      auto_show = true,
      auto_show_delay_ms = 500,
    },
  },
})

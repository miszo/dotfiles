---@diagnostic disable: missing-fields
-- AI: Copilot language server (inline suggestions; the LSP that sidekick needs) and sidekick
-- (NES and AI CLIs). One-time sign-in after install: :LspCopilotSignIn in a buffer Copilot attached to.

---@param keys table[] lazy-style key specs: { lhs, rhs, desc = ..., mode = ..., expr = ... }
local function set_keys(keys)
  for _, key in ipairs(keys) do
    vim.keymap.set(key.mode or 'n', key[1], key[2], { desc = key.desc, expr = key.expr, silent = key.silent })
  end
end

-- Inline suggestions: Neovim's native LSP inline completion with the Copilot language server
-- (lsp/copilot.lua, installed by Mason). sidekick reads the same client for NES and status.
-- Register the config by name: sidekick's health check looks for it in vim.lsp.config._configs,
-- which holds only configs passed to vim.lsp.config(), not ones read from lsp/*.lua.
vim.lsp.config('copilot', {})
vim.lsp.inline_completion.enable()
vim.keymap.set('i', '<M-]>', function()
  vim.lsp.inline_completion.select({ count = 1 })
end, { desc = 'Copilot: next suggestion' })
vim.keymap.set('i', '<M-[>', function()
  vim.lsp.inline_completion.select({ count = -1 })
end, { desc = 'Copilot: previous suggestion' })

-- Register the inline suggestion accept action for blink.cmp's <Tab>
Miszo.util.cmp.actions.ai_accept = function()
  Miszo.util.cmp.create_undo()
  return vim.lsp.inline_completion.get()
end

-- Rex backend: inside a Rex terminal (and not inside tmux), sidekick runs AI CLIs in a Rex split.
local in_rex = vim.env.REX_BLOCK ~= nil and vim.env.TMUX == nil
require('sidekick-rex').setup()
if in_rex then
  -- Claude Code, OpenCode and Codex submit on alt+enter and insert a newline on Enter
  -- (see their keybinding configs), so sidekick's submit sends alt+enter to them.
  local rex_backend = require('sidekick-rex.backend')
  local submit_with_enter = rex_backend.submit
  local submits_with_alt_enter = { claude = true, opencode = true, codex = true }
  function rex_backend:submit()
    if not submits_with_alt_enter[self.tool.name] then
      return submit_with_enter(self)
    end
    local rex = vim.env.REX_BIN_DIR and vim.fs.joinpath(vim.env.REX_BIN_DIR, 'rex') or 'rex'
    vim.system({ rex, '-s', vim.env.REX_BLOCK, 'send-key', '-b', self.rex_block_id, 'alt+enter' }):wait()
  end
end

---@type sidekick.Config
require('sidekick').setup({
  -- Next Edit Suggestions configuration
  nes = {
    enabled = true,
    debounce = 100,
    -- trigger = {
    --   events = { 'ModeChanged i:n', 'TextChanged', 'User SidekickNesDone' },
    -- },
    clear = {
      events = { 'TextChangedI', 'InsertEnter' },
      esc = true,
    },
    diff = {
      inline = 'words', -- word-level inline diffs
    },
  },
  -- Signs configuration
  signs = {
    enabled = true,
    icon = Miszo.config.icons.kinds.Copilot,
  },
  -- Jump configuration
  jump = {
    jumplist = true, -- add entries to jumplist when navigating
  },
  -- CLI Tools Integration
  cli = {
    watch = true, -- auto-reload files modified by AI tools
    -- Window configuration for AI CLI tools
    win = {
      layout = 'right', -- right split for OpenCode terminal
      wo = {},
      bo = {},
      -- Split configuration (for right layout)
      split = {
        width = 140, -- 140 columns for the right split
        height = 0, -- use default height
      },
      -- Terminal keymaps
      keys = {
        buffers = { '<c-b>', 'buffers', mode = 'nt', desc = 'open buffer picker' },
        files = { '<c-f>', 'files', mode = 'nt', desc = 'open file picker' },
        hide_n = { 'q', 'hide', mode = 'n', desc = 'hide the terminal window' },
        hide_ctrl_q = { '<c-q>', 'hide', mode = 'n', desc = 'hide the terminal window' },
        hide_ctrl_dot = { '<c-.>', 'hide', mode = 'nt', desc = 'hide the terminal window' },
        hide_ctrl_z = { '<c-z>', 'hide', mode = 'nt', desc = 'hide the terminal window' },
        prompt = { '<c-P>', 'prompt', mode = 't', desc = 'insert prompt or context' },
        stopinsert = { '<c-q>', 'stopinsert', mode = 't', desc = 'enter normal mode' },
        -- Navigate windows in terminal mode
        nav_left = { '<c-h>', 'nav_left', expr = true, desc = 'navigate to the left window' },
        nav_down = { '<c-j>', 'nav_down', expr = true, desc = 'navigate to the below window' },
        nav_up = { '<c-k>', 'nav_up', expr = true, desc = 'navigate to the above window' },
        nav_right = { '<c-l>', 'nav_right', expr = true, desc = 'navigate to the right window' },
      },
    },
    -- Multiplexer for persistent sessions: Rex inside Rex, tmux otherwise
    mux = {
      backend = in_rex and 'rex' or 'tmux',
      enabled = true,
      create = 'split', -- create sessions in a split beside Neovim
      split = {
        vertical = true, -- vertical or horizontal split
        size = 0.4, -- size of the split (0-1 for percentage)
      },
    },
    -- AI CLI Tools configuration
    tools = {
      claude = { cmd = { 'claude' } },
      codex = { cmd = { 'codex', '--enable', 'web_search_request' } },
      copilot = { cmd = { 'copilot', '--banner' } },
      cursor = { cmd = { 'cursor-agent' } },
      gemini = { cmd = { 'gemini' } },
      devin = { cmd = { 'devin' } },
      opencode = {
        cmd = { 'opencode' },
        -- Workaround for OpenCode issue #445
        env = { OPENCODE_THEME = 'system' },
      },
    },
    -- Prompt library for common tasks
    prompts = {
      changes = 'Can you review my changes?',
      diagnostics = 'Can you help me fix the diagnostics in {file}?\n{diagnostics}',
      diagnostics_all = 'Can you help me fix these diagnostics?\n{diagnostics_all}',
      document = 'Add documentation to {function|line}',
      explain = 'Explain {this}',
      fix = 'Can you fix {this}?',
      optimize = 'How can {this} be optimized?',
      review = 'Can you review {file} for any issues or improvements?',
      tests = 'Can you write tests for {this}?',
      -- Simple context prompts
      buffers = '{buffers}',
      file = '{file}',
      line = '{line}',
      position = '{position}',
      quickfix = '{quickfix}',
      selection = '{selection}',
      ['function'] = '{function}',
      class = '{class}',
    },
    -- Preferred picker for file selection
    picker = 'snacks', -- use Snacks.nvim picker
  },
  -- Copilot status tracking
  copilot = {
    status = {
      enabled = true,
      level = vim.log.levels.WARN,
    },
  },
  -- UI configuration
  ui = {
    icons = Miszo.config.icons.ai_sidekick,
  },
})
Miszo.util.cmp.actions.ai_nes = function()
  local Nes = require('sidekick.nes')
  if Nes.have() and (Nes.jump() or Nes.apply()) then
    return true
  end
end
Miszo.util.diagnostics.automatically_disable_diagnostics_for_nes()

--stylua: ignore start
set_keys({
  -- Tab navigation for Next Edit Suggestions
  {
    '<tab>',
    Miszo.util.cmp.map({ 'ai_nes' }, '<tab>'),
    expr = true,
    desc = 'Sidekick: Goto/Apply Next Edit Suggestion',
    mode = { 'n' },
  },
  -- ctrl-dot to focus CLI terminal
  {
    '<c-.>',
    function()
      require('sidekick.cli').focus()
    end,
    desc = 'Sidekick: Toggle CLI Terminal',
    mode = { 'n', 't', 'i', 'x' },
  },
  -- AI commands prefix: <leader>a
  {
    '<leader>aa',
    function()
      require('sidekick.cli').toggle({ focus = true })
    end,
    desc = 'Sidekick: Toggle CLI',
  },
  {
    '<leader>ao',
    function()
      if vim.fn.executable('opencode') == 0 then
        return vim.notify('OpenCode CLI not found', vim.log.levels.INFO)
      end
      require('sidekick.cli').toggle({ name = 'opencode', focus = true })
    end,
    desc = 'Sidekick: Toggle OpenCode',
  },
  {
    '<leader>ac',
    function()
      if vim.fn.executable('claude') == 0 then
        return vim.notify('Claude CLI not found', vim.log.levels.INFO)
      end
      require('sidekick.cli').toggle({ name = 'claude', focus = true })
    end,
    desc = 'Sidekick: Toggle Claude Code',
  },
  {
    '<leader>aC',
    function()
      if vim.fn.executable('codex') == 0 then
        return vim.notify('Codex CLI not found', vim.log.levels.INFO)
      end
      require('sidekick.cli').toggle({ name = 'codex', focus = true })
    end,
    desc = 'Sidekick: Toggle Codex CLI',
  },
  {
    '<leader>ad',
    function()
      if vim.fn.executable('devin') == 0 then
        return vim.notify('Devin CLI not found', vim.log.levels.INFO)
      end
      require('sidekick.cli').toggle({ name = 'devin', focus = true })
    end,
    desc = 'Sidekick: Toggle Devin CLI',
  },
  {
    '<leader>as',
    function()
      require('sidekick.cli').select()
    end,
    desc = 'Sidekick: Select CLI Tool',
  },
  {
    '<leader>aD',
    function()
      require('sidekick.cli').close()
    end,
    desc = 'Sidekick: Close/Detach CLI Session',
  },
  {
    '<leader>at',
    function()
      require('sidekick.cli').send({ msg = '{this}' })
    end,
    mode = { 'x', 'n' },
    desc = 'Sidekick: Send This (context)',
  },
  {
    '<leader>af',
    function()
      require('sidekick.cli').send({ msg = '{file}' })
    end,
    desc = 'Sidekick: Send File',
  },
  {
    '<leader>av',
    function()
      require('sidekick.cli').send({ msg = '{selection}' })
    end,
    mode = { 'x' },
    desc = 'Sidekick: Send Visual Selection',
  },
  {
    '<leader>ap',
    function()
      require('sidekick.cli').prompt()
    end,
    mode = { 'n', 'x' },
    desc = 'Sidekick: Select Prompt',
  },
})
--stylua: ignore end

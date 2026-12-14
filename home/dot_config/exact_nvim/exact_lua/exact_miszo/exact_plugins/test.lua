---@diagnostic disable: missing-fields
-- Testing: neotest. Every adapter is registered, and each claims only its own files:
--   jest:      file name matches and the project depends on jest (neotest-jest's own check)
--   vitest:    the project depends on vitest (neotest-vitest's own check)
--   node:test: *.test/*.spec file (also .mjs, .cjs, .mts, .cts) that imports node:test
--   bun:       a bun lockfile or bunfig.toml above the file
--   golang:    inside a go.mod or go.work (skips neotest-golang's recursive go.mod scan)
--   busted:    *_spec.lua under a .busted file or a project-local lua_modules (luarocks) tree
--   mini.test: test_*.lua or *_spec.lua in tests/, next to a tests/minimal_init.lua that sets up
--              mini.test or a lazy.nvim tests/minit.lua (local adapter, lua/local_plugins)
--   rspec, zig: their own file and root detection
-- This works for any project in the session. neotest is set up on the first <leader>t* keypress.

local function find_jest_config(file_path)
  return Miszo.util.root.find_marker(file_path, Miszo.util.config_files.js_config_filenames('jest'))
end

local function find_vitest_config(file_path)
  return Miszo.util.root.find_marker(
    file_path,
    vim.tbl_extend(
      'keep',
      Miszo.util.config_files.js_config_filenames('vitest'),
      Miszo.util.config_files.js_config_filenames('vite')
    )
  )
end

-- Neotest calls is_test_file in a fast event context, so no vim.fn here.
local function imports_node_test(file_path)
  local file = file_path and io.open(file_path, 'r')
  if not file then
    return false
  end

  local found = false
  for _ = 1, 20 do -- only the first 20 lines, imports live at the top
    local line = file:read('l')
    if not line then
      break
    end
    if line:match('^%s*import%s+.*%s+from%s+[\'"]node:test[\'"]') or line:match('require%([\'"]node:test[\'"]%)') then
      found = true
      break
    end
  end

  file:close()
  return found
end

-- neotest-nodejs only matches .js/.jsx/.ts/.tsx/.coffee test files, which misses .test.mjs.
local node_test_file_patterns = { '%.test%.[cm]?[jt]sx?$', '%.spec%.[cm]?[jt]sx?$' }

---@param file_path string?
local function is_node_test_file(file_path)
  if not file_path then
    return false
  end
  for _, pattern in ipairs(node_test_file_patterns) do
    if file_path:match(pattern) then
      return imports_node_test(file_path)
    end
  end
  return false
end

local function setup_nodejs_adapter(adapter)
  return adapter({ nodeCommand = 'node', isTestFile = is_node_test_file })
end

-- Jest's own root is the nearest package.json, which in a monorepo gives one
-- adapter (so one result/watch/summary tree) per workspace package. Key it off
-- the lockfile instead, so the whole repo shares a single jest adapter.
local function find_js_root(file_path)
  return Miszo.util.root.find_path(file_path, { 'yarn.lock', 'package-lock.json', 'pnpm-lock.yaml' })
end

local function setup_jest_adapter(adapter)
  adapter = adapter({
    cwd = find_js_root,
    jestConfigFile = find_jest_config,
    jest_test_discovery = true,
  })

  local original_root = adapter.root

  adapter.root = function(dir)
    return find_js_root(dir) or original_root(dir)
  end

  return adapter
end

-- Without a go.mod or go.work at or above the directory, neotest-golang scans the whole tree
-- below it for go.mod files with a synchronous scandir. In a large JS monorepo that blocks the
-- editor for tens of seconds, so only use its root detection inside a Go module or workspace.
local function setup_golang_adapter(adapter)
  adapter = adapter({ dap_go_enabled = true })
  local original_root = adapter.root

  adapter.root = function(dir)
    if Miszo.util.root.find_path(dir, { 'go.work', 'go.mod' }) then
      return original_root(dir)
    end
  end

  return adapter
end

-- neotest-bun's root is the nearest package.json and its file check is name-based, so on its
-- own it would claim every *.test.ts in a jest project. Require a bun project marker instead.
local bun_markers = { 'bunfig.toml', 'bun.lock', 'bun.lockb' }

local function setup_bun_adapter(adapter)
  local matches_test_file_name = adapter.is_test_file

  adapter.root = function(dir)
    return Miszo.util.root.find_path(dir, bun_markers)
  end
  adapter.is_test_file = function(file_path)
    return matches_test_file_name(file_path) and Miszo.util.root.find_path(file_path, bun_markers) ~= nil
  end

  return adapter
end

-- neotest-busted's root markers include .git and stylua.toml, and its file check is name-based,
-- so on its own it would claim every *_spec.lua, including mini.test specs. Require a busted
-- project marker instead. local_luarocks_only = false also finds busted in ~/.luarocks.
local busted_markers = { '.busted', 'lua_modules' }

local function setup_busted_adapter(adapter)
  adapter = adapter({ local_luarocks_only = false })
  local matches_test_file_name = adapter.is_test_file

  adapter.root = function(dir)
    return Miszo.util.root.find_path(dir, busted_markers)
  end
  adapter.is_test_file = function(file_path)
    return matches_test_file_name(file_path) and Miszo.util.root.find_path(file_path, busted_markers) ~= nil
  end

  return adapter
end

local function parse_tsx_positions_in_main_process()
  local treesitter = require('neotest.lib').treesitter
  local original_parse_positions = treesitter.parse_positions

  treesitter.parse_positions = function(file_path, query, opts)
    if vim.endswith(file_path, '.tsx') and type(opts and opts.build_position) == 'string' then
      opts = vim.deepcopy(opts)
      opts.build_position = assert(loadstring('return ' .. opts.build_position))()
    end

    return original_parse_positions(file_path, query, opts)
  end
end

local configured = false
local function setup_neotest()
  if configured then
    return
  end
  configured = true

  parse_tsx_positions_in_main_process()

  ---@type neotest.Config
  local opts = {
    adapters = {
      ['neotest-rspec'] = {},
      ['neotest-zig'] = {},
      ['neotest-busted'] = setup_busted_adapter,
      ['local_plugins.neotest-mini-test'] = {},
      ['neotest-golang'] = setup_golang_adapter,
      ['neotest-vitest'] = { vitestConfigFile = find_vitest_config },
      ['neotest-bun'] = setup_bun_adapter,
      ['neotest-nodejs'] = setup_nodejs_adapter,
      ['neotest-jest'] = setup_jest_adapter,
    },
    discovery = {
      enabled = false,
    },
    floating = {
      border = vim.o.winborder,
    },
    status = { virtual_text = true },
    output = { open_on_run = true },
    quickfix = {
      open = function()
        require('trouble').open({ mode = 'quickfix', focus = false })
      end,
    },
  }

  local neotest_ns = vim.api.nvim_create_namespace('miszo/neotest')
  vim.diagnostic.config({
    virtual_text = {
      format = function(diagnostic)
        -- Replace newline and tab characters with space for more compact diagnostics
        local message = diagnostic.message:gsub('\n', ' '):gsub('\t', ' '):gsub('%s+', ' '):gsub('^%s+', '')
        return message
      end,
    },
  }, neotest_ns)

  opts.consumers = opts.consumers or {}
  -- Refresh and auto close trouble after running tests
  ---@type neotest.Consumer
  opts.consumers.trouble = function(client)
    client.listeners.results = function(adapter_id, results, partial)
      if partial then
        return
      end
      local tree = assert(client:get_position(nil, { adapter = adapter_id }))

      local failed = 0
      for pos_id, result in pairs(results) do
        if result.status == 'failed' and tree:get_key(pos_id) then
          failed = failed + 1
        end
      end
      vim.schedule(function()
        local trouble = require('trouble')
        if trouble.is_open() then
          trouble.refresh()
          if failed == 0 then
            trouble.close()
          end
        end
      end)
    end
    return {}
  end

  if opts.adapters then
    local adapters = {}
    for name, config in pairs(opts.adapters or {}) do
      if type(name) == 'number' then
        if type(config) == 'string' then
          config = require(config)
        end
        adapters[#adapters + 1] = config
      elseif config ~= false then
        local adapter = require(name)
        if type(config) == 'function' then
          adapter = config(adapter)
        elseif type(config) == 'table' and not vim.tbl_isempty(config) then
          local meta = getmetatable(adapter)
          if adapter.setup then
            adapter.setup(config)
          elseif adapter.adapter then
            adapter.adapter(config)
            adapter = adapter.adapter
          elseif meta and meta.__call then
            adapter = adapter(config)
          else
            error('Adapter ' .. name .. ' does not support setup')
          end
        end
        adapters[#adapters + 1] = adapter
      end
    end
    -- Neotest uses the first adapter whose is_test_file matches, and jest's
    -- matches any *.test.* file, so it has to be the last resort.
    table.sort(adapters, function(a, b)
      return b.name == 'neotest-jest' and a.name ~= 'neotest-jest'
    end)

    opts.adapters = adapters
  end
  require('neotest').setup(opts)
end

---@param keys table[] lazy-style key specs; each callback sets neotest up first
local function set_keys(keys)
  for _, key in ipairs(keys) do
    local rhs = key[2]
    vim.keymap.set(key.mode or 'n', key[1], function()
      setup_neotest()
      rhs()
    end, { desc = key.desc })
  end
end

require('which-key').add({ { '<leader>t', group = 'test' } })
--stylua: ignore start
set_keys({
  {
    '<leader>tt',
    function()
      require('neotest').run.run(vim.fn.expand('%'))
    end,
    desc = 'Run File (Neotest)',
  },
  {
    '<leader>tT',
    function()
      require('neotest').run.run(vim.uv.cwd())
    end,
    desc = 'Run All Test Files (Neotest)',
  },
  {
    '<leader>tr',
    function()
      require('neotest').run.run()
    end,
    desc = 'Run Nearest (Neotest)',
  },
  {
    '<leader>tl',
    function()
      require('neotest').run.run_last()
    end,
    desc = 'Run Last (Neotest)',
  },
  {
    '<leader>ts',
    function()
      require('neotest').summary.toggle()
    end,
    desc = 'Toggle Summary (Neotest)',
  },
  {
    '<leader>to',
    function()
      require('neotest').output.open({ enter = true, auto_close = true })
    end,
    desc = 'Show Output (Neotest)',
  },
  {
    '<leader>tO',
    function()
      require('neotest').output_panel.toggle()
    end,
    desc = 'Toggle Output Panel (Neotest)',
  },
  {
    '<leader>tS',
    function()
      require('neotest').run.stop()
    end,
    desc = 'Stop (Neotest)',
  },
  {
    '<leader>tw',
    function()
      require('neotest').watch.toggle(vim.fn.expand('%'))
    end,
    desc = 'Toggle Watch (Neotest)',
  },
  {
    '<leader>td',
    function()
      require('miszo.plugins.debug').setup()
      require('neotest').run.run({ strategy = 'dap' })
    end,
    desc = 'Debug Nearest',
  },
})
--stylua: ignore end

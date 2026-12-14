-- Neotest adapter for mini.test (nvim-mini/mini.nvim) projects. A project qualifies when it has
--   tests/minimal_init.lua that sets up mini.test: tests run in `nvim -u tests/minimal_init.lua`
--   tests/minit.lua (lazy.nvim's minit): tests run in `nvim -l tests/minit.lua --minitest`
-- Test files are tests/**/test_*.lua (mini.test's default) and tests/**/*_spec.lua (lazy's minit).
-- Positions come from MiniTest.new_set() sets (T['group']['case'] = function() end) and from
-- busted-style describe/it blocks, which mini.test runs through its busted emulation.
-- runner.lua is loaded into the test Neovim and writes the results that results() reads.

local lib = require('neotest.lib')
local nio = require('nio')
local Tree = require('neotest.types').Tree

local runner_path = vim.fs.joinpath(vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2)), 'runner.lua')
local load_runner = 'luafile ' .. vim.fn.fnameescape(runner_path)

---@class miszo.MiniTestProject
---@field root string
---@field kind 'init'|'minit'
---@field init string path of tests/minimal_init.lua or tests/minit.lua

-- Project root -> project, or false when the root has an init file that is not for mini.test.
---@type table<string, miszo.MiniTestProject|false>
local projects = {}

---@param path string
---@return boolean
local function sets_up_mini_test(path)
  local file = io.open(path, 'r')
  if not file then
    return false
  end
  local content = file:read('*a')
  file:close()
  return content:find('mini.test', 1, true) ~= nil or content:find('MiniTest', 1, true) ~= nil
end

-- Called from is_test_file, which neotest runs in a fast event context: no vim.fn here.
---@param path string
---@return miszo.MiniTestProject?
local function find_project(path)
  local marker = Miszo.util.root.find_marker(path, { 'tests/minimal_init.lua', 'tests/minit.lua' })
  if not marker then
    return nil
  end
  local root = vim.fs.dirname(vim.fs.dirname(marker))
  if projects[root] == nil then
    local init = vim.fs.joinpath(root, 'tests', 'minimal_init.lua')
    local minit = vim.fs.joinpath(root, 'tests', 'minit.lua')
    if sets_up_mini_test(init) then
      projects[root] = { root = root, kind = 'init', init = init }
    elseif vim.uv.fs_stat(minit) then
      projects[root] = { root = root, kind = 'minit', init = minit }
    else
      projects[root] = false
    end
  end
  return projects[root] or nil
end

---@param source string
---@param path string
---@return {type: 'namespace'|'test', names: string[], range: integer[]}[]
local function collect_positions(source, path)
  local parser = vim.treesitter.get_string_parser(source, 'lua')
  local root = parser:parse()[1]:root()
  local entries = {}
  local sets = {} ---@type table<string, true> variables that hold a MiniTest.new_set()

  ---@param node TSNode
  local function text(node)
    return vim.treesitter.get_node_text(node, source)
  end

  ---@param node TSNode?
  ---@return string?
  local function string_value(node)
    if node and node:type() == 'string' then
      local content = node:field('content')[1]
      return content and text(content) or ''
    end
  end

  ---@param node TSNode
  local function is_new_set(node)
    local name = node:type() == 'function_call' and node:field('name')[1]
    return name and text(name):match('new_set$') ~= nil
  end

  -- T['a']['b'] -> 'T', { 'a', 'b' }
  ---@param node TSNode
  ---@return string?, string[]?
  local function index_chain(node)
    local keys = {}
    while node:type() == 'bracket_index_expression' do
      local key = string_value(node:field('field')[1])
      if not key then
        return nil
      end
      table.insert(keys, 1, key)
      node = node:field('table')[1]
    end
    if node:type() == 'identifier' then
      return text(node), keys
    end
  end

  ---@param type 'namespace'|'test'
  ---@param names string[]
  ---@param node TSNode
  local function add(type, names, node)
    local start_row, start_col, end_row, end_col = node:range()
    entries[#entries + 1] = { type = type, names = names, range = { start_row, start_col, end_row, end_col } }
  end

  ---@param node TSNode
  local function visit_assignment(node)
    local variable = node:named_child(0) and node:named_child(0):named_child(0)
    local value = node:named_child(1) and node:named_child(1):named_child(0)
    if not variable or not value then
      return
    end
    if variable:type() == 'identifier' and is_new_set(value) then
      sets[text(variable)] = true
    elseif variable:type() == 'bracket_index_expression' then
      local base, keys = index_chain(variable)
      if base and sets[base] then
        if is_new_set(value) then
          add('namespace', keys, node)
        elseif value:type() == 'function_definition' then
          add('test', keys, node)
        end
      end
    end
  end

  ---@param node TSNode
  ---@param prefix string[] names of the enclosing describe blocks
  local function visit(node, prefix)
    local node_type = node:type()
    if node_type == 'assignment_statement' then
      visit_assignment(node)
    elseif node_type == 'function_call' then
      local name = node:field('name')[1]
      local fn = name and name:type() == 'identifier' and text(name)
      if fn == 'describe' or fn == 'it' then
        local args = node:field('arguments')[1]
        local title = args and string_value(args:named_child(0))
        if title then
          local names = vim.list_extend(vim.list_slice(prefix), { title })
          add(fn == 'describe' and 'namespace' or 'test', names, node)
          prefix = names
        end
      end
    end
    for child in node:iter_children() do
      if child:named() then
        visit(child, prefix)
      end
    end
  end

  visit(root, {})
  return entries
end

---@param path string
---@param source string
---@return neotest.Tree
local function build_tree(path, source)
  local line_count = select(2, source:gsub('\n', '\n'))
  local file = { type = 'file', path = path, name = vim.fs.basename(path), id = path, range = { 0, 0, line_count, 0 } }
  local lists = { [path] = { file } } ---@type table<string, table[]> position id -> nested list for Tree.from_list

  for _, entry in ipairs(collect_positions(source, path)) do
    local parent_id = path
    for depth, name in ipairs(entry.names) do
      local id = parent_id .. '::' .. name
      local is_entry = depth == #entry.names
      if not lists[id] then
        local position = {
          type = is_entry and entry.type or 'namespace',
          path = path,
          name = name,
          id = id,
          range = vim.list_slice(entry.range),
        }
        lists[id] = { position }
        table.insert(lists[parent_id], lists[id])
      end
      parent_id = id
    end
  end

  -- A set's tests are assigned after the set, outside its range. Widen each namespace to cover its
  -- children so neotest finds the nearest position by range.
  ---@param list table[]
  local function widen(list)
    local range = list[1].range
    for i = 2, #list do
      local child = widen(list[i])
      range[1], range[3] = math.min(range[1], child[1]), math.max(range[3], child[3])
    end
    return range
  end
  for i = 2, #lists[path] do
    widen(lists[path][i])
  end

  return Tree.from_list(lists[path], function(position)
    return position.id
  end)
end

---@param message string
local function strip_ansi(message)
  return (message:gsub('\27%[[%d;]*m', ''))
end

---@param fail string
---@param path string
---@return neotest.Error
local function to_error(fail, path)
  local message = strip_ansi(fail)
  local line = message:match(vim.pesc(vim.fs.basename(path)) .. ':(%d+)')
  return {
    message = vim.trim(message:match('^(.-)\n%s*Traceback:') or message),
    line = line and tonumber(line) - 1 or nil,
  }
end

---@class miszo.MiniTestAdapter: neotest.Adapter
local M = { name = 'neotest-mini-test' }

function M.root(dir)
  local project = find_project(dir)
  return project and project.root
end

function M.filter_dir(_, rel_path)
  return rel_path == 'tests' or vim.startswith(rel_path, 'tests/')
end

function M.is_test_file(file_path)
  if not file_path then
    return false
  end
  local name = vim.fs.basename(file_path)
  if not (name:match('^test_.+%.lua$') or name:match('.+_spec%.lua$')) then
    return false
  end
  local project = find_project(file_path)
  local real_path = vim.uv.fs_realpath(file_path) or file_path
  return project ~= nil and vim.startswith(real_path, project.root .. '/tests/')
end

function M.discover_positions(path)
  local source = lib.files.read(path)
  nio.scheduler() -- leave the fast event context before using treesitter
  return build_tree(path, source)
end

---@param args neotest.RunArgs
---@return neotest.RunSpec?
function M.build_spec(args)
  local tree = args.tree
  local position = tree:data()
  local project = find_project(position.path)
  if not project then
    return nil
  end

  local files, filter = {}, {}
  if position.type == 'dir' then
    for _, node in tree:iter_nodes() do
      if node:data().type == 'file' then
        files[#files + 1] = node:data().path
      end
    end
    if #files == 0 then
      return nil
    end
  else
    files = { position.path }
    if position.type ~= 'file' then
      filter = { position.name }
      for parent in tree:iter_parents() do
        if parent:data().type ~= 'namespace' then
          break
        end
        table.insert(filter, 1, parent:data().name)
      end
    end
  end

  local results_path = nio.fn.tempname()
  local nvim = vim.uv.exepath()
  local command
  if project.kind == 'minit' then
    -- --offline: skip lazy.nvim's plugin update on every run; missing plugins still install.
    command = { nvim, '--cmd', load_runner, '-l', project.init, '--minitest', '--offline' }
  else
    -- stylua: ignore
    command = {
      nvim, '--headless', '--noplugin', '-i', 'NONE', '-n',
      '--cmd', load_runner,
      '-u', project.init,
      '-c', 'lua neotest_mini_test_run()',
    }
  end

  return {
    command = command,
    cwd = project.root,
    env = {
      NEOTEST_MINI_TEST_RESULTS = results_path,
      NEOTEST_MINI_TEST_FILES = vim.json.encode(files),
      NEOTEST_MINI_TEST_FILTER = vim.json.encode(filter),
    },
    context = { results_path = results_path, position_id = position.id },
  }
end

---@param spec neotest.RunSpec
---@param result neotest.StrategyResult
---@return table<string, neotest.Result>
function M.results(spec, result)
  local position_id = spec.context.position_id
  local ok, data = pcall(function()
    return vim.json.decode(lib.files.read(spec.context.results_path))
  end)
  if not ok or type(data) ~= 'table' then
    return {
      [position_id] = { status = 'failed', short = 'mini.test wrote no results', output = result.output },
    }
  end

  local results = {} ---@type table<string, neotest.Result>
  local any_failed, any_run = false, false

  ---@param id string
  ---@param failed boolean
  local function mark(id, failed)
    local entry = results[id]
    if not entry then
      entry = { status = 'passed', output = result.output }
      results[id] = entry
    end
    if failed then
      entry.status = 'failed'
    end
    return entry
  end

  for _, case in ipairs(data.cases or {}) do
    if case.state then
      any_run = true
      local failed = vim.startswith(case.state, 'Fail')
      any_failed = any_failed or failed
      local path = case.desc[1]
      -- Parametrized cases share one id; any failing parameter fails it.
      local entry = mark(table.concat(case.desc, '::'), failed)
      local messages = vim.tbl_map(strip_ansi, vim.list_extend(vim.list_slice(case.fails), case.notes))
      if #messages > 0 then
        entry.short = vim.trim((entry.short or '') .. '\n' .. table.concat(messages, '\n'))
        if failed then
          entry.errors = entry.errors or {}
          for _, fail in ipairs(case.fails) do
            entry.errors[#entry.errors + 1] = to_error(fail, path)
          end
        end
      end
      for depth = #case.desc - 1, 1, -1 do
        mark(table.concat(case.desc, '::', 1, depth), failed)
      end
    end
  end

  if data.error then
    results[position_id] = { status = 'failed', short = strip_ansi(data.error), output = result.output }
  elseif not results[position_id] then
    results[position_id] = {
      status = (any_failed or not any_run) and 'failed' or 'passed',
      short = not any_run and 'mini.test ran no cases' or nil,
      output = result.output,
    }
  end
  return results
end

return M

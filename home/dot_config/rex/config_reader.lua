-- Reads the sesh and workmux configuration files with yq and turns them into
-- session layouts for sessions.lua. The files are read as they are, never written.
--
-- A layout is { label, cwd, windows = { { label?, panes = { { command?, split?, focus? } } } } }.
-- split is 'right' or 'down' and splits the previous pane, as tmux and workmux do.
local util = require('util')

local M = {}

M.SESH_FILE = util.expand_home('~/.config/sesh/sesh.toml')
M.WORKMUX_FILE = util.expand_home('~/.config/workmux/config.yaml')

-- Parses a TOML or YAML file into a Lua table.
function M.read(path, format)
  local f = io.open(path, 'r')
  if not f then
    return nil
  end
  f:close()
  local argv = { 'yq', '-o', 'json', '.', path }
  if format then
    argv = { 'yq', '-p', format, '-o', 'json', '.', path }
  end
  local data, err = rex.json.decode(util.run(argv))
  if data == nil then
    error(path .. ': ' .. tostring(err), 0)
  end
  return data
end

local function trim(s)
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function split_commands(s)
  local parts = {}
  for part in (s .. '&&'):gmatch('(.-)&&') do
    part = trim(part)
    if part ~= '' then
      parts[#parts + 1] = part
    end
  end
  return parts
end

-- sesh startup_command: "tmux rename-window <name> && <command>". Returns the
-- window label and the command; any other tmux command is an error.
local function sesh_startup(command, where)
  local label, rest = nil, {}
  for _, part in ipairs(split_commands(command)) do
    local name = part:match('^tmux%s+rename%-window%s+(%S+)$')
    if name then
      label = name
    elseif part:match('^tmux%s') then
      error(where .. ': unsupported tmux command in startup_command: ' .. part, 0)
    else
      rest[#rest + 1] = part
    end
  end
  return label, (#rest > 0) and table.concat(rest, ' && ') or nil
end

-- sesh window startup_script: "tmux split-window -h|-v [-t :<window>] [-c <dir>]" parts,
-- each splitting the pane created last. -c sets the new pane's directory.
local function sesh_window_panes(window, where)
  local panes = { {} }
  for _, part in ipairs(split_commands(window.startup_script or '')) do
    local words = {}
    for w in part:gmatch('%S+') do
      words[#words + 1] = w
    end
    local pane, ok = {}, words[1] == 'tmux' and words[2] == 'split-window'
    local i = 3
    while ok and i <= #words do
      local w = words[i]
      if w == '-h' or w == '-v' then
        pane.split = w == '-h' and 'right' or 'down'
      elseif w == '-t' and words[i + 1] then
        i = i + 1
      elseif w == '-c' and words[i + 1] then
        pane.cwd = util.expand_home(words[i + 1])
        i = i + 1
      else
        ok = false
      end
      i = i + 1
    end
    if not ok or not pane.split then
      error(where .. ': unsupported command in window "' .. window.name .. '" startup_script: ' .. part, 0)
    end
    panes[#panes + 1] = pane
  end
  return panes
end

-- Every [[session]] of sesh.toml as a layout, in file order.
function M.sesh_sessions(path)
  path = path or M.SESH_FILE
  local data = M.read(path, 'toml')
  if not data then
    return {}
  end
  local windows = {}
  for _, w in ipairs(data.window or {}) do
    windows[w.name] = w
  end
  local layouts = {}
  for _, s in ipairs(data.session or {}) do
    local where = path .. ' [session ' .. tostring(s.name) .. ']'
    if type(s.name) ~= 'string' or type(s.path) ~= 'string' then
      error(where .. ': name and path are required', 0)
    end
    local label, command = nil, nil
    if s.startup_command then
      label, command = sesh_startup(s.startup_command, where)
    end
    local layout = {
      label = s.name,
      cwd = util.expand_home(s.path),
      windows = { { label = label, panes = { { command = command, focus = true } } } },
    }
    for _, name in ipairs(s.windows or {}) do
      local w = windows[name]
      if not w then
        error(where .. ': window "' .. name .. '" is not defined', 0)
      end
      layout.windows[#layout.windows + 1] = { label = w.name, panes = sesh_window_panes(w, where) }
    end
    layouts[#layouts + 1] = layout
  end
  return layouts
end

-- workmux global settings used for naming.
function M.workmux_config(path)
  path = path or M.WORKMUX_FILE
  local data = M.read(path) or {}
  return {
    window_prefix = data.window_prefix or 'wm-',
    worktree_dir = data.worktree_dir or '../{project}__worktrees',
    worktree_naming = data.worktree_naming or 'full',
  }
end

local SPLITS = { horizontal = 'right', vertical = 'down' }

-- A workmux profile (.workmux.yaml or .workmux.dependencies.yaml) as a table, with
-- its windows translated to layout windows.
function M.workmux_profile(path)
  local data = M.read(path)
  if not data then
    error(path .. ': file not found', 0)
  end
  local windows = {}
  for i, w in ipairs(data.windows or { { panes = data.panes or { {} } } }) do
    local panes = {}
    for j, p in ipairs(w.panes or { {} }) do
      if p.split and not SPLITS[p.split] then
        error(path .. ': windows[' .. i .. '].panes[' .. j .. '].split must be horizontal or vertical', 0)
      end
      panes[#panes + 1] = { command = p.command, split = p.split and SPLITS[p.split], focus = p.focus == true }
    end
    windows[#windows + 1] = { label = w.name, panes = panes }
  end
  local files = data.files or {}
  return {
    main_branch = data.main_branch,
    base_branch = data.base_branch,
    copy = files.copy or {},
    symlink = files.symlink or {},
    post_create = data.post_create or {},
    windows = windows,
  }
end

return M

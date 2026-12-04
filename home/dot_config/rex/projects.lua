-- Project picker replacing tv sesh and sesh last: sesh.toml sessions, open Rex
-- sessions and zoxide directories. Opening one selects its session, creating it
-- from sesh.toml (or as a plain shell for a directory) when it is not open.
local util = require('util')
local reader = require('config_reader')
local sessions = require('sessions')
local prefix = util.prefix

local M = {}

local function basename(path)
  return path:match('([^/]+)/*$') or path
end

-- zoxide's directories, most frecent first; empty when zoxide is missing.
local function zoxide_dirs()
  local r = util.exec({ 'zoxide', 'query', '-l' })
  local dirs = {}
  if r and r.ok then
    for dir in r.stdout:gmatch('[^\n]+') do
      dirs[#dirs + 1] = dir
    end
  end
  return dirs
end

-- Every project as { id, kind, label, layout?, session_id?, path? }, in picker order:
-- sesh sessions, then other open sessions, then zoxide directories not already listed.
function M.projects()
  local open = {}
  local list = rex.call('session.list') or {}
  for _, s in ipairs(list.sessions or {}) do
    open[s.label] = s.session_id
  end
  local items, seen_labels, seen_paths = {}, {}, {}
  for _, layout in ipairs(reader.sesh_sessions()) do
    items[#items + 1] =
      { id = 'sesh:' .. layout.label, kind = 'sesh', label = layout.label, layout = layout, path = layout.cwd }
    seen_labels[layout.label] = true
    seen_paths[layout.cwd] = true
  end
  for _, s in ipairs(list.sessions or {}) do
    if not seen_labels[s.label] then
      items[#items + 1] =
        { id = 'session:' .. s.session_id, kind = 'session', label = s.label, session_id = s.session_id }
      seen_labels[s.label] = true
    end
  end
  for _, dir in ipairs(zoxide_dirs()) do
    if not seen_paths[dir] then
      items[#items + 1] = { id = 'dir:' .. dir, kind = 'dir', label = basename(dir), path = dir }
      seen_paths[dir] = true
    end
  end
  for _, item in ipairs(items) do
    item.open = open[item.label] ~= nil
  end
  return items
end

-- Layout for a project item: its sesh layout, or one shell window in the directory.
local function layout_for(item)
  if item.layout then
    return item.layout
  end
  return { label = item.label, cwd = item.path, windows = { { panes = { { focus = true } } } } }
end

-- Opens a project item; returns its session ID and whether it was created.
function M.open(item, opts)
  if item.kind == 'session' then
    if not (opts and opts.select == false) then
      sessions.select(item.session_id)
    end
    return item.session_id, false
  end
  return sessions.open(layout_for(item), opts)
end

-- The project whose label or directory is name.
function M.find(name)
  for _, item in ipairs(M.projects()) do
    if item.label == name or item.path == util.expand_home(name) then
      return item
    end
  end
end

rex.action({
  name = 'project_open',
  title = 'Open Project…',
  category = 'Projects',
  keywords = 'project session sesh zoxide open switch',
  args = { name = 'string?' },
  run = function(ctx, args)
    if args.name then
      local item = M.find(args.name)
      if not item then
        error('no project named ' .. args.name, 0)
      end
      M.open(item)
      return
    end
    local projects, by_id, picks = M.projects(), {}, {}
    for _, item in ipairs(projects) do
      by_id[item.id] = item
      picks[#picks + 1] = {
        id = item.id,
        title = item.label,
        subtitle = item.path and util.tilde(item.path) or nil,
        detail = item.open and 'open' or (item.kind == 'dir' and 'zoxide' or nil),
        icon = item.kind == 'dir' and 'folder' or (item.kind == 'session' and 'terminal' or 'star'),
      }
    end
    local id = util.ask(rex.ui.pick, { title = 'Open project', placeholder = 'Filter projects', items = picks })
    if id then
      M.open(by_id[id])
    end
  end,
})

rex.action({
  name = 'project_last',
  title = 'Last Session',
  category = 'Projects',
  keywords = 'previous last session sesh toggle',
  run = function(ctx, args)
    local id = sessions.previous(ctx.session_id)
    if not id then
      error('no earlier session in the focus history', 0)
    end
    sessions.select(id)
  end,
})

-- pickers.conf:2 bind T display-popup tv sesh
rex.bind(prefix('shift+t'), 'project_open')
-- pickers.conf:31 bind L run-shell "sesh last"
rex.bind(prefix('shift+l'), 'project_last')

return M

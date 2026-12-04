-- Finds, creates and selects Rex sessions from layout tables (see config_reader.lua).
local util = require('util')

local M = {}

-- Label of a session, or nil.
function M.label(session_id)
  local list = rex.call('session.list') or {}
  for _, s in ipairs(list.sessions or {}) do
    if s.session_id == session_id then
      return s.label
    end
  end
end

-- Session ID of the session labelled label, or nil.
function M.find(label)
  local list, err = rex.call('session.list')
  if list == nil then
    error(err, 0)
  end
  for _, s in ipairs(list.sessions or {}) do
    if s.label == label then
      return s.session_id
    end
  end
end

-- One terminal pane. A command is typed into an interactive shell, as tmux and
-- workmux run pane commands, so the shell's full setup applies and the shell stays
-- when the command exits.
local function pane_block(pane, cwd)
  local options = { cwd = pane.cwd or cwd }
  if pane.command and pane.command ~= '' then
    options.initial_input = pane.command .. '\r'
  end
  return rex.layout.block({ flavor = util.SHELL, options = options })
end

-- Builds a window layout. Each split divides the pane created last, so block IDs
-- come back in pane order. Returns the layout and the index of the focused pane.
function M.window_layout(window, cwd)
  local root, focus = nil, nil
  ---@type { node: table, parent: table? }
  local last = { node = {} }
  for i, pane in ipairs(window.panes) do
    local node = pane_block(pane, cwd)
    if pane.focus then
      focus = i
    end
    if root == nil then
      root = node
      last = { node = node }
    else
      local split = (pane.split == 'down') and rex.layout.vertical(0.5, last.node, node)
        or rex.layout.horizontal(0.5, last.node, node)
      if last.parent then
        last.parent.split.after = split
      else
        root = split
      end
      last = { node = node, parent = split }
    end
  end
  return root, focus
end

-- Creates the session described by layout and returns its ID and the block to focus.
function M.create(layout)
  local windows, focus_at = {}, nil
  for wi, window in ipairs(layout.windows) do
    local node, focus = M.window_layout(window, layout.cwd)
    windows[#windows + 1] = { layout = node, window_label = window.label }
    if focus and not focus_at then
      focus_at = { window = wi, pane = focus }
    end
  end
  local created, err = rex.call('session.create', { label = layout.label, initial_windows = windows })
  if created == nil then
    error(err, 0)
  end
  local target = focus_at or { window = 1, pane = 1 }
  local w = created.initial_windows and created.initial_windows[target.window]
  local block = w and w.block_ids and w.block_ids[target.pane]
  if block then
    -- Focusing a block needs the connection attached to that session.
    local _, attach_err = rex.call('session.attach', { session_id = created.session_id })
    if attach_err == nil then
      local _, focus_err = rex.call('session.focus_block', { session_id = created.session_id, block_id = block })
      rex.call('session.detach', { session_id = created.session_id })
      if focus_err ~= nil then
        error(focus_err, 0)
      end
    end
  end
  return created.session_id, block
end

-- Closes a session and every block in it; the app can bring it back for about a
-- minute (undo). Destroying another session needs the connection attached to it.
function M.destroy(session_id)
  local _, attach_err = rex.call('session.attach', { session_id = session_id })
  if attach_err ~= nil then
    return nil, attach_err
  end
  local _, err = rex.call('session.destroy', { session_id = session_id, undoable = true })
  if err ~= nil then
    rex.call('session.detach', { session_id = session_id })
    return nil, err
  end
  return true
end

-- Shows the session in the app that ran the action. The switch runs after the action
-- returns; from a shell it needs Remote Control, so shell callers pass select = false.
function M.select(session_id)
  rex.client.queue('session.select', { session_id = session_id })
end

-- Selects the session labelled layout.label, creating it first if needed.
-- Returns the session ID and whether it was created.
function M.open(layout, opts)
  opts = opts or {}
  local id = M.find(layout.label)
  local created = false
  if not id then
    id = M.create(layout)
    created = true
  end
  if opts.select ~= false then
    M.select(id)
  end
  return id, created
end

-- Moves focus back to the last block focused in another session, from the focus
-- history, and returns that session's ID, or nil when there is none.
function M.previous(current_session_id)
  local r, err = rex.call('focus_history.reverse', { not_session_id = current_session_id })
  if r == nil then
    error(err, 0)
  end
  return r.reversed and r.session_id or nil
end

-- Adds the layout's windows to an existing session (the action's own session when
-- session_id is nil), then focuses the pane marked focus. Returns the focused block.
function M.add_windows(windows, cwd, session_id)
  local focus_block = nil
  for _, window in ipairs(windows) do
    local node, focus = M.window_layout(window, cwd)
    local created, err = rex.session.new_window({
      session_id = session_id,
      layout = node,
      window_label = window.label,
      focus = false,
    })
    if created == nil then
      error(err, 0)
    end
    if focus and not focus_block then
      focus_block = created.block_ids[focus]
    end
  end
  if focus_block then
    local _, err = rex.session.focus_block({ session_id = session_id, block_id = focus_block })
    if err ~= nil then
      error(err, 0)
    end
  end
  return focus_block
end

return M

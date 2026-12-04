-- Worktree tasks replacing workmux add/open: creates git worktrees from the
-- .workmux.yaml profiles of a repository and opens one Rex session per worktree,
-- named and laid out the way workmux does.
local util = require('util')
local reader = require('config_reader')
local sessions = require('sessions')
local prefix = util.prefix

local M = {}

local PROFILES = { regular = '.workmux.yaml', dependencies = '.workmux.dependencies.yaml' }

-- Conditions that need no fix, such as running outside a git repository, are
-- returned as nil and a message, and the actions show that message. (Prompts must
-- run in the action body itself, so this avoids pcall.)

local function trim(s)
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function basename(path)
  return path:match('([^/]+)/*$') or path
end

local function dirname(path)
  return path:match('^(.*)/[^/]+/*$') or '/'
end

local function exists(path)
  local f = io.open(path, 'r')
  if f then
    f:close()
    return true
  end
  return false
end

-- Single-quotes s for sh.
local function q(s)
  return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

-- Resolves a workmux path setting against the main checkout.
local function resolve(path, main)
  local project = basename(main)
  path = path:gsub('{project}', project)
  if path:sub(1, 1) ~= '/' and path:sub(1, 1) ~= '~' then
    local base = main
    while path:sub(1, 3) == '../' do
      base = dirname(base)
      path = path:sub(4)
    end
    path = base .. '/' .. path
  end
  return util.expand_home(path)
end

-- workmux's worktree name for a branch (worktree_naming: full or basename).
function M.worktree_name(branch, naming)
  local name = naming == 'basename' and (branch:match('([^/]+)$') or branch) or branch
  return (name:lower():gsub('[^%w%._%-]', '-'))
end

-- Main checkout of the repository that holds dir, or nil when dir is not in one.
function M.main_checkout(dir)
  if not dir then
    return nil
  end
  local ok, common = util.git({ 'rev-parse', '--path-format=absolute', '--git-common-dir' }, dir)
  if not ok or common == '' then
    return nil
  end
  return (common:gsub('/%.git$', ''))
end

-- Worktrees of a repository other than the main checkout: { branch, path }.
function M.worktrees(main)
  local ok, out = util.git({ 'worktree', 'list', '--porcelain' }, main)
  if not ok then
    return {}
  end
  local list, current = {}, nil
  -- util.git trims the output; the blank line after each entry ends it.
  for line in (out .. '\n\n'):gmatch('([^\n]*)\n') do
    local path = line:match('^worktree (.+)$')
    if path then
      current = { path = path }
    elseif current and line:match('^branch refs/heads/') then
      current.branch = line:match('^branch refs/heads/(.+)$')
    elseif line == '' and current then
      if current.path ~= main and current.branch then
        list[#list + 1] = current
      end
      current = nil
    end
  end
  return list
end

-- Session label, worktree path and layout windows for a branch of a repository.
function M.target(main, branch, profile_name)
  local config = reader.workmux_config()
  local name = M.worktree_name(branch, config.worktree_naming)
  local profile_path = main .. '/' .. PROFILES[profile_name or 'regular']
  if not exists(profile_path) then
    return nil, 'No ' .. PROFILES[profile_name or 'regular'] .. ' in ' .. basename(main)
  end
  local profile = reader.workmux_profile(profile_path)
  return {
    label = config.window_prefix:gsub('{project}', basename(main)) .. name,
    path = resolve(config.worktree_dir, main) .. '/' .. name,
    profile = profile,
    profile_path = profile_path,
  }
end

-- Opens the session of an existing worktree, creating it with the profile's layout.
function M.open(main, wt, opts)
  local t, msg = M.target(main, wt.branch, opts and opts.profile)
  if not t then
    return nil, msg
  end
  return sessions.open({ label = t.label, cwd = wt.path, windows = t.profile.windows }, opts)
end

-- Branches that already have a worktree, as pick items. Picking one opens it; a
-- typed name creates a new worktree.
local function branch_items(main)
  local items = {}
  for _, wt in ipairs(M.worktrees(main)) do
    items[#items + 1] = { id = wt.branch, subtitle = util.tilde(wt.path), icon = 'branch' }
  end
  return items
end

-- The shell script the setup tab runs: fetch, worktree add, files, hooks, then the
-- callback that builds the windows and closes the tab. Values are quoted for sh.
local function setup_script(main, branch, t)
  local base = t.profile.base_branch or 'HEAD'
  local lines = {
    'set -e',
    'main=' .. q(main),
    'wt=' .. q(t.path),
    'branch=' .. q(branch),
    'cd "$main"',
    'echo "[worktree] $branch -> $wt"',
    'if [ -n "$(git remote)" ]; then git fetch --prune; fi',
    'if git show-ref --verify --quiet "refs/heads/$branch"; then',
    '  git worktree add "$wt" "$branch"',
    'elif git show-ref --verify --quiet "refs/remotes/origin/$branch"; then',
    '  git worktree add --track -b "$branch" "$wt" "origin/$branch"',
    'else',
    '  git worktree add -b "$branch" "$wt" ' .. q(base),
    'fi',
  }
  for _, pattern in ipairs(t.profile.copy) do
    lines[#lines + 1] = 'for f in ' .. pattern:gsub('[^%w%._%-%*%?/%[%]]', '\\%0') .. '; do'
    lines[#lines + 1] =
      '  [ -e "$f" ] || continue; mkdir -p "$wt/$(dirname "$f")"; cp -R "$f" "$wt/$f"; echo "copied $f"'
    lines[#lines + 1] = 'done'
  end
  for _, path in ipairs(t.profile.symlink) do
    lines[#lines + 1] = 'f=' .. q(path)
    lines[#lines + 1] =
      'if [ -e "$main/$f" ] && [ ! -e "$wt/$f" ]; then mkdir -p "$wt/$(dirname "$f")"; ln -s "$main/$f" "$wt/$f"; echo "linked $f"; fi'
  end
  lines[#lines + 1] = 'cd "$wt"'
  for i, snippet in ipairs(t.profile.post_create) do
    lines[#lines + 1] = 'echo "[worktree] post_create ' .. i .. '"'
    lines[#lines + 1] = 'sh -c ' .. q(snippet)
  end
  local request = rex.json.encode({ main = main, branch = branch, profile_path = t.profile_path })
  lines[#lines + 1] = 'rex=' .. '"${REX_BIN_DIR:+$REX_BIN_DIR/}rex"'
  lines[#lines + 1] = '"$rex" do worktree_ready --args '
    .. q(request)
    .. ' || { echo "[worktree] could not open the windows"; exit 1; }'
  lines[#lines + 1] = 'echo "[worktree] ready"'
  lines[#lines + 1] = 'exec "$rex" block close -s "$REX_BLOCK" "$REX_BLOCK"'
  return table.concat(lines, '\n') .. '\n'
end

-- Creates a worktree for branch in the repository of dir and opens its session.
function M.new(dir, branch, profile_name, opts)
  opts = opts or {}
  local main = M.main_checkout(dir)
  if not main then
    return nil, util.tilde(dir) .. ' is not in a git repository'
  end
  if not util.git({ 'check-ref-format', '--branch', branch }, main) then
    return nil, 'Not a valid branch name: ' .. branch
  end
  for _, wt in ipairs(M.worktrees(main)) do
    if wt.branch == branch then
      local id, msg = M.open(main, wt, { select = opts.select, profile = profile_name })
      if not id then
        return nil, msg
      end
      return id, false
    end
  end
  local t, msg = M.target(main, branch, profile_name)
  if not t then
    return nil, msg
  end
  -- A session without a worktree yet is still running its setup tab: show it.
  local existing = sessions.find(t.label)
  if existing then
    if opts.select ~= false then
      sessions.select(existing)
    end
    return existing, false
  end
  local script = (os.getenv('TMPDIR') or '/tmp') .. '/rex-worktree-' .. t.label .. '.sh'
  local f = assert(io.open(script, 'w'))
  f:write(setup_script(main, branch, t))
  f:close()
  local id = sessions.create({
    label = t.label,
    cwd = main,
    windows = { { label = 'setup', panes = { { command = 'sh ' .. q(script), focus = true } } } },
  })
  if opts.select ~= false then
    sessions.select(id)
  end
  return id, true
end

-- Called by the setup script once the worktree is ready: adds the profile's windows
-- to the session the script runs in.
rex.action({
  name = 'worktree_ready',
  title = 'Worktree Ready (internal)',
  category = 'Worktrees',
  args = { main = 'string', branch = 'string', profile_path = 'string' },
  run = function(ctx, args)
    local profile = reader.workmux_profile(args.profile_path)
    local path = nil
    for _, wt in ipairs(M.worktrees(args.main)) do
      if wt.branch == args.branch then
        path = wt.path
      end
    end
    if not path then
      error('no worktree for ' .. args.branch, 0)
    end
    sessions.add_windows(profile.windows, path)
  end,
})

local function new_action(name, title, profile_name)
  rex.action({
    name = name,
    title = title,
    category = 'Worktrees',
    keywords = 'worktree branch new create workmux',
    args = { branch = 'string?', cwd = 'string?', select = 'boolean?' },
    run = function(ctx, args)
      local label = (title:gsub('…', ''))
      local dir = args.cwd or util.pane_cwd(ctx.block_id)
      if not dir then
        return util.notify(ctx, label, 'The focused pane has no working directory')
      end
      local main = M.main_checkout(dir)
      if not main then
        return util.notify(ctx, label, util.tilde(dir) .. ' is not in a git repository')
      end
      if not exists(main .. '/' .. PROFILES[profile_name]) then
        return util.notify(ctx, label, 'No ' .. PROFILES[profile_name] .. ' in ' .. basename(main))
      end
      local branch = args.branch
      if not branch then
        local answer = util.ask(rex.ui.pick, {
          title = title,
          placeholder = 'Pick a worktree, or type a new branch name',
          items = branch_items(main),
          allow_other = true,
        })
        branch = type(answer) == 'table' and trim(answer.text) or answer
      end
      if not branch or branch == '' then
        return
      end
      local id, created_or_msg = M.new(dir, branch, profile_name, { select = args.select })
      if not id then
        return util.notify(ctx, label, created_or_msg)
      end
      return { session_id = id, created = created_or_msg, label = sessions.label(id) }
    end,
  })
end

new_action('worktree_new', 'New Worktree…', 'regular')
new_action('worktree_new_dependencies', 'New Worktree (Dependencies)…', 'dependencies')

-- Main checkouts with a .workmux.yaml among the sesh.toml session paths.
function M.projects()
  local mains, seen = {}, {}
  for _, layout in ipairs(reader.sesh_sessions()) do
    if exists(layout.cwd .. '/' .. PROFILES.regular) and not seen[layout.cwd] then
      seen[layout.cwd] = true
      mains[#mains + 1] = layout.cwd
    end
  end
  return mains
end

rex.action({
  name = 'worktree_open',
  title = 'Open or Create Worktree…',
  category = 'Worktrees',
  keywords = 'worktree branch open new create session workmux',
  args = { branch = 'string?', select = 'boolean?' },
  run = function(ctx, args)
    local label = 'Open or Create Worktree'
    local items, by_id = {}, {}
    for _, main in ipairs(M.projects()) do
      for _, wt in ipairs(M.worktrees(main)) do
        local id = wt.path
        by_id[id] = { main = main, wt = wt }
        items[#items + 1] =
          { id = id, title = basename(main) .. '/' .. wt.branch, subtitle = util.tilde(wt.path), icon = 'branch' }
        if args.branch == wt.branch then
          local session_id, msg = M.open(main, wt, { select = args.select })
          if not session_id then
            return util.notify(ctx, label, msg)
          end
          return { session_id = session_id }
        end
      end
    end
    if args.branch then
      return util.notify(ctx, label, 'No worktree for branch ' .. args.branch)
    end
    local answer = util.ask(rex.ui.pick, {
      title = 'Open or create worktree',
      placeholder = 'Pick a worktree, or type a new branch name',
      items = items,
      allow_other = true,
    })
    if answer == nil then
      return
    end
    if type(answer) == 'table' then
      -- A typed name: a new worktree in the focused pane's repository (.workmux.yaml).
      local branch = trim(answer.text)
      if branch == '' then
        return
      end
      local dir = util.pane_cwd(ctx.block_id)
      if not dir then
        return util.notify(ctx, label, 'The focused pane has no working directory')
      end
      local id, created_or_msg = M.new(dir, branch, 'regular', { select = args.select })
      if not id then
        return util.notify(ctx, label, created_or_msg)
      end
      return { session_id = id, created = created_or_msg }
    end
    local session_id, msg = M.open(by_id[answer].main, by_id[answer].wt)
    if not session_id then
      return util.notify(ctx, label, msg)
    end
  end,
})

-- Session label of a branch's worktree, from the workmux naming settings alone.
function M.session_label(main, branch)
  local config = reader.workmux_config()
  return config.window_prefix:gsub('{project}', basename(main)) .. M.worktree_name(branch, config.worktree_naming)
end

-- Base ref branches are merged into: the profile's base_branch, else HEAD.
local function base_ref(main)
  local path = main .. '/' .. PROFILES.regular
  local base = exists(path) and reader.workmux_profile(path).base_branch or nil
  return base or 'HEAD'
end

local REMOVE_CHOICES = {
  { id = 'remove', title = 'Remove worktree, session and local branch', icon = 'gear' },
  { id = 'keep', title = 'Keep it' },
}

rex.action({
  name = 'worktree_remove',
  title = 'Remove Worktree…',
  category = 'Worktrees',
  keywords = 'worktree branch remove delete clean workmux',
  -- branch/main/yes/force/delete_unmerged answer the questions for scripted use.
  args = {
    branch = 'string?',
    main = 'string?',
    yes = 'boolean?',
    force = 'boolean?',
    delete_unmerged = 'boolean?',
  },
  run = function(ctx, args)
    local label = 'Remove Worktree'
    local items, by_id, target = {}, {}, nil
    for _, main in ipairs(args.main and { args.main } or M.projects()) do
      for _, wt in ipairs(M.worktrees(main)) do
        by_id[wt.path] = { main = main, wt = wt }
        items[#items + 1] = {
          id = wt.path,
          title = basename(main) .. '/' .. wt.branch,
          subtitle = util.tilde(wt.path),
          icon = 'branch',
        }
        if args.branch == wt.branch then
          target = by_id[wt.path]
        end
      end
    end
    if args.branch and not target then
      return util.notify(ctx, label, 'No worktree for branch ' .. args.branch)
    end
    if not target then
      if #items == 0 then
        return util.notify(ctx, label, 'No worktrees to remove in the known projects')
      end
      local id = util.ask(rex.ui.pick, { title = 'Remove worktree', placeholder = 'Filter worktrees', items = items })
      if not id then
        return
      end
      target = by_id[id]
    end
    local main, wt = target.main, target.wt
    if wt.path == main then
      return util.notify(ctx, label, 'The main checkout cannot be removed')
    end
    local name = basename(main) .. '/' .. wt.branch
    if not args.yes then
      local choice = util.ask(rex.ui.pick, { title = 'Remove ' .. name .. '?', items = REMOVE_CHOICES })
      if choice ~= 'remove' then
        return
      end
    end

    -- The worktree first: git refuses one with uncommitted changes unless forced.
    local ok, _, msg = util.git({ 'worktree', 'remove', wt.path }, main)
    if not ok then
      local force = args.force
      if force == nil and not args.yes then
        force = util.ask(rex.ui.pick, {
          title = 'Remove ' .. name .. ' anyway?',
          items = {
            { id = 'force', title = 'Remove anyway, discarding uncommitted changes', subtitle = msg, icon = 'gear' },
            { id = 'keep', title = 'Keep it' },
          },
        }) == 'force'
      end
      if not force then
        return util.notify(ctx, label, 'Kept ' .. name .. ': ' .. msg)
      end
      local forced, _, forced_msg = util.git({ 'worktree', 'remove', '--force', wt.path }, main)
      if not forced then
        return util.notify(ctx, label, 'Could not remove ' .. name .. ': ' .. forced_msg)
      end
    end

    -- Then the branch: deleted when merged into the base, otherwise only when confirmed.
    local merged = util.git({ 'merge-base', '--is-ancestor', wt.branch, base_ref(main) }, main)
    local delete = merged
    if not merged then
      delete = args.delete_unmerged
      if delete == nil and not args.yes then
        delete = util.ask(rex.ui.pick, {
          title = wt.branch .. ' is not merged into ' .. base_ref(main),
          items = {
            { id = 'delete', title = 'Delete the local branch anyway', icon = 'gear' },
            { id = 'keep', title = 'Keep the branch' },
          },
        }) == 'delete'
      end
    end
    local branch_deleted = false
    if delete then
      branch_deleted = util.git({ 'branch', '-D', wt.branch }, main)
    end

    -- The session last, so the questions above could still be shown in it.
    local session_id = sessions.find(M.session_label(main, wt.branch))
    local session_closed = false
    if session_id then
      local closed, err = sessions.destroy(session_id)
      if not closed then
        return util.notify(ctx, label, 'Removed ' .. name .. ', but could not close its session: ' .. tostring(err))
      end
      session_closed = true
    end
    return { removed = true, branch_deleted = branch_deleted, session_closed = session_closed }
  end,
})

-- prefix w opens a worktree, or creates one from a typed name (.workmux.yaml);
-- prefix shift+w creates one with .workmux.dependencies.yaml. (alt+w is AeroSpace's.)
rex.bind(prefix('w'), 'worktree_open')
rex.bind(prefix('shift+w'), 'worktree_new_dependencies')
rex.bind(prefix('shift+k'), 'worktree_remove')

return M

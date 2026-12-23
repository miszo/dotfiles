-- vim.pack plugin list (Snacks picker) and plugin maintenance.
--
-- States:
--   active    declared in vim.pack.add and loaded in this session
--   orphaned  installed, but no longer declared (safe to delete)
-- Pending updates are shown after M.check() fetches them; listing them on every open would cost
-- about 2 s (vim.pack.get with info = true).
-- vim.pack tracks every directory in its pack dir itself: an unknown git checkout shows up as
-- orphaned, and a directory that is not a git repository makes vim.pack.add fail at startup.
local M = {}

---@param repo string
---@return string
function M.gh(repo)
  return 'ssh://git@github.com/' .. repo .. '.git'
end

---@param plugin { spec: vim.pack.Spec, path: string }
function M.load_local(plugin)
  vim.opt.runtimepath:prepend(vim.fs.joinpath(vim.fn.expand('~/dev/miszo'), plugin.spec.name))
end

---@class miszo.pack.Item: snacks.picker.Item
---@field name string
---@field state 'active'|'orphaned'
---@field path string
---@field rev? string
---@field rev_to? string revision of a pending update, after M.check()
---@field version? string
---@field src? string
---@field spec vim.pack.Spec

-- Plugin name -> revision of its pending update. Filled by M.check().
---@type table<string, string>
local pending = {}

local state_icons = {
  active = { '●', 'DiagnosticOk' },
  orphaned = { '○', 'DiagnosticWarn' },
}

---@param path string
---@return string?
local function readme(path)
  for _, name in ipairs({ 'README.md', 'readme.md', 'README' }) do
    local file = path .. '/' .. name
    if vim.uv.fs_stat(file) then
      return file
    end
  end
end

---@param items miszo.pack.Item[]
---@param state? 'active'|'orphaned'
---@return string[]
local function names_of(items, state)
  local names = {}
  for _, item in ipairs(items) do
    if not state or item.state == state then
      names[#names + 1] = item.name
    end
  end
  return names
end

--- Orphaned plugins first, then plugins with a pending update, then by name.
---@return miszo.pack.Item[]
function M.items()
  local items = {} ---@type miszo.pack.Item[]
  -- info = false skips reading branches and tags (0.2 ms instead of ~300 ms)
  for _, plugin in ipairs(vim.pack.get(nil, { info = false })) do
    local name = plugin.spec.name
    local version = plugin.spec.version
    items[#items + 1] = {
      text = name,
      name = name,
      state = plugin.active and 'active' or 'orphaned',
      path = plugin.path,
      rev = plugin.rev,
      rev_to = plugin.active and pending[name] or nil,
      version = version and tostring(version) or nil,
      src = plugin.spec.src,
      spec = plugin.spec,
      file = readme(plugin.path),
    }
  end
  table.sort(items, function(a, b)
    if a.state ~= b.state then
      return a.state == 'orphaned'
    end
    if (a.rev_to == nil) ~= (b.rev_to == nil) then
      return a.rev_to ~= nil
    end
    return a.name < b.name
  end)
  return items
end

--- Whether vim.pack.add ran in this session. If it failed (or never ran), every plugin looks
--- orphaned, and deleting orphaned plugins would delete all of them.
---@return boolean
local function pack_loaded()
  for _, plugin in ipairs(vim.pack.get(nil, { info = false })) do
    if plugin.active then
      return true
    end
  end
  return false
end

---@param prompt string
---@return boolean
local function confirm(prompt)
  return vim.fn.confirm(prompt, '&Yes\n&No', 2) == 1
end

--- Fetch updates for all plugins and remember which declared plugins have one. Blocks while git
--- fetches.
---@return integer count plugins with a pending update
function M.check()
  pending = {}
  local count = 0
  for _, plugin in ipairs(vim.pack.get(nil, { info = true, offline = false })) do
    if plugin.active and plugin.rev_to and plugin.rev_to ~= plugin.rev then
      pending[plugin.spec.name] = plugin.rev_to
      count = count + 1
    end
  end
  return count
end

--- Update plugins (all when `names` is nil). vim.pack shows a confirmation tab: :w applies, q cancels.
---@param names? string[]
function M.update(names)
  if names and #names == 0 then
    vim.notify('No declared plugins selected; orphaned plugins are not updated.', vim.log.levels.WARN)
    return
  end
  -- The confirmation tab may apply any of them; check again for an accurate list.
  pending = {}
  vim.pack.update(names)
end

--- Delete plugins from disk. Declared (active) plugins stay loaded in this session and are
--- installed again on the next start, unless they are removed from vim.pack.add.
---@param items miszo.pack.Item[]
---@return boolean deleted
function M.delete(items)
  if not pack_loaded() then
    vim.notify('vim.pack.add did not finish in this session; not deleting anything.', vim.log.levels.ERROR)
    return false
  end
  local names, active = names_of(items), names_of(items, 'active')
  if #names == 0 then
    return false
  end
  local prompt = ('Delete %d plugin(s)?\n%s'):format(#names, table.concat(names, ', '))
  if #active > 0 then
    prompt = prompt
      .. ('\n\n%d of them are still declared in vim.pack.add and will be installed again on the next start.'):format(
        #active
      )
  end
  if not confirm(prompt) then
    return false
  end
  vim.pack.del(names, { force = true })
  vim.notify('Deleted: ' .. table.concat(names, ', '))
  return true
end

--- Delete every orphaned plugin.
---@return boolean deleted
function M.clean()
  local orphaned = vim.tbl_filter(function(item)
    return item.state == 'orphaned'
  end, M.items())
  if #orphaned == 0 then
    vim.notify('No orphaned plugins.')
    return false
  end
  return M.delete(orphaned)
end

--- Delete and clone the selected declared plugins again, at the version their spec asks for.
--- Build hooks run as for a fresh install.
---@param items miszo.pack.Item[]
function M.reinstall(items)
  local active = vim.tbl_filter(function(item)
    return item.state == 'active'
  end, items)
  if #active == 0 then
    vim.notify('Only declared plugins can be reinstalled.', vim.log.levels.WARN)
    return
  end
  local names = names_of(active)
  if not confirm(('Reinstall %d plugin(s)?\n%s'):format(#names, table.concat(names, ', '))) then
    return
  end
  local specs = vim.tbl_map(function(item)
    return item.spec
  end, active)
  vim.pack.del(names, { force = true })
  vim.pack.add(specs, { confirm = false })
  vim.notify('Reinstalled: ' .. table.concat(names, ', '))
end

--- Delete orphaned plugins, then update all declared ones.
function M.sync()
  if not pack_loaded() then
    vim.notify('vim.pack.add did not finish in this session; not syncing.', vim.log.levels.ERROR)
    return
  end
  M.clean()
  M.update()
end

---@param item miszo.pack.Item
---@return string[]
local function info_lines(item)
  local lines = { '# ' .. item.name, '', '- State: ' .. item.state, '- Path: `' .. item.path .. '`' }
  if item.src then
    lines[#lines + 1] = '- Source: ' .. item.src
  end
  if item.version then
    lines[#lines + 1] = '- Version: `' .. item.version .. '`'
  end
  if item.rev then
    lines[#lines + 1] = '- Revision: `' .. item.rev .. '`'
  end
  if item.rev_to then
    lines[#lines + 1] = '- Pending update: `' .. item.rev_to .. '`'
  end
  return lines
end

--- Plugin list. <CR> browses the plugin's files; see `win.input.keys` below for the actions
--- (`?` in normal mode lists them).
function M.picker()
  ---@param picker snacks.Picker
  local function selected(picker)
    return picker:selected({ fallback = true })
  end

  Snacks.picker({
    title = 'Plugins (vim.pack)',
    finder = function()
      return M.items()
    end,
    format = function(item)
      local icon = state_icons[item.state]
      local detail = item.state == 'orphaned' and item.state or item.version or ''
      local ret = {
        { icon[1] .. ' ', icon[2] },
        { ('%-36s'):format(item.name), 'SnacksPickerFile' },
        { ('%-10s'):format(detail), item.state == 'active' and 'Comment' or icon[2] },
        { (item.rev or ''):sub(1, 7), 'Comment' },
      }
      if item.rev_to then
        ret[#ret + 1] = { ' → ' .. item.rev_to:sub(1, 7), 'DiagnosticInfo' }
      end
      return ret
    end,
    preview = function(ctx)
      if ctx.item.file then
        return require('snacks.picker.preview').file(ctx)
      end
      ctx.preview:reset()
      ctx.preview:set_lines(info_lines(ctx.item))
      ctx.preview:highlight({ ft = 'markdown' })
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        Snacks.picker.files({ cwd = item.path })
      end
    end,
    actions = {
      pack_update = function(picker)
        local names = names_of(selected(picker), 'active')
        picker:close()
        M.update(names)
      end,
      pack_check = function(picker)
        vim.notify('Checking for plugin updates…')
        vim.cmd.redraw()
        local count = M.check()
        vim.notify(count == 0 and 'All plugins are up to date.' or ('%d plugin(s) have updates.'):format(count))
        picker:refresh()
      end,
      pack_update_all = function(picker)
        picker:close()
        M.update()
      end,
      pack_delete = function(picker)
        if M.delete(selected(picker)) then
          picker:refresh()
        end
      end,
      pack_clean = function(picker)
        if M.clean() then
          picker:refresh()
        end
      end,
      pack_reinstall = function(picker)
        local items = selected(picker)
        picker:close()
        M.reinstall(items)
      end,
      pack_sync = function(picker)
        picker:close()
        M.sync()
      end,
    },
    win = {
      input = {
        keys = {
          ['<a-u>'] = { 'pack_update', mode = { 'n', 'i' }, desc = 'Update selected' },
          ['<a-U>'] = { 'pack_update_all', mode = { 'n', 'i' }, desc = 'Update all' },
          ['<a-n>'] = { 'pack_check', mode = { 'n', 'i' }, desc = 'Check for updates' },
          ['<a-x>'] = { 'pack_delete', mode = { 'n', 'i' }, desc = 'Remove selected' },
          ['<a-c>'] = { 'pack_clean', mode = { 'n', 'i' }, desc = 'Remove orphaned' },
          ['<a-R>'] = { 'pack_reinstall', mode = { 'n', 'i' }, desc = 'Reinstall selected' },
          ['<a-s>'] = { 'pack_sync', mode = { 'n', 'i' }, desc = 'Sync: remove orphaned, update all' },
        },
      },
    },
  })
end

return M

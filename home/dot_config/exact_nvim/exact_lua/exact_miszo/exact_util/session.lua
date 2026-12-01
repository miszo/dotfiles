-- Sessions on mini.sessions, with persistence.nvim's behaviour:
-- - one session per working directory, and per git branch other than main/master
-- - saved automatically on exit when at least one file buffer is open
-- - restore falls back to the directory's session without a branch
-- Session files use persistence's naming (`<cwd with / as %>[%%<branch>].vim`) in mini.sessions'
-- directory, stdpath('data')/session.
local M = {}

local save_on_exit = true

-- Required lazily: Miszo.util loads before vim.pack.add puts mini.nvim on the runtimepath.
local function sessions()
  return require('mini.sessions')
end

---@param s string
---@return string
local function encode(s)
  return (s:gsub('[\\/:]+', '%%'))
end

---@return string?
local function branch()
  if not vim.uv.fs_stat('.git') then
    return nil
  end
  local name = vim.fn.systemlist({ 'git', 'branch', '--show-current' })[1]
  if vim.v.shell_error == 0 and name and name ~= '' and name ~= 'main' and name ~= 'master' then
    return name
  end
end

--- Session name for the current directory (and branch, unless `opts.branch` is false).
---@param opts? { branch?: boolean }
---@return string
function M.name(opts)
  local name = encode(vim.fn.getcwd())
  local current_branch = (not opts or opts.branch ~= false) and branch()
  if current_branch then
    name = name .. '%%' .. encode(current_branch)
  end
  return name .. '.vim'
end

---@param name string
---@return boolean
local function exists(name)
  return vim.uv.fs_stat(sessions().config.directory .. '/' .. name) ~= nil
end

---@return boolean
local function has_file_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if
      vim.bo[buf].buftype == ''
      and vim.api.nvim_buf_get_name(buf) ~= ''
      and not vim.tbl_contains({ 'gitcommit', 'gitrebase', 'jj' }, vim.bo[buf].filetype)
    then
      return true
    end
  end
  return false
end

--- Save the session for the current directory and branch.
function M.save()
  sessions().write(M.name(), { force = true, verbose = false })
end

--- Restore the session for the current directory and branch, or the directory's session.
function M.load()
  local name = M.name()
  if not exists(name) then
    name = M.name({ branch = false })
  end
  if not exists(name) then
    vim.notify('No session for ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), vim.log.levels.WARN)
    return
  end
  sessions().read(name, { verbose = false })
end

--- Restore the most recently saved session.
function M.load_last()
  local name = sessions().get_latest()
  if name then
    sessions().read(name, { verbose = false })
  end
end

--- Pick a session by directory (and branch), change to that directory and restore it.
function M.select()
  local items = {}
  for name, data in pairs(sessions().detected) do
    if data.type == 'global' then
      local dir, session_branch = unpack(vim.split(name:gsub('%.vim$', ''), '%%', { plain = true }))
      items[#items + 1] = {
        name = name,
        dir = dir:gsub('%%', '/'),
        branch = session_branch and session_branch:gsub('%%', '/'),
        time = data.modify_time,
      }
    end
  end
  table.sort(items, function(a, b)
    return a.time > b.time
  end)
  vim.ui.select(items, {
    prompt = 'Select a session: ',
    format_item = function(item)
      local dir = vim.fn.fnamemodify(item.dir, ':~')
      return item.branch and ('%s (%s)'):format(dir, item.branch) or dir
    end,
  }, function(item)
    if item then
      vim.fn.chdir(item.dir)
      sessions().read(item.name, { verbose = false })
    end
  end)
end

--- Do not save the session when Neovim exits.
function M.stop()
  save_on_exit = false
end

function M.setup()
  sessions().setup({
    autowrite = false, -- saving is handled below, per directory and branch
    verbose = { read = false, write = false, delete = true },
  })
  vim.api.nvim_create_autocmd('VimLeavePre', {
    group = vim.api.nvim_create_augroup('miszo/session', { clear = true }),
    desc = 'Save the session for the current directory',
    callback = function()
      -- Skip headless runs (scripts, checks); they would leave sessions for temporary directories.
      if save_on_exit and #vim.api.nvim_list_uis() > 0 and has_file_buffers() then
        M.save()
      end
    end,
  })
end

return M

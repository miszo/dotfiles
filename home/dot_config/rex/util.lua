-- Shared helpers for the Rex configuration modules.
local M = {}

M.TERMINAL = 'com.superlogical.terminal'
M.SHELL = 'com.superlogical.terminal.shell'
M.REX_BIN_DIR = '/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS'

-- Prefix key for tmux-style sequences: prefix('c') is the prefix, then c.
M.PREFIX = 'ctrl+b'

---@param key string|integer
---@return string
function M.prefix(key)
  return M.PREFIX .. '>' .. key
end

-- The server starts with launchd's bare PATH, and the terminals it creates for
-- layouts start from its login environment, without the interactive shell setup.
-- Commands it runs get Homebrew, mise and ~/.local/bin in front.
local home = os.getenv('HOME')
M.PATH = table.concat({
  '/opt/homebrew/bin',
  '/opt/homebrew/sbin',
  home .. '/.local/share/mise/shims',
  home .. '/.local/bin',
  os.getenv('PATH') or '/usr/bin:/bin:/usr/sbin:/sbin',
}, ':')

-- Foreground process of a terminal block, or nil.
function M.foreground(block_id)
  local p = rex.block.call(M.TERMINAL, 'process', { block_id = block_id })
  return p and p.foreground
end

-- Mirrors the tmux is_vim check: view, vi, vim, nvim, vimx, vimdiff, gvim.
function M.is_vim(block_id)
  local fg = M.foreground(block_id)
  if not fg or not fg.name then
    return false
  end
  local name = fg.name:gsub('^.*/', '')
  return name:match('^g?view$') ~= nil or name:match('^g?n?vim?x?$') ~= nil or name:match('^g?n?vim?x?diff$') ~= nil
end

-- Socket of the Neovim running in a terminal block, or nil. The pane's foreground
-- nvim is the UI; its "nvim --embed" child is the server, whose default socket is
-- $TMPDIR/nvim.$USER/*/nvim.<child pid>.0.
function M.nvim_socket(block_id)
  local fg = M.foreground(block_id)
  if not fg or fg.name ~= 'nvim' then
    return nil
  end
  local r = M.exec({
    'sh',
    '-c',
    'for c in $(pgrep -P "$1") "$1"; do for s in "'
      .. (os.getenv('TMPDIR') or '/tmp/')
      .. '"nvim.*/*/nvim."$c".0; do [ -S "$s" ] && { echo "$s"; exit 0; }; done; done; exit 1',
    'nvim_socket',
    tostring(fg.pid),
  })
  if r and r.ok and r.stdout ~= '' then
    return (r.stdout:gsub('%s+' .. '$', ''))
  end
end

-- Working directory of the focused pane, as tmux's #{pane_current_path}.
function M.pane_cwd(block_id)
  local fg = M.foreground(block_id)
  if fg and fg.cwd then
    return fg.cwd
  end
  local r = rex.block.call(M.TERMINAL, 'pwd', { block_id = block_id })
  local p = r and r.pwd
  if not p then
    return nil
  end
  p = p:gsub('^file://[^/]*', '')
  return (p:gsub('%%(%x%x)', function(h)
    return string.char(tonumber(h, 16))
  end))
end

-- Types raw text into a terminal block.
function M.write(block_id, data)
  return rex.block.call(M.TERMINAL, 'write', { block_id = block_id, data = data })
end

-- rex.exec with util.PATH, run in cwd.
function M.exec(argv, cwd, opts)
  opts = opts or {}
  local env = { PATH = M.PATH }
  for name, value in pairs(opts.env or {}) do
    env[name] = value
  end
  return rex.exec(argv, { cwd = cwd, env = env, timeout = opts.timeout, stdin = opts.stdin })
end

-- Runs argv in cwd and returns its stdout; raises what it printed if it fails.
function M.run(argv, cwd, opts)
  local r, err = M.exec(argv, cwd, opts)
  if r == nil then
    error(err, 0)
  end
  if not r.ok then
    local out = r.stderr ~= '' and r.stderr or r.stdout
    error(argv[1] .. ': ' .. (out:gsub('%s+$', '')), 0)
  end
  return r.stdout
end

-- Asks with rex.ui.input or rex.ui.pick; nil when cancelled, raises on other failures.
function M.ask(prompt, spec)
  local answer, why, detail = prompt(spec)
  if answer == nil and why ~= 'cancelled' then
    error('could not ask: ' .. tostring(why) .. (detail and (', ' .. detail) or ''), 0)
  end
  return answer
end

-- Expands a leading ~ to the home directory.
function M.expand_home(path)
  if path == '~' then
    return home
  end
  return (path:gsub('^~/', home .. '/'))
end

-- Path with the home directory shortened to ~.
function M.tilde(path)
  if path:sub(1, #home + 1) == home .. '/' then
    return '~' .. path:sub(#home + 1)
  end
  return path
end

-- Runs git in dir without raising. Returns ok, stdout (trimmed) and the error text.
function M.git(args, dir)
  local argv = { 'git' }
  for _, a in ipairs(args) do
    argv[#argv + 1] = a
  end
  local r, err = M.exec(argv, dir)
  if r == nil then
    return false, '', err
  end
  local out = (r.stdout:gsub('%s+$', ''))
  local msg = ((r.stderr ~= '' and r.stderr or r.stdout):gsub('%s+$', ''))
  return r.ok, out, msg
end

-- Shows a message in the Rex app that ran the action, as a one-item list in the
-- command palette (Return or Escape closes it); Rex 1.0.1 has no Lua call for its
-- floating notifications. Call it from the action body: prompts cannot run inside
-- pcall or callbacks. When the action came from the CLI, the message is only logged.
-- Returns { info = text } as the action's result.
function M.notify(ctx, title, text)
  rex.log('info', title .. ': ' .. text)
  if ctx and (ctx.origin == 'key' or ctx.origin == 'palette') then
    rex.ui.pick({
      title = title,
      placeholder = text,
      confirm = 'OK',
      timeout = 60,
      items = { { id = 'ok', title = text, icon = 'tag' } },
    })
  end
  return { info = text }
end

return M

-- Opens a TUI (lazygit, lazydocker) in a floating pane of the multiplexer Neovim runs in:
-- a tmux popup, or a Rex floating layer. Outside both, it falls back to a Snacks float.
-- The floating command gets NVIM (this server) and NVIM_FLOAT (tmux or rex), so tools that
-- open files in Neovim, such as lazygit's open_in_nvim, can find it and close the float.
-- In Rex the float comes from the "popup" action of the Rex config.
local M = {}

---@return 'tmux'|'rex'|nil
function M.backend()
  if vim.env.TMUX and vim.env.TMUX ~= '' then
    return 'tmux'
  end
  if vim.env.REX_BLOCK and vim.env.REX_BLOCK ~= '' then
    return 'rex'
  end
end

local function rex_bin()
  return vim.env.REX_BIN_DIR and vim.fs.joinpath(vim.env.REX_BIN_DIR, 'rex') or 'rex'
end

local function report(name)
  return function(result)
    if result.code ~= 0 then
      vim.schedule(function()
        vim.notify(('%s: %s'):format(name, vim.trim(result.stderr ~= '' and result.stderr or result.stdout)), vim.log.levels.ERROR)
      end)
    end
  end
end

-- Rex: the "popup" action in ~/.config/rex/pickers.lua builds the floating layer, sets
-- PATH for it and returns focus to this pane when the command exits. Neovim passes the
-- variables the command needs from its own environment (no secrets: Rex saves a block's
-- command line with the session).
local REX_ENV = { 'SSH_AUTH_SOCK', 'XDG_CONFIG_HOME', 'DOCKER_HOST', 'DOCKER_CONTEXT' }

---@param cmd string[]
---@param opts? { cwd?: string, fallback?: fun() }
function M.float(cmd, opts)
  opts = opts or {}
  local cwd = opts.cwd or vim.fn.getcwd()
  local backend = M.backend()

  if backend == 'tmux' then
    local args = { 'tmux', 'display-popup', '-E', '-w', '90%', '-h', '90%', '-d', cwd }
    vim.list_extend(args, { '-e', 'NVIM=' .. vim.v.servername, '-e', 'NVIM_FLOAT=tmux' })
    vim.list_extend(args, cmd)
    vim.system(args, {}, report('tmux display-popup'))
  elseif backend == 'rex' then
    local env = { NVIM = vim.v.servername, NVIM_FLOAT = 'rex' }
    for _, name in ipairs(REX_ENV) do
      if vim.env[name] and vim.env[name] ~= '' then
        env[name] = vim.env[name]
      end
    end
    local request = vim.json.encode({ command = cmd, cwd = cwd, origin = vim.env.REX_BLOCK, env = env, width = 0.9, height = 0.9 })
    vim.system({ rex_bin(), '-s', vim.env.REX_BLOCK, 'do', 'popup', '--args', request }, {}, report('rex do popup'))
  elseif opts.fallback then
    opts.fallback()
  else
    Snacks.terminal(cmd, { cwd = cwd })
  end
end

function M.lazygit()
  M.float({ 'lazygit' }, {
    fallback = function()
      Snacks.lazygit()
    end,
  })
end

function M.lazydocker()
  M.float({ 'lazydocker' })
end

return M

-- Floating pickers, migrated from tmux pickers.conf.
local util = require('util')
local prefix = util.prefix

-- Floating terminal that closes when its command exits (tmux display-popup -E).
-- origin is the pane it was opened from (default: the focused one); focus returns
-- to it when the command exits, because Rex otherwise picks another pane. The command
-- sees REX_FLOAT_ORIGIN (that pane) and any env given, such as NVIM from Neovim.
local REFOCUS =
  [["$@"; "${REX_BIN_DIR:+$REX_BIN_DIR/}rex" focus -s "$REX_FLOAT_ORIGIN" "$REX_FLOAT_ORIGIN" >/dev/null 2>&1]]

-- The Neovim to open files in from a float: the origin pane's, else one in the
-- origin's window, else any in the session. Returns its block and socket, or nil.
local function find_nvim(origin)
  local socket = origin and util.nvim_socket(origin)
  if socket then
    return origin, socket
  end
  local list = rex.session.list_blocks({}) or {}
  local window = nil
  for _, b in ipairs(list.blocks or {}) do
    if b.block_id == origin then
      window = b.window_id
    end
  end
  local fallback = nil
  for _, b in ipairs(list.blocks or {}) do
    if b.block_id ~= origin and b.placement == 'placed' and b.creator_name == util.TERMINAL then
      local s = util.nvim_socket(b.block_id)
      if s then
        if b.window_id == window then
          return b.block_id, s
        end
        fallback = fallback or { b.block_id, s }
      end
    end
  end
  if fallback then
    return fallback[1], fallback[2]
  end
end

rex.action({
  name = 'popup',
  title = 'Open Floating Command',
  category = 'Migrated',
  args = {
    command = 'array',
    here = 'boolean?',
    cwd = 'string?',
    origin = 'string?',
    env = 'object?',
    nvim = 'boolean?',
    width = 'number?',
    height = 'number?',
  },
  run = function(ctx, args)
    local origin = args.origin or ctx.block_id
    local w, h = args.width or 0.8, args.height or 0.7
    local cwd = args.cwd or (args.here and util.pane_cwd(origin)) or nil
    local command = { 'env', 'PATH=' .. util.PATH, 'REX_FLOAT_ORIGIN=' .. (origin or '') }
    -- nvim = true: give the command the session's Neovim (NVIM and its pane), so
    -- lazygit's open_in_nvim opens files there instead of inside the float.
    if args.nvim and not (args.env and args.env.NVIM) then
      local nvim_block, socket = find_nvim(origin)
      if socket then
        command[#command + 1] = 'NVIM=' .. socket
        command[#command + 1] = 'NVIM_FLOAT=rex'
        command[#command + 1] = 'NVIM_REX_BLOCK=' .. nvim_block
      end
    end
    for name, value in pairs(args.env or {}) do
      if type(value) == 'string' and name:match('^[%a_][%w_]*$') then
        command[#command + 1] = name .. '=' .. value
      end
    end
    for _, part in ipairs({ 'sh', '-c', REFOCUS, 'popup' }) do
      command[#command + 1] = part
    end
    for _, part in ipairs(args.command) do
      command[#command + 1] = part
    end
    local _, err = rex.session.new_layer({
      bounds = { (1 - w) / 2, (1 - h) / 2, w, h },
      layout = rex.layout.block({ flavor = util.SHELL, options = { command = command, cwd = cwd } }),
      focus = true,
    })
    if err ~= nil then
      error(err, 0)
    end
  end,
})

-- Palette actions for full-size floating tools in the focused pane's directory.
local function float_tool(name, title, command, opts)
  rex.action({
    name = name,
    title = title,
    category = 'Migrated',
    run = function(ctx, args)
      local _, err = rex.invoke('popup', {
        command = command,
        here = true,
        width = 0.9,
        height = 0.9,
        nvim = opts and opts.nvim or nil,
      })
      if err ~= nil then
        error(err, 0)
      end
    end,
  })
end

float_tool('lazygit_float', 'Lazygit', { 'lazygit' }, { nvim = true })
float_tool('lazydocker_float', 'Lazydocker', { 'lazydocker' })

-- pickers.conf: bind D / G display-popup lazydocker / lazygit
rex.bind(prefix('shift+d'), 'lazydocker_float')
rex.bind(prefix('shift+g'), 'lazygit_float')
-- pickers.conf:24 bind f display-popup tv files
rex.bind(prefix('f'), 'popup', { command = { 'tv', 'files' }, here = true })
-- pickers.conf:25 bind g display-popup tv text
rex.bind(prefix('g'), 'popup', { command = { 'tv', 'text' }, here = true })
-- pickers.conf:26 bind a display-popup tv aerospace-windows
rex.bind(prefix('a'), 'popup', { command = { 'tv', 'aerospace-windows' } })

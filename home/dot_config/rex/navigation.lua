-- Vim-aware pane navigation, migrated from tmux navigation.conf (Navigator.nvim).
-- Inside vim the keys send ctrl+w <dir>; Navigator.nvim moves between Neovim
-- windows and, at Neovim's edge, asks Rex to move focus. Elsewhere they move
-- Rex pane focus directly.
local util = require('util')

local vim_keys = {
  left = '\23h',
  down = '\23j',
  up = '\23k',
  right = '\23l',
}

for direction, data in pairs(vim_keys) do
  rex.action({
    name = 'navigate_' .. direction,
    title = 'Navigate ' .. direction .. ' (vim-aware)',
    category = 'Migrated',
    run = function(ctx, args)
      if util.is_vim(ctx.block_id) then
        util.write(ctx.block_id, data)
      else
        rex.session.focus_direction({ direction = direction, wrap = true })
      end
    end,
  })
end

rex.action({
  name = 'navigate_last',
  title = 'Navigate to last pane (vim-aware)',
  category = 'Migrated',
  run = function(ctx, args)
    if util.is_vim(ctx.block_id) then
      util.write(ctx.block_id, '\28')
    else
      rex.client.queue('client.navigate.back')
    end
  end,
})

-- navigation.conf:6-16
rex.bind('ctrl+h', 'navigate_left')
rex.bind('ctrl+j', 'navigate_down')
rex.bind('ctrl+k', 'navigate_up')
rex.bind('ctrl+l', 'navigate_right')
rex.bind('ctrl+\\', 'navigate_last')

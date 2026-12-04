-- General custom actions used by the key bindings.
local util = require('util')

-- Types raw text into the focused terminal (Ghostty's "text:" keybind action).
rex.action({
  name = 'send_text',
  title = 'Send Text',
  category = 'Migrated',
  args = { text = 'string' },
  run = function(ctx, args)
    local _, err = util.write(ctx.block_id, args.text)
    if err ~= nil then
      error(err, 0)
    end
  end,
})

-- Kills the current session after confirmation (tmux confirm-before kill-session).
rex.action({
  name = 'kill_session_confirm',
  title = 'Kill Session…',
  category = 'Migrated',
  run = function(ctx, args)
    local choice = rex.ui.pick({
      title = 'Kill this session?',
      items = { { id = 'no', title = 'Cancel' }, { id = 'yes', title = 'Kill session' } },
    })
    if choice ~= 'yes' then
      return
    end
    local _, err = rex.call('session.destroy', { session_id = ctx.session_id, undoable = true })
    if err ~= nil then
      error(err, 0)
    end
  end,
})

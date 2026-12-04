---@meta
-- LuaLS type definitions for the Rex configuration and script API.
-- Written from https://www.superlogical.com/rex/docs/reference/lua (Rex 1.0.1).
-- Not loaded by Rex; Neovim's lazydev adds this directory to lua_ls when a buffer uses `rex.`.

---@class rex
rex = {}

---@class rex.Context
---@field session_id? string The session the action applies to.
---@field block_id? string The block the action applies to, usually the focused one.
---@field client_id? string The client that asked for the action.
---@field origin? "key"|"palette"|"cli"|"api"|"script"|"timer"
---@field server? string

---@class rex.KeyEvent
---@field keybinding string The key that was pressed (the last key of a sequence).
---@field prefix? string[] The keys before it, for a sequence.

---@class rex.Binding
---@field key string The key or sequence, without its mode.
---@field mode? string
---@field action? string
---@field fn? fun(ctx: rex.Context, ev: rex.KeyEvent): boolean?
---@field args? table
---@field source string Where it was bound, such as "keys.lua:3".

---@class rex.BindingFilter
---@field key? string
---@field mode? string
---@field action? string

---@class rex.ModeInfo
---@field name string
---@field exclusive boolean
---@field source string

-- Key bindings ---------------------------------------------------------------

--- Binds a key, a sequence ("ctrl+b>c") or a mode key ("resize/left") to an action
--- by name, or a key to a Lua function that returns true when it handled the key.
---@param key string
---@param action string|fun(ctx: rex.Context, ev: rex.KeyEvent): boolean?
---@param args? table
function rex.bind(key, action, args) end

--- Removes a key's bindings (this file and the client's defaults), one binding from
--- rex.bindings(), or a whole mode with { mode = name }. Returns the number removed.
---@param key string|rex.Binding|{ mode: string }
---@param target? string|function
---@return integer
function rex.unbind(key, target) end

--- Declares a key mode and sets its options.
---@param name string Lowercase letters, digits, underscores and hyphens.
---@param options? { exclusive?: boolean }
function rex.mode(name, options) end

---@param filter? rex.BindingFilter
---@return rex.Binding[]
function rex.bindings(filter) end

---@return rex.ModeInfo[]
function rex.modes() end

-- Actions --------------------------------------------------------------------

---@class rex.ActionSpec
---@field name string Lowercase letters, digits and underscores; no dots.
---@field title string Shown in the command palette.
---@field run fun(ctx: rex.Context, args: table): any
---@field description? string
---@field category? string Defaults to "Actions".
---@field keywords? string
---@field args? table<string, string>|table Argument types ("string", "number?", ...) or a JSON Schema.
---@field repeats? boolean Run again while the key is held.

---@param spec rex.ActionSpec
function rex.action(spec) end

--- Runs an action and returns its result, or nil and an error message.
---@param name string
---@param args? table
---@return any result
---@return string? err
function rex.invoke(name, args) end

rex.client = {}

--- Asks the client to perform one of its own actions, such as "pane.zoom".
---@param name string
---@param args? table
function rex.client.queue(name, args) end

-- Calling Rex ----------------------------------------------------------------

---@class rex.Layout
---@field block? { flavor: string, options?: rex.TerminalOptions, label?: string }
---@field split? table

---@class rex.TerminalOptions
---@field command? string[] Program and arguments; without it an interactive shell starts.
---@field shell? string The shell to use; "none" starts command directly.
---@field cwd? string
---@field initial_input? string Text typed into the terminal once it starts.
---@field exit? { on_completion?: boolean }

--- Session methods. session_id is filled in when left out; other IDs are not.
--- Each returns a result table, or nil and an error message.
---@class rex.session
---@field view fun(args?: table): table?, string?
---@field list_blocks fun(args?: table): table?, string?
---@field list_clients fun(args?: table): table?, string?
---@field describe_block fun(args: { block_id: string }): table?, string?
---@field new_window fun(args: { layout: rex.Layout, [string]: any }): table?, string?
---@field new_split fun(args: table): table?, string?
---@field new_block fun(args: table): table?, string?
---@field new_layer fun(args: { bounds: number[], layout: rex.Layout, focus?: boolean, window_id?: string }): table?, string?
---@field close_window fun(args: { window_id: string }): table?, string?
---@field close_layer fun(args: { layer_id: string }): table?, string?
---@field move_block fun(args: table): table?, string?
---@field swap_blocks fun(args: table): table?, string?
---@field detach_block fun(args: table): table?, string?
---@field float_block fun(args: table): table?, string?
---@field zoom_block fun(args: table): table?, string?
---@field resize_pane fun(args: table): table?, string?
---@field resize_layer fun(args: table): table?, string?
---@field raise_layer fun(args: table): table?, string?
---@field lower_layer fun(args: table): table?, string?
---@field move_window fun(args: table): table?, string?
---@field focus_block fun(args: { block_id: string }): table?, string?
---@field focus_window fun(args: { window_id: string }): table?, string?
---@field focus_direction fun(args: { direction: "left"|"right"|"up"|"down", wrap?: boolean }): table?, string?
---@field focus_next_pane fun(args?: table): table?, string?
---@field focus_previous_pane fun(args?: table): table?, string?
---@field focus_next_window fun(args?: table): table?, string?
---@field focus_previous_window fun(args?: table): table?, string?
---@field set_label fun(args: { label: string }): table?, string?
---@field set_window_label fun(args: { window_id: string, label: string }): table?, string?
---@field set_block_label fun(args: { block_id: string, label: string }): table?, string?
---@field attach fun(args?: table): table?, string?
---@field detach fun(args?: table): table?, string?
---@field help fun(args?: table): table?, string?
rex.session = {}

--- Calls any server method by its full name, such as "session.list".
---@param method string
---@param args? table
---@return table? result
---@return string? err
function rex.call(method, args) end

rex.block = {}

--- Calls a method on a block; block_id is filled in from the current block.
---@param creator string Such as "com.superlogical.terminal".
---@param method string Such as "process", "pwd", "write", "title".
---@param args? table
---@return table? result
---@return string? err
function rex.block.call(creator, method, args) end

rex.layout = {}

---@param spec { flavor: string, options?: rex.TerminalOptions, label?: string }
---@return rex.Layout
function rex.layout.block(spec) end

---@param ratio number Share given to a, from 0 to 1.
---@param a rex.Layout
---@param b rex.Layout
---@return rex.Layout
function rex.layout.horizontal(ratio, a, b) end

---@param ratio number Share given to a, from 0 to 1.
---@param a rex.Layout
---@param b rex.Layout
---@return rex.Layout
function rex.layout.vertical(ratio, a, b) end

-- Custom UI ------------------------------------------------------------------

---@alias rex.Icon "document"|"folder"|"branch"|"terminal"|"code"|"server"|"database"|"package"|"globe"|"link"|"person"|"tag"|"clock"|"star"|"gear"|"plus"

---@class rex.PickItem
---@field id string
---@field title? string
---@field subtitle? string
---@field icon? rex.Icon
---@field detail? string
---@field selected? boolean

---@class rex.InputSpec
---@field title string
---@field placeholder? string
---@field value? string
---@field confirm? string
---@field timeout? number Seconds, default 300, at most 3600.

---@class rex.PickSpec: rex.InputSpec
---@field items (rex.PickItem|string)[]
---@field multiple? boolean
---@field allow_other? boolean

rex.ui = {}

---@param spec rex.InputSpec
---@return string? text
---@return string? why
function rex.ui.input(spec) end

---@param spec rex.PickSpec
---@return string|string[]|{ text: string }|nil choice
---@return string? why
function rex.ui.pick(spec) end

-- Events (scripts only) ------------------------------------------------------

---@param event string
---@param fn fun(ctx: rex.Context, ev: table)
function rex.on(event, fn) end

---@param event string
---@param filter? table|fun(ev: table, ctx: rex.Context): boolean
---@param timeout? number
---@return table? ev
---@return rex.Context|string ctx_or_err
function rex.wait(event, filter, timeout) end

---@param seconds number
function rex.sleep(seconds) end

---@param code? integer
function rex.stop(code) end

-- Hosts ----------------------------------------------------------------------

---@param spec { label: string, endpoints?: string[], endpoint?: string, id?: string, icon?: string }
function rex.host(spec) end

---@return string[]
function rex.servers() end

---@param label string
---@return { session: rex.session, block: { call: fun(creator: string, method: string, args?: table): table?, string? }, call: fun(method: string, args?: table): table?, string? }
function rex.server(label) end

-- Settings -------------------------------------------------------------------

---@param key string A dotted setting name, such as "resume.trust.codex".
---@param value boolean|number|string|table
function rex.set(key, value) end

---@class rex.Matcher

---@class rex.match
---@field uuid rex.Matcher|fun(opts?: { prefix?: string }): rex.Matcher
---@field id rex.Matcher|fun(opts?: { prefix?: string }): rex.Matcher
---@field name rex.Matcher|fun(opts?: { prefix?: string }): rex.Matcher
---@field any rex.Matcher
rex.match = {}

---@param dir string
---@return rex.Matcher
function rex.match.under(dir) end

-- Commands, timers, JSON, logging --------------------------------------------

---@class rex.ExecOptions
---@field cwd? string
---@field env? table<string, string|false>
---@field clear_env? boolean
---@field stdin? string|boolean
---@field timeout? number
---@field stdout? false|fun(chunk: string)
---@field stderr? false|fun(chunk: string)
---@field text? boolean
---@field detach? boolean Only for rex.exec.start.

---@class rex.ExecResult
---@field code integer
---@field signal? string
---@field stdout string
---@field stderr string
---@field timed_out boolean
---@field ok boolean

---@class rex.ExecHandle
---@field pid integer
local ExecHandle = {}
---@param seconds? number
---@return rex.ExecResult?, string?
function ExecHandle:wait(seconds) end
---@param data string
---@return boolean?, string?
function ExecHandle:write(data) end
function ExecHandle:close_stdin() end
---@param signal? string|integer
function ExecHandle:kill(signal) end
---@return boolean
function ExecHandle:running() end

---@class rex.exec
---@overload fun(argv: string[], opts?: rex.ExecOptions): rex.ExecResult?, string?
rex.exec = {}

---@param argv string[]
---@param opts? rex.ExecOptions
---@return rex.ExecHandle? handle
---@return string? err
function rex.exec.start(argv, opts) end

---@class rex.Timer
local Timer = {}
function Timer:cancel() end
---@return boolean
function Timer:active() end

---@param seconds number
---@param fn fun(ctx: rex.Context)
---@return rex.Timer
function rex.after(seconds, fn) end

---@param seconds number
---@param fn fun(ctx: rex.Context)
---@return rex.Timer
function rex.every(seconds, fn) end

rex.json = {}

---@param value any
---@param opts? { indent?: boolean }
---@return string? text
---@return string? err
function rex.json.encode(value, opts) end

---@param text string
---@return any value
---@return string? err
function rex.json.decode(text) end

---@param level_or_message string
---@param message? string
function rex.log(level_or_message, message) end

-- Script values (rex do only) ------------------------------------------------

---@type table
rex.args = {}
---@type string
rex.session_id = ''
---@type string?
rex.block_id = nil

---@param name string augroup name, will be prefixed with `user_nvim_`
---@param opts? vim.api.keyset.create_augroup `create_augroup` options, default is `{ clear = true}`
---@return integer augroup_id
local function augroup(name, opts)
  opts = opts or { clear = true }
  return vim.api.nvim_create_augroup('miszo/' .. name, opts)
end

-- Check if we need to reload the file when it changed
vim.api.nvim_create_autocmd({ 'FocusGained', 'TermClose', 'TermLeave' }, {
  group = augroup('checktime'),
  callback = function()
    if vim.o.buftype ~= 'nofile' then
      vim.cmd('checktime')
    end
  end,
})

-- restore cursor to file position in previous editing session
vim.api.nvim_create_autocmd('BufReadPost', {
  group = augroup('restore_cursor_position'),
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      vim.api.nvim_win_set_cursor(0, mark)
      -- defer centering slightly so it's applied after render
      vim.schedule(function()
        vim.cmd('normal! zz')
      end)
    end
  end,
})

local group_active_cursorline = augroup('active_cursorline')

-- highlight current line only in active window
vim.api.nvim_create_autocmd({ 'WinEnter', 'BufEnter' }, {
  group = group_active_cursorline,
  callback = function(args)
    if not vim.tbl_contains(Miszo.config.filetypes.excluded_from_cursorline, vim.bo[args.buf].filetype) then
      vim.opt_local.cursorline = true
    end
  end,
})

vim.api.nvim_create_autocmd({ 'WinLeave', 'BufLeave' }, {
  group = group_active_cursorline,
  callback = function(args)
    if not vim.bo[args.buf].filetype == 'snacks_dashboard' then
      vim.opt_local.cursorline = false
    end
  end,
})

-- open help in vertical split
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'help',
  command = 'wincmd L',
})

-- open devdocs in vertical split
-- make devdocs buffers non-modifiable
-- make devdocs buffers non-listable
-- close devdocs window with q
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function(args)
    local file_path = vim.api.nvim_buf_get_name(args.buf)
    local devdocs_path = vim.fn.stdpath('data') .. '/devdocs'
    if file_path:find(devdocs_path, 1, true) then
      vim.cmd('wincmd L')
      vim.bo[args.buf].modifiable = false
      vim.bo[args.buf].buflisted = false
      vim.schedule(function()
        vim.keymap.set('n', 'q', function()
          vim.cmd('close')
          pcall(vim.api.nvim_buf_delete, args.buf, { force = true })
        end, {
          buffer = args.buf,
          silent = true,
          desc = 'Quit buffer',
        })
      end)
    end
  end,
})

-- Highlight on yank
vim.api.nvim_create_autocmd('TextYankPost', {
  group = augroup('highlight_yank'),
  callback = function()
    if vim.fn.has('nvim-0.13') == 1 then
      vim.hl.hl_op()
    else
      vim.hl.on_yank()
    end
  end,
})

-- resize splits if window got resized
vim.api.nvim_create_autocmd({ 'VimResized' }, {
  group = augroup('resize_splits'),
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd('tabdo wincmd =')
    vim.cmd('tabnext ' .. current_tab)
  end,
})

-- no auto continue comments on new line
vim.api.nvim_create_autocmd('FileType', {
  group = augroup('no_auto_comment'),
  callback = function()
    vim.opt_local.formatoptions:remove({ 'c', 'r', 'o' })
  end,
})

-- syntax highlighting for dotenv files
vim.api.nvim_create_autocmd('BufRead', {
  group = augroup('dotenv_ft'),
  pattern = { '.env', '.env.*' },
  callback = function()
    vim.bo.filetype = 'dosini'
  end,
})

-- close some filetypes with <q>
vim.api.nvim_create_autocmd('FileType', {
  group = augroup('close_with_q'),
  pattern = Miszo.config.filetypes.to_close_with_q,
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(event.buf) then
        return
      end
      vim.keymap.set('n', 'q', function()
        vim.cmd('close')
        pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
      end, {
        buffer = event.buf,
        silent = true,
        desc = 'Quit buffer',
      })
    end)
  end,
})

-- Show the vim.pack update confirmation as a float over the current tab instead of a new tabpage.
-- vim.pack cancels the update when its own window closes, so that window is turned into a float:
-- a temporary split keeps its tab alive while it floats, then the float moves to the previous tab.
vim.api.nvim_create_autocmd('FileType', {
  group = augroup('pack_float'),
  pattern = 'nvim-pack',
  callback = function(event)
    vim.schedule(function()
      local api = vim.api
      local win = vim.fn.bufwinid(event.buf)
      local origin_nr = vim.fn.tabpagenr('#')
      if win == -1 or origin_nr == 0 or #api.nvim_tabpage_list_wins(api.nvim_win_get_tabpage(win)) ~= 1 then
        return
      end
      local origin_win = api.nvim_tabpage_get_win(api.nvim_list_tabpages()[origin_nr])

      local placeholder_buf = api.nvim_create_buf(false, true)
      vim.bo[placeholder_buf].bufhidden = 'wipe'
      local placeholder = api.nvim_open_win(placeholder_buf, false, { split = 'right', win = win })

      local width = math.floor(vim.o.columns * 0.8)
      local height = math.floor((vim.o.lines - vim.o.cmdheight) * 0.8)
      local float = {
        relative = 'editor',
        row = math.floor((vim.o.lines - height) / 2) - 1,
        col = math.floor((vim.o.columns - width) / 2),
        width = width,
        height = height,
        title = ' vim.pack update: :w to confirm, q to cancel ',
        title_pos = 'center',
      }
      api.nvim_win_set_config(win, float)
      -- Anchoring to a window in the origin tab moves the float there; then centre it on the editor.
      api.nvim_win_set_config(win, { relative = 'win', win = origin_win, row = 0, col = 0 })
      api.nvim_win_set_config(win, float)
      api.nvim_win_close(placeholder, true)
      api.nvim_set_current_win(win)
    end)
  end,
})

-- make it easier to close man-files when opened inline
vim.api.nvim_create_autocmd('FileType', {
  group = augroup('man_unlisted'),
  pattern = { 'man' },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
  end,
})

-- wrap and check for spell in text filetypes
vim.api.nvim_create_autocmd('FileType', {
  group = augroup('wrap_spell'),
  pattern = { 'text', 'plaintex', 'typst', 'gitcommit', 'markdown' },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})

-- Fix conceallevel for json files
vim.api.nvim_create_autocmd({ 'FileType' }, {
  group = augroup('json_conceal'),
  pattern = { 'json', 'jsonc', 'json5' },
  callback = function()
    vim.opt_local.conceallevel = 0
  end,
})

-- Auto create dir when saving a file, in case some intermediate directory does not exist
vim.api.nvim_create_autocmd({ 'BufWritePre' }, {
  group = augroup('auto_create_dir'),
  callback = function(event)
    if event.match:match('^%w%w+:[\\/][\\/]') then
      return
    end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ':p:h'), 'p')
  end,
})

vim.api.nvim_create_autocmd({ 'BufRead', 'BufNewFile', 'BufEnter' }, {
  group = augroup('change_nx_config'),
  callback = function(event)
    local clients = vim.lsp.get_clients({ bufnr = event.buf })
    for _, client in ipairs(clients) do
      if client.name == Miszo.util.lsp.get_typescript_server() then
        Miszo.util.nx.adjust_config_for_nx(client, event.buf)
      end
    end
  end,
})

-- Quickfix refreshes replace buffer contents outside normal LSP edit tracking.
local function detach_quickfix_clients(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= 'quickfix' then
    return
  end
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    vim.lsp.buf_detach_client(bufnr, client.id)
  end
end

vim.api.nvim_create_autocmd('FileType', {
  group = augroup('quickfix-no-lsp'),
  pattern = 'qf',
  callback = function(event)
    detach_quickfix_clients(event.buf)
  end,
})

vim.api.nvim_create_autocmd('LspAttach', {
  group = augroup('lsp-attach'),
  callback = function(attach_event)
    if vim.bo[attach_event.buf].buftype == 'quickfix' then
      vim.schedule(function()
        detach_quickfix_clients(attach_event.buf)
      end)
      return
    end

    local client = vim.lsp.get_client_by_id(attach_event.data.client_id)

    local map = function(keys, func, desc)
      vim.keymap.set('n', keys, func, { buffer = attach_event.buf, desc = 'LSP: ' .. desc })
    end

    map('gl', vim.diagnostic.open_float, 'Open Diagnostic Float')

    local wk = require('which-key')
    wk.add({
      { '<leader>ci', Snacks.picker.lsp_config, desc = 'Lsp Info' },
      { 'gD', Snacks.picker.lsp_declarations, desc = 'Goto Declaration' },
      { 'gr', Snacks.picker.lsp_references, nowait = true, desc = 'References' },
      { 'gI', Snacks.picker.lsp_implementations, desc = 'Goto Implementation' },
      { 'gy', Snacks.picker.lsp_type_definitions, desc = 'Goto T[y]pe Definition' },
      {
        'gai',
        Snacks.picker.lsp_incoming_calls,
        desc = 'C[a]lls Incoming',
      },
      {
        'gao',
        Snacks.picker.lsp_outgoing_calls,
        desc = 'C[a]lls Outgoing',
      },
    })

    if client and client.name == Miszo.util.lsp.get_typescript_server() then
      local function ts_code_action(action)
        Miszo.util.lsp.code_action({
          apply = true,
          context = {
            only = { action },
            diagnostics = {},
          },
        })
      end

      Miszo.util.nx.adjust_config_for_nx(client, attach_event.buf)

      wk.add({
        {
          '<leader>cM',
          function()
            ts_code_action(Miszo.util.lsp.get_typescript_source_action('add_missing_imports'))
          end,
          desc = 'Add missing imports',
        },
        {
          '<leader>cu',
          function()
            ts_code_action(Miszo.util.lsp.get_typescript_source_action('remove_unused_imports'))
          end,
          desc = 'Remove unused imports',
        },
        {
          '<leader>cD',
          function()
            ts_code_action(Miszo.util.lsp.get_typescript_source_action('fix_all'))
          end,
          desc = 'Fix all diagnostics',
        },
      })
    end

    if client and client.name == Miszo.util.lsp.get_typescript_server() then
      client.commands['_typescript.moveToFileRefactoring'] = function(command, _ctx)
        ---@type string, string, lsp.Range
        local action, uri, range = unpack(command.arguments)

        local function move(newf)
          client:request(vim.lsp.protocol.Methods.workspace_executeCommand, {
            command = command.command,
            arguments = { action, uri, range, newf },
          })
        end

        local fname = vim.uri_to_fname(uri)
        client:request(vim.lsp.protocol.Methods.workspace_executeCommand, {
          command = 'typescript.tsserverRequest',
          arguments = {
            'getMoveToRefactoringFileSuggestions',
            {
              file = fname,
              startLine = range.start.line + 1,
              startOffset = range.start.character + 1,
              endLine = range['end'].line + 1,
              endOffset = range['end'].character + 1,
            },
          },
        }, function(_, result)
          ---@type string[]
          local files = result.body.files
          table.insert(files, 1, 'Enter new path...')
          vim.ui.select(files, {
            prompt = 'Select move destination:',
            format_item = function(f)
              return vim.fn.fnamemodify(f, ':~:.')
            end,
          }, function(f)
            if f and f:find('^Enter new path') then
              vim.ui.input({
                prompt = 'Enter move destination:',
                default = vim.fn.fnamemodify(fname, ':h') .. '/',
                completion = 'file',
              }, function(newf)
                return newf and move(newf)
              end)
            elseif f then
              move(f)
            end
          end)
        end)
      end

      wk.add({
        {
          '<leader>cV',
          function()
            client:request(
              vim.lsp.protocol.Methods.workspace_executeCommand,
              { command = 'typescript.selectTypeScriptVersion' }
            )
          end,
          desc = 'Select TS workspace version',
        },
      })
    end

    if client and client.server_capabilities.inlayHintProvider then
      vim.lsp.inlay_hint.enable(true, { bufnr = 0 })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_hover, attach_event.buf) then
      wk.add({
        {
          'K',
          vim.lsp.buf.hover,
          desc = 'Hover Documentation',
        },
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentSymbol, attach_event.buf) then
      wk.add({
        '<leader>ss',
        function()
          Snacks.picker.lsp_symbols({
            filter = Miszo.config.kind_filter,
            layout = { preset = 'vscode', preview = 'main' },
          })
        end,
        desc = 'LSP Symbols',
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.workspace_symbol, attach_event.buf) then
      wk.add({
        '<leader>sS',
        function()
          Snacks.picker.lsp_workspace_symbols({ filter = Miszo.config.kind_filter })
        end,
        desc = 'LSP Workspace Symbols',
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_definition, attach_event.buf) then
      wk.add({
        { 'gd', Snacks.picker.lsp_definitions, desc = 'Goto Definition' },
        {
          '<leader>V',
          '<cmd>vsplit | lua Snacks.picker.lsp_definitions()<cr>',
          desc = 'Goto Definition in Vertical Split',
        },
        {
          '<leader>H',
          '<cmd>split | lua Snacks.picker.lsp_definitions()<cr>',
          desc = 'Goto Definition in Horizontal Split',
        },
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_rename, attach_event.buf) then
      wk.add({
        { '<leader>cr', vim.lsp.buf.rename, desc = 'Rename symbol' },
      })
    end

    if
      client
      and client:supports_method(vim.lsp.protocol.Methods.workspace_didRenameFiles, attach_event.buf)
      and client:supports_method(vim.lsp.protocol.Methods.workspace_willRenameFiles, attach_event.buf)
    then
      wk.add({
        {
          '<leader>cR',
          Snacks.rename.rename_file(),
          desc = 'Rename File',
        },
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_codeAction, attach_event.buf) then
      wk.add({
        {
          '<leader>ca',
          Miszo.util.lsp.code_action,
          desc = 'Code Action',
        },
        {
          '<leader>cA',
          function()
            Miszo.util.lsp.code_action({
              apply = true,
              context = {
                only = { 'source.fixAll', 'source', 'source.fixAll.biome', 'source.biome' },
                diagnostics = {},
              },
            })
          end,
          desc = 'Source Action',
        },
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_codeLens, attach_event.buf) then
      wk.add({
        { '<leader>cc', vim.lsp.codelens.run, desc = 'Run Codelens', mode = { 'n', 'v' } },
        { '<leader>cC', vim.lsp.codelens.refresh, desc = 'Refresh & Display Codelens', mode = { 'n' } },
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_signatureHelp, attach_event.buf) then
      wk.add({
        {
          'gK',
          function()
            return vim.lsp.buf.signature_help()
          end,
          desc = 'Signature Help',
        },
        {
          '<c-k>',
          function()
            return vim.lsp.buf.signature_help()
          end,
          mode = 'i',
          desc = 'Signature Help',
        },
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, attach_event.buf) then
      wk.add({
        {
          ']]',
          function()
            Snacks.words.jump(vim.v.count1)
          end,
          desc = 'Next Reference',
        },
        {
          '[[',
          function()
            Snacks.words.jump(-vim.v.count1)
          end,
          desc = 'Prev Reference',
        },
        {
          '<a-n>',
          function()
            Snacks.words.jump(vim.v.count1, true)
          end,
          desc = 'Next Reference',
        },
        {
          '<a-p>',
          function()
            Snacks.words.jump(-vim.v.count1, true)
          end,
          desc = 'Prev Reference',
        },
      })

      if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_foldingRange) then
        local win = vim.api.nvim_get_current_win()
        vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
      end

      -- workaround for gopls not supporting semanticTokensProvider
      -- https://github.com/golang/go/issues/54531#issuecomment-1464982242
      if
        client
        and client.name == 'gopls'
        and client.config.init_options
        and client.config.init_options.semanticTokens
        and not client.server_capabilities.semanticTokensProvider
      then
        local semantic = client.config.capabilities.textDocument.semanticTokens
        client.server_capabilities.semanticTokensProvider = {
          full = true,
          legend = {
            tokenTypes = semantic.tokenTypes,
            tokenModifiers = semantic.tokenModifiers,
          },
          range = true,
        }
      end

      local highlight_augroup = augroup('lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = attach_event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        buffer = attach_event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      vim.api.nvim_create_autocmd('LspDetach', {
        group = augroup('lsp-detach'),
        callback = function(detach_event)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds({ group = highlight_augroup, buffer = detach_event.buf })
        end,
      })
    end
  end,
})

-- Disable the diagnostics in files from ther `/node_modules/` directory
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'javascript', 'typescript', 'javascriptreact', 'typescriptreact', 'vue', 'svelte', 'astro' },
  callback = function()
    if vim.fn.expand('%:p'):match('/node_modules/') then
      vim.diagnostic.enable(false)
    end
  end,
})

-- Autoformat autocmd
vim.api.nvim_create_autocmd('BufWritePre', {
  group = vim.api.nvim_create_augroup('miszo/format', {}),
  callback = function(event)
    Miszo.util.formatting.format({ buf = event.buf })
  end,
})

-- Manual format
vim.api.nvim_create_user_command('Format', function()
  Miszo.util.formatting.format({ force = true })
end, { desc = 'Format selection or buffer' })

-- Format info
vim.api.nvim_create_user_command('FormatInfo', function()
  Miszo.util.formatting.info()
end, { desc = 'Show info about the formatters for the current buffer' })

-- Handle file renames for LSP in Oil
vim.api.nvim_create_autocmd('User', {
  pattern = 'OilActionsPost',
  callback = function(event)
    if event.data.actions[1].type == 'move' then
      Snacks.rename.on_rename_file(event.data.actions[1].src_url, event.data.actions[1].dest_url)
    end
  end,
})

-- Auto toggle relative number
local number_augroup = augroup('numbertoggle', {})

local function set_relativenumber(is_relative)
  local is_insert_mode = vim.api.nvim_get_mode().mode == 'i'

  vim.opt_local.number = not is_relative or is_insert_mode or current_number
  vim.opt_local.relativenumber = is_relative and not is_insert_mode
end

--- Determine if the current buffer is excluded from line numbering
---@param buftype string|nil
---@param filetype string|nil
---@return boolean
local function is_excluded_from_linenumber(buftype, filetype)
  for _, bt in ipairs(Miszo.config.buftypes.excluded_from_line_numbering) do
    if buftype == bt then
      return true
    end
  end
  for _, ft in ipairs(Miszo.config.filetypes.excluded_from_line_numbering) do
    if filetype == ft then
      return true
    end
  end
  return false
end

vim.api.nvim_create_autocmd({ 'BufEnter', 'FocusGained', 'InsertLeave', 'CmdlineLeave', 'WinEnter' }, {
  pattern = '*',
  group = number_augroup,
  callback = function(args)
    local buftype = vim.bo[args.buf].buftype
    local filetype = vim.bo[args.buf].filetype
    if is_excluded_from_linenumber(buftype, filetype) then
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
      vim.opt_local.signcolumn = 'no'
    else
      vim.opt_local.signcolumn = 'yes'
      set_relativenumber(true)
    end

    if args.event == 'CmdlineLeave' then
      vim.cmd('redraw')
    end
  end,
})

vim.api.nvim_create_autocmd({ 'BufLeave', 'FocusLost', 'InsertEnter', 'CmdlineEnter', 'WinLeave' }, {
  pattern = '*',
  group = number_augroup,
  callback = function(args)
    local buftype = vim.bo[args.buf].buftype
    local filetype = vim.bo[args.buf].filetype
    if is_excluded_from_linenumber(buftype, filetype) then
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
      vim.opt_local.signcolumn = 'no'
    else
      vim.opt_local.signcolumn = 'yes'
      set_relativenumber(false)
    end

    if args.event == 'CmdlineEnter' then
      vim.cmd('redraw')
    end
  end,
})

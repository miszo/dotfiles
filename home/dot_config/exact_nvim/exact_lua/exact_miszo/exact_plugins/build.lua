-- Build steps that run after a plugin is installed or updated by vim.pack.
-- Required before vim.pack.add() so the first install also triggers them.

---@param cmd string[]
---@param name string
local function run(cmd, name)
  ---@param res vim.SystemCompleted
  local function report(res)
    local level = res.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
    local msg = res.code == 0 and 'done' or ('failed:\n' .. (res.stderr or ''))
    vim.notify(('%s: `%s` %s'):format(name, table.concat(cmd, ' '), msg), level, { title = 'vim.pack build' })
  end

  -- Headless runs (nvim_plugins_update) quit right after vim.pack.update(), which would kill
  -- background builds, so wait for them there.
  if #vim.api.nvim_list_uis() == 0 then
    report(vim.system(cmd, { text = true }):wait())
    return
  end
  vim.system(cmd, { text = true }, vim.schedule_wrap(report))
end

---@param data vim.event.packchanged.data
local function ensure_loaded(data)
  if not data.active then
    vim.cmd.packadd(data.spec.name)
  end
end

---@type table<string, fun(data: vim.event.packchanged.data)>
local hooks = {
  -- Parsers are built with the tree-sitter CLI. Install it synchronously: on a fresh machine,
  -- plugins/treesitter.lua installs the missing parsers right after this hook.
  ['nvim-treesitter'] = function(data)
    if vim.fn.executable('npm') ~= 1 then
      vim.notify('npm is not installed; install tree-sitter-cli manually', vim.log.levels.WARN)
    else
      local verb = vim.fn.executable('tree-sitter') == 1 and 'update' or 'install'
      local res = vim.system({ 'npm', verb, '-g', 'tree-sitter-cli' }, { text = true }):wait()
      if res.code ~= 0 then
        vim.notify('tree-sitter-cli ' .. verb .. ' failed:\n' .. (res.stderr or ''), vim.log.levels.ERROR)
      end
    end
    if data.kind == 'update' then
      ensure_loaded(data)
      vim.cmd('TSUpdate')
    end
  end,
  ['swagger-preview.nvim'] = function(data)
    run({ 'npm', 'install', '--prefix', data.path }, data.spec.name)
  end,
  ['gopher.nvim'] = function(data)
    ensure_loaded(data)
    pcall(vim.cmd, 'GoInstallDeps')
  end,
  ['godoc.nvim'] = function(data)
    if vim.fn.executable('go') == 1 then
      run({ 'go', 'install', 'github.com/lotusirous/gostdsym/stdsym@latest' }, data.spec.name)
    end
  end,
  ['op.nvim'] = function(data)
    run({ 'make', '-C', data.path, 'install' }, data.spec.name)
  end,
  ['nvim-quicktype'] = function(data)
    if vim.fn.executable('npm') == 1 then
      run({ 'npm', 'install', '-g', 'quicktype' }, data.spec.name)
    end
  end,
  ['mason.nvim'] = function(data)
    if data.kind == 'update' then
      ensure_loaded(data)
      pcall(vim.cmd, 'MasonUpdate')
    end
  end,
  -- Mermaid CLI renders diagrams for snacks.image.
  ['snacks.nvim'] = function(data)
    if vim.fn.executable('npm') ~= 1 then
      vim.notify('npm is not installed; skipping mermaid-cli for snacks.nvim', vim.log.levels.WARN)
      return
    end
    local verb = vim.fn.executable('mmdc') == 1 and 'update' or 'install'
    run({ 'npm', verb, '-g', '@mermaid-js/mermaid-cli' }, data.spec.name)
  end,
}

vim.api.nvim_create_autocmd('PackChanged', {
  group = vim.api.nvim_create_augroup('miszo.pack_build', { clear = true }),
  desc = 'Run plugin build steps',
  callback = function(ev)
    ---@type vim.event.packchanged.data
    local data = ev.data
    local hook = hooks[data.spec.name]
    if hook and (data.kind == 'install' or data.kind == 'update') then
      hook(data)
    end
  end,
})

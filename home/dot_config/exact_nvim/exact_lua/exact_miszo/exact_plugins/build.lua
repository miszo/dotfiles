-- Build steps that run after a plugin is installed or updated by vim.pack.
-- Required before vim.pack.add() so the first install also triggers them.

---@param cmd string[]
---@param name string
local function run(cmd, name)
  vim.system(cmd, { text = true }, function(res)
    local level = res.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
    local msg = res.code == 0 and 'done' or ('failed:\n' .. (res.stderr or ''))
    vim.schedule(function()
      vim.notify(('%s: `%s` %s'):format(name, table.concat(cmd, ' '), msg), level, { title = 'vim.pack build' })
    end)
  end)
end

---@type table<string, fun(data: vim.event.packchanged.data)>
local hooks = {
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

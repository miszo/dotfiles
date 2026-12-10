---@type vim.lsp.Config
return {
  cmd = { 'docker-compose-langserver', '--stdio' },
  -- Neovim gives compose files the 'yaml' filetype; attach only to files named like one.
  filetypes = { 'yaml' },
  root_dir = function(bufnr, on_dir)
    local path = vim.api.nvim_buf_get_name(bufnr)
    local name = vim.fs.basename(path)
    if name:match('^docker%-compose.*%.ya?ml$') or name:match('^compose.*%.ya?ml$') then
      on_dir(vim.fs.dirname(path))
    end
  end,
}

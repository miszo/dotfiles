local M = {}

function M.normalize_git_url(url)
  return url
end

if #vim.api.nvim_get_runtime_file('lua/miszo/util/local-overrides.lua', false) > 0 then
  M = vim.tbl_extend('force', M, require('miszo.util.local-overrides'))
end

return M

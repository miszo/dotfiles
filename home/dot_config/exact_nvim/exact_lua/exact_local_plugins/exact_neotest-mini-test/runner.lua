-- Loaded with --cmd into the Neovim that runs the tests (see init.lua). It limits mini.test to
-- the files and cases neotest asked for, and on exit writes each case's result as JSON to
-- $NEOTEST_MINI_TEST_RESULTS.

local results_path = assert(vim.env.NEOTEST_MINI_TEST_RESULTS, 'NEOTEST_MINI_TEST_RESULTS is not set')
local files = vim.json.decode(vim.env.NEOTEST_MINI_TEST_FILES)
local filter = vim.json.decode(vim.env.NEOTEST_MINI_TEST_FILTER) ---@type string[] case names below the file

local mini_test ---@type table?
local run_error ---@type string?

local function fail(err)
  run_error = tostring(err)
  io.stderr:write(run_error .. '\n')
  vim.cmd('cquit 1')
end

---@param case { desc: string[] }
local function in_filter(case)
  for i, name in ipairs(filter) do
    if tostring(case.desc[i + 1]) ~= name then
      return false
    end
  end
  return true
end

---@param module table
local function patch(module)
  if mini_test then
    return
  end
  mini_test = module
  local run = module.run
  module.run = function(opts)
    opts = vim.tbl_deep_extend('force', opts or {}, {
      collect = {
        find_files = function()
          return files
        end,
        filter_cases = in_filter,
      },
    })
    -- A test file that fails to load raises here; without exiting, the headless Neovim would wait forever.
    local ok, err = pcall(run, opts)
    if not ok then
      fail(err)
    end
  end
end

-- The project's init file or lazy.nvim's minit calls require('mini.test').setup(), which assigns
-- the MiniTest global. Patch its run() as soon as it appears, before the project calls it.
setmetatable(_G, {
  __newindex = function(t, key, value)
    rawset(t, key, value)
    if key == 'MiniTest' and type(value) == 'table' then
      patch(value)
      setmetatable(_G, nil)
    end
  end,
})

-- Entry point for projects whose tests/minimal_init.lua only sets mini.test up.
function _G.neotest_mini_test_run()
  local ok, err = pcall(function()
    local module = mini_test or rawget(_G, 'MiniTest') or require('mini.test')
    patch(module)
    module.run()
  end)
  if not ok then
    fail(err)
  end
end

vim.api.nvim_create_autocmd('VimLeavePre', {
  callback = function()
    local cases = {}
    for _, case in ipairs(mini_test and mini_test.current.all_cases or {}) do
      local exec = case.exec or {}
      cases[#cases + 1] = {
        desc = vim.tbl_map(tostring, case.desc),
        state = exec.state,
        fails = vim.tbl_map(tostring, exec.fails or {}),
        notes = vim.tbl_map(tostring, exec.notes or {}),
      }
    end
    local file = io.open(results_path, 'w')
    if file then
      file:write(vim.json.encode({ error = run_error, cases = cases }))
      file:close()
    end
  end,
})

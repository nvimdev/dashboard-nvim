-- From the repository root: nvim --headless --clean -i NONE -n --cmd 'set rtp^=.' -l tests/alternate_file.lua
-- Set DASHBOARD_TEST_CASE to empty-file, single-file or startup to exercise the other cases.
local api, fn = vim.api, vim.fn

vim.cmd('runtime plugin/dashboard.lua')
require('dashboard').setup()

local function switch_to_alternate()
  vim.cmd('normal! ' .. string.char(30)) -- Ctrl-6
end

local function edit(name)
  local path = fn.tempname() .. '-' .. name
  fn.writefile(name == 'empty.txt' and {} or { name }, path)
  vim.cmd('edit ' .. fn.fnameescape(path))
  return api.nvim_get_current_buf()
end

local function open_dashboard()
  vim.cmd('Dashboard')
  assert(vim.bo.filetype == 'dashboard', 'Dashboard did not open')
  return api.nvim_get_current_buf()
end

local case = vim.env.DASHBOARD_TEST_CASE or 'two-files'
if case == 'startup' then
  local original = api.nvim_get_current_buf()
  assert(open_dashboard() == original, 'Dashboard did not reuse the empty startup buffer')
  edit('first.txt')
  assert(fn.getline(1) == 'first.txt', 'Could not open a file from the startup Dashboard')
elseif case == 'single-file' then
  local first = edit('first.txt')
  open_dashboard()
  switch_to_alternate()
  assert(api.nvim_get_current_buf() == first, 'Ctrl-6 did not return to the only file')
  assert(fn.bufnr('#') == -1, 'Unexpected alternate file after leaving Dashboard')
else
  local first = edit('first.txt')
  local second = edit(case == 'empty-file' and 'empty.txt' or 'second.txt')
  assert(fn.bufnr('#') == first, 'Initial alternate file is not first.txt')

  local dashboard = open_dashboard()
  assert(dashboard ~= second, 'Dashboard reused a named file buffer')
  switch_to_alternate()
  assert(api.nvim_get_current_buf() == second, 'First Ctrl-6 did not return to the second file')
  assert(not api.nvim_buf_is_valid(dashboard), 'Dashboard did not wipe its buffer')
  switch_to_alternate()
  assert(api.nvim_get_current_buf() == first, 'Second Ctrl-6 did not return to the first file')
end

print('PASS ' .. case)

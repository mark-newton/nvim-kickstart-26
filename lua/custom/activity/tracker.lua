-- Autocmd-driven heartbeat tracking.
-- Emits a row on file switch, on save, and (throttled) on cursor activity.
local M = {}

local db = require('custom.activity.db')

local last_heartbeat = {} --[bufnr] = ts in seconds
local debounce_secs = 60
local group

local function should_skip(buf)
  -- only track real file buffers; skip nofile/quickfix/terminal/help/etc.
  if vim.bo[buf].buftype ~= '' then return true end
  if vim.api.nvim_buf_get_name(buf) == '' then return true end
  return false
end

local function project_for(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  local root = vim.fs.root(path, { '.git' })
  if root then return vim.fs.basename(root) end
  return vim.fs.basename(vim.fs.dirname(path))
end

local function emit(buf, is_write)
  if should_skip(buf) then return end
  local now = os.time()
  if not is_write then
    local last = last_heartbeat[buf] or 0
    if now - last < debounce_secs then return end
  end
  local pos = vim.api.nvim_win_get_cursor(0)
  db.insert({
    ts = now,
    entity = vim.api.nvim_buf_get_name(buf),
    project = project_for(buf),
    language = vim.bo[buf].filetype,
    line_count = vim.api.nvim_buf_line_count(buf),
    cursor_line = pos[1],
    cursor_col = pos[2],
    is_write = is_write and 1 or 0,
  })
  last_heartbeat[buf] = now
end

function M.start(opts)
  opts = opts or {}
  debounce_secs = opts.debounce_secs or 60
  group = vim.api.nvim_create_augroup('custom-activity', { clear = true })
  vim.api.nvim_create_autocmd('BufEnter', {
    group = group,
    callback = function(e) emit(e.buf, false) end,
  })
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = group,
    callback = function(e) emit(e.buf, true) end,
  })
  vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
    group = group,
    callback = function(e) emit(e.buf, false) end,
  })
  vim.api.nvim_create_autocmd('VimLeavePre', {
    group = group,
    callback = function() db.close() end,
  })
end

return M

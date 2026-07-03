-- SQLite layer for the activity tracker.
-- Uses kkharji/sqlite.lua (LuaJIT FFI to the system libsqlite3).
local M = {}

local sqlite = require('sqlite')
local conn

-- Each statement is run separately: sqlite.lua's eval handles one statement.
local SCHEMA = {
  [[CREATE TABLE IF NOT EXISTS heartbeats (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  ts          REAL NOT NULL,
  entity      TEXT NOT NULL,
  project     TEXT,
  language    TEXT,
  line_count  INTEGER,
  cursor_line INTEGER,
  cursor_col  INTEGER,
  is_write    INTEGER DEFAULT 0
)]],
  'CREATE INDEX IF NOT EXISTS idx_heartbeats_ts      ON heartbeats(ts)',
  'CREATE INDEX IF NOT EXISTS idx_heartbeats_project ON heartbeats(project)',
  'CREATE INDEX IF NOT EXISTS idx_heartbeats_entity  ON heartbeats(entity)',
}

function M.setup(path)
  conn = sqlite.new(path)
  conn:open()
  for _, stmt in ipairs(SCHEMA) do
    conn:eval(stmt)
  end
end

function M.insert(row)
  if not conn then return end
  conn:insert('heartbeats', row)
end

-- Run a raw SQL statement and return rows (for SELECTs) or {} if none.
function M.eval(sql)
  if not conn then return {} end
  local res = conn:eval(sql)
  if type(res) == 'table' then return res end
  return {}
end

function M.close()
  if conn then
    conn:close()
    conn = nil
  end
end

return M

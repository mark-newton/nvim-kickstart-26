-- Telescope dashboard for the activity tracker.
-- Invoke via the :Activity command (registered in init.lua).
--   :Activity              -> today
--   :Activity today
--   :Activity yesterday
--   :Activity 2025-07-01
local M = {}

local db = require('custom.activity.db')

local NOMINAL = 60 -- secs credited to an isolated / trailing heartbeat
local IDLE = 300 -- gap (secs) above which the user is considered idle

local function format_duration(secs)
  secs = math.floor(tonumber(secs) or 0)
  local m = math.floor(secs / 60)
  local h = math.floor(m / 60)
  m = m % 60
  if h > 0 then return ('%dh %dm'):format(h, m) end
  if m > 0 then return ('%dm'):format(m) end
  return '<1m'
end

-- Parse "today" | "yesterday" | "YYYY-MM-DD" into (start_of_day_epoch, label).
-- On bad input returns (nil, errmsg).
local function parse_date(arg)
  arg = vim.trim(arg or '')
  local now = os.time()
  local function sod(t)
    return os.time { year = t.year, month = t.month, day = t.day, hour = 0, min = 0, sec = 0 }
  end
  if arg == '' or arg == 'today' then
    return sod(os.date('*t', now)), 'today'
  elseif arg == 'yesterday' then
    return sod(os.date('*t', now - 86400)), 'yesterday'
  end
  local y, mo, d = arg:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
  if not y then
    return nil, 'invalid date: ' .. arg .. ' (use today|yesterday|YYYY-MM-DD)'
  end
  return os.time { year = tonumber(y), month = tonumber(mo), day = tonumber(d), hour = 0, min = 0, sec = 0 }, arg
end

local function project_sql(start, stop)
  return ([[
WITH ordered AS (
  SELECT project, ts,
         LEAD(ts) OVER (ORDER BY ts) - ts AS next_gap
  FROM heartbeats
  WHERE ts >= %d AND ts < %d
)
SELECT
  COALESCE(project, '(no project)') AS project,
  SUM(CASE WHEN next_gap IS NULL THEN %d
           WHEN next_gap > %d THEN %d
           ELSE next_gap END) AS secs,
  COUNT(*) AS beats
FROM ordered
GROUP BY project
ORDER BY secs DESC;
]]):format(start, stop, NOMINAL, IDLE, NOMINAL)
end

local function file_sql(start, stop, project)
  local p = project:gsub("'", "''")
  return ([[
WITH ordered AS (
  SELECT entity, ts,
         LEAD(ts) OVER (ORDER BY ts) - ts AS next_gap
  FROM heartbeats
  WHERE ts >= %d AND ts < %d AND COALESCE(project, '(no project)') = '%s'
)
SELECT
  entity,
  SUM(CASE WHEN next_gap IS NULL THEN %d
           WHEN next_gap > %d THEN %d
           ELSE next_gap END) AS secs,
  COUNT(*) AS beats
FROM ordered
GROUP BY entity
ORDER BY secs DESC;
]]):format(start, stop, p, NOMINAL, IDLE, NOMINAL)
end

local function bar(secs, max_secs)
  return string.rep('█', math.max(1, math.floor((tonumber(secs) or 0) / max_secs * 20)))
end

local function pick_files(project, rows, label, start, stop)
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local max_secs = 1
  for _, r in ipairs(rows) do
    if (tonumber(r.secs) or 0) > max_secs then max_secs = tonumber(r.secs) end
  end
  pickers.new({}, {
    prompt_title = ('%s — %s'):format(project, label),
    finder = finders.new_table {
      results = rows,
      entry_maker = function(r)
        return {
          value = r,
          display = ('%-52s %s  %5s  (%d)'):format(r.entity, bar(r.secs, max_secs), format_duration(r.secs), r.beats),
          ordinal = r.entity,
        }
      end,
    },
    sorter = conf.generic_sorter {},
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local sel = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if sel then vim.cmd.edit(sel.value.entity) end
      end)
      return true
    end,
  }):find()
end

local function pick_projects(rows, label, start, stop)
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local max_secs, total = 1, 0
  for _, r in ipairs(rows) do
    total = total + (tonumber(r.secs) or 0)
    if (tonumber(r.secs) or 0) > max_secs then max_secs = tonumber(r.secs) end
  end
  pickers.new({}, {
    prompt_title = ('Activity %s — total %s'):format(label, format_duration(total)),
    finder = finders.new_table {
      results = rows,
      entry_maker = function(r)
        return {
          value = r,
          display = ('%-28s %s  %5s  (%3d beats)'):format(r.project, bar(r.secs, max_secs), format_duration(r.secs), r.beats),
          ordinal = r.project,
        }
      end,
    },
    sorter = conf.generic_sorter {},
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local sel = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if sel then
          local files = db.eval(file_sql(start, stop, sel.value.project))
          if files and #files > 0 then
            pick_files(sel.value.project, files, label, start, stop)
          else
            vim.notify(('No files for %s on %s'):format(sel.value.project, label), vim.log.levels.INFO)
          end
        end
      end)
      return true
    end,
  }):find()
end

function M.open(arg)
  local start, label = parse_date(arg)
  if not start then
    vim.notify(label, vim.log.levels.ERROR)
    return
  end
  local stop = start + 86400
  local rows = db.eval(project_sql(start, stop))
  if not rows or #rows == 0 then
    vim.notify(('No activity recorded for %s'):format(label), vim.log.levels.INFO)
    return
  end
  pick_projects(rows, label, start, stop)
end

return M

-- Entry point for the local activity tracker.
-- Usage:  require('custom.activity').setup {}
local M = {}

local db = require('custom.activity.db')
local tracker = require('custom.activity.tracker')

function M.setup(opts)
  opts = opts or {}
  local path = opts.db_path or (vim.fn.stdpath('data') .. '/activity.db')
  db.setup(path)
  tracker.start({ debounce_secs = opts.debounce_secs })

  vim.api.nvim_create_user_command('Activity', function(o)
    require('custom.activity.dashboard').open(o.args)
  end, {
    nargs = '?',
    complete = function()
      return { 'today', 'yesterday' }
    end,
    desc = 'Show coding activity for a date (today|yesterday|YYYY-MM-DD)',
  })
end

-- Exposed so a future dashboard module can query the connection.
M.db = db

return M

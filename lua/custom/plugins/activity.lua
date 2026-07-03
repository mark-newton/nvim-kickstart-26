-- Local coding-activity tracker (WakaTime-style) backed by SQLite.
-- Records per-file heartbeats to ~/.local/share/nvim/activity.db for a
-- future local dashboard. Runs alongside the wakatime plugin in timer.lua.
vim.pack.add({
  'https://github.com/kkharji/sqlite.lua',
})

require('custom.activity').setup({})

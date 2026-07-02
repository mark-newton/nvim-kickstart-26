vim.pack.add { 'https://github.com/lewis6991/gitsigns.nvim' }
require('gitsigns').setup()

local gs = require 'gitsigns'
local map = vim.keymap.set

-- Navigation
map('n', ']c', function()
  if vim.wo.diff then
    vim.cmd.normal { ']c', bang = true }
  else
    gs.nav_hunk 'next'
  end
end, { desc = 'Jump to next git [c]hange' })

map('n', '[c', function()
  if vim.wo.diff then
    vim.cmd.normal { '[c', bang = true }
  else
    gs.nav_hunk 'prev'
  end
end, { desc = 'Jump to previous git [c]hange' })

map('v', '<leader>gs', function() gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = '[g]it [s]tage hunk' })
map('v', '<leader>gr', function() gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = '[g]it [r]eset hunk' })

map('n', '<leader>gs', gs.stage_hunk, { desc = '[g]it [s]tage hunk' })
map('n', '<leader>gr', gs.reset_hunk, { desc = '[g]it [s]tage hunk' })
map('n', '<leader>gS', gs.stage_buffer, { desc = '[g]it [s]tage buffer' })
map('n', '<leader>gR', gs.reset_buffer, { desc = '[g]it [r]eset buffer' })
map('n', '<leader>gp', gs.preview_hunk, { desc = '[g]it [p]review hunk' })
map('n', '<leader>gb', function() gs.blame_line { full = true } end, { desc = '[g]it [b]lame line' })
map('n', '<leader>gd', gs.diffthis, { desc = '[g]it [d]iff this' })
map('n', '<leader>gB', gs.toggle_current_line_blame, { desc = '[g]it [b]lame toggle' })
map('n', '<leader>gw', gs.toggle_word_diff, { desc = '[g]it [w]ord diff toggle' })
map('n', '<leader>gq', function() gs.setqflist 'all' end, { desc = '[g]it hunk [q]uickfix list (all files in repo)' })

-- Text object
map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", { desc = "Gitsigns select hunk" })

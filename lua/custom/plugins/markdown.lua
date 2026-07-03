vim.pack.add({
  "https://github.com/MeanderingProgrammer/render-markdown.nvim",
})

require("render-markdown").setup({
  anti_conceal = { enabled = false },
  heading = {
    width = "block",
    sign = false,
  },
  code = {
    width = "block",
    border = "thin",
    sign = false,
  },
  sign = { enabled = false },
})

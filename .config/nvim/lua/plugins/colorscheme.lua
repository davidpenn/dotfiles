return {
  "catppuccin/nvim",
  name = "catppuccin", -- the repo is named "nvim", so give the plugin a usable name
  lazy = false, -- load at startup, since it is the main colorscheme
  priority = 1000, -- load before all other start plugins
  config = function()
    require("catppuccin").setup({
      transparent_background = true, -- leave Normal's bg unset so the terminal's background shows through
    })
    vim.cmd.colorscheme("catppuccin-mocha")
  end,
}

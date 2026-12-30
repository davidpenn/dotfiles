return {
  "obsidian-nvim/obsidian.nvim",
  version = "*",
  dependencies = { "nvim-telescope/telescope.nvim" },
  ft = "markdown",
  cmd = "Obsidian",
  opts = {
    legacy_commands = false,
    workspaces = {
      { name = "notes", path = "~/Documents/Notes" },
      { name = "securityscorecard", path = "~/Documents/SecurityScorecard" },
    },
    picker = { name = "telescope.nvim" },
  },
}

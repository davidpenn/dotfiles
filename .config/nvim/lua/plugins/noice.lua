return {
  "folke/noice.nvim",
  event = "VeryLazy",
  dependencies = { "MunifTanjim/nui.nvim" },
  opts = {
    cmdline = { view = "cmdline" },
    presets = {
      long_message_to_split = true,
    },
    routes = {
      {
        filter = { event = "msg_show", kind = { "list_cmd", "shell_cmd", "shell_out", "shell_err", "shell_ret" } },
        view = "messages",
      },
    },
  },
}

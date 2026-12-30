return {
  "folke/noice.nvim",
  event = "VeryLazy",
  dependencies = { "MunifTanjim/nui.nvim" },
  opts = {
    presets = {
      command_palette = true,
      long_message_to_split = true,
    },
    routes = {
      { filter = { event = "msg_show", kind = "list_cmd" }, view = "messages" },
    },
  },
}

-- Explorador de archivos (Snacks) anclado a la derecha
return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            layout = { layout = { position = "right" } },
          },
          projects = {
            projects = { vim.fn.expand("~/Documents/Obsidian") },
          },
        },
      },
    },
  },
}

return {
  {
    "rafamadriz/friendly-snippets",
    enabled = false,
  },
  {
    "mason-org/mason.nvim",
    enabled = false,
  },
  {
    "mason-org/mason-lspconfig.nvim",
    enabled = false,
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      inlay_hints = { enabled = false },
      diagnostics = {
        virtual_text = {
          severity = { min = vim.diagnostic.severity.WARN },
        },
      },
    },
  },
}

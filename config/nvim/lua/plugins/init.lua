-- On Windows tree-sitter-cli builds parsers with MSVC (cl.exe) unless CC is set.
-- Use the gcc that the bootstrap installs when cl.exe isn't available.
if vim.fn.has "win32" == 1 and not vim.env.CC
  and vim.fn.executable "cl" == 0 and vim.fn.executable "gcc" == 1 then
  vim.env.CC = "gcc"
end

return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre", -- format on save
    opts = require "configs.conform",
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- Auto-install LSP servers, formatters & linters via Mason
  {
    "williamboman/mason.nvim",
    opts = {
      ensure_installed = {
        -- LSP servers
        "lua-language-server",
        "pyright",
        "gopls",
        -- Formatters
        "stylua", -- lua
        "black", -- python
        "isort", -- python imports
        "gofumpt", -- go
        "goimports", -- go imports
      },
    },
  },

  -- Treesitter parsers for these languages
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "lua", "luadoc", "vim", "vimdoc",
        "python", "go", "gomod", "gosum",
      },
    },
  },

  -- test new blink
  -- { import = "nvchad.blink.lazyspec" },

  -- {
  -- 	"nvim-treesitter/nvim-treesitter",
  -- 	opts = {
  -- 		ensure_installed = {
  -- 			"vim", "lua", "vimdoc",
  --      "html", "css"
  -- 		},
  -- 	},
  -- },
}

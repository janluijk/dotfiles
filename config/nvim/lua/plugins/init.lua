local cmp = require('cmp')

local plugins = {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    opts = require "configs.conform",
  },

  {
    "williamboman/mason.nvim",
    opts = {
      ensure_installed = {
        "rust-analyzer",
        "codelldb",
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },
  {
    "hrsh7th/nvim-cmp",
    opts = {
      experimental = {
        ghost_text = false,
      },
      window = {
        completion = cmp.config.window.bordered(),
        documentation = cmp.config.window.bordered(),
      },
      sources = require("cmp").config.sources {
        { name = "nvim_lsp", max_item_count = 3 },
        { name = "luasnip", max_item_count = 3 },
        { name = "path", max_item_count = 3 },
        { name = "buffer", max_item_count = 3 },
      },
    },
  },
  {
    "mfussenegger/nvim-dap",
    config = function()
      local dap, dapui = require "dap", require "dapui"
      dap.listeners.before.attach.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.launch.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated.dapui_config = function()
        dapui.close()
      end
      dap.listeners.before.event_exited.dapui_config = function()
        dapui.close()
      end
    end,
  },
  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
    config = function()
      require("dapui").setup()
    end,
  },
  {
    "saecki/crates.nvim",
    ft = { "toml" },
    config = function()
      require("crates").setup {
        completion = {
          cmp = {
            enabled = true,
          },
        },
      }
      require("cmp").setup.buffer {
        sources = { { name = "crates" } },
      }
    end,
  },
  {
    "theHamsta/nvim-dap-virtual-text",
    lazy = false,
    config = function(_, opts)
      require("nvim-dap-virtual-text").setup()
    end,
  },
  {
    "mrcjkb/rustaceanvim",
    version = "^6",
    lazy = false,
    init = function()
      vim.g.rustaceanvim = {
        server = {
          settings = {
            ["rust-analyzer"] = {
              cargo = {
                allFeatures = true,
              },
              diagnostics = {
                styleLints = {
                  enable = true,
                },
              },
              completion = {
                autoimport = {
                  enable = true,
                },
              },
              imports = {
                granularity = {
                  group = "module",
                },
                prefix = "self",
              },
            },
          },
        },
      }
    end,
  },
  {
    "coder/claudecode.nvim",
    lazy = false,
    config = true,
  },
  {
    "folke/which-key.nvim",
    opts = {
      -- Only show explicitly defined spec entries, hide auto-discovered keymaps
      filter = function(mapping)
        return mapping.noremap == nil
      end,
      plugins = {
        marks = false,
        registers = false,
        spelling = { enabled = false },
        presets = {
          operators = false,
          motions = false,
          text_objects = false,
          windows = false,
          nav = false,
          z = false,
          g = false,
        },
      },
      spec = {
        -- AI / Claude
        { "<leader>a", group = "AI/Claude" },
        { "<leader>ac", desc = "Toggle Claude" },
        { "<leader>af", desc = "Focus Claude" },
        { "<leader>as", desc = "Send to Claude", mode = "v" },
        { "<leader>ab", desc = "Add buffer to Claude" },
        { "<leader>aa", desc = "Accept diff" },
        { "<leader>ad", desc = "Deny diff" },

        -- LSP
        { "<leader>l", group = "LSP" },
        { "<leader>la", desc = "Code action" },
        { "<leader>lr", desc = "Restart LSP" },
        { "<leader>ld", desc = "Refresh diagnostics" },

        -- Rename
        { "<leader>r", group = "Rename" },
        { "<leader>rn", desc = "Rename in project (LSP)" },
        { "<leader>rf", desc = "Rename in file" },
        { "<leader>rs", desc = "Rename in selection", mode = "v" },

        -- Find / Search
        { "<leader>f", group = "Find" },
        { "<leader>fw", desc = "Search in project" },
        { "<leader>ff", desc = "Find file" },

        -- File explorer
        { "<leader>e", desc = "Toggle explorer" },

        -- Buffers
        { "<leader>b", desc = "New buffer" },
        { "<leader>x", desc = "Close buffer" },

        -- General
        { "<leader>c", desc = "Close all" },
        { "<leader>W", desc = "Save all" },
        { "<leader>/", desc = "Toggle comment" },
        { "<leader>th", desc = "Change theme" },

        -- Window resize (Ctrl+w)
        { "<C-w>", group = "Window" },
        { "<C-w>>", desc = "Increase width" },
        { "<C-w><", desc = "Decrease width" },
        { "<C-w>=", desc = "Equalize splits" },
        { "<C-w>+", desc = "Increase height" },
        { "<C-w>-", desc = "Decrease height" },

        -- Terminal
        { "<C-x>", desc = "Escape terminal mode", mode = "t" },
      },
    },
  },
}

return plugins

return {
  -- Shane Paulus colorscheme (converted from IntelliJ Shane_Paulus_Theme.icls)
  {
    name = "shane_paulus",
    dir = vim.fn.stdpath("config"),
    priority = 1000,
    config = function()
      vim.cmd.colorscheme("shane_paulus")
    end,
  },

  -- Icons (dependency for neo-tree, lualine, bufferline, etc.)
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- UI component library (dependency for noice, neo-tree)
  { "MunifTanjim/nui.nvim", lazy = true },

  -- Notification system
  {
    "rcarriga/nvim-notify",
    lazy = true,
    opts = {
      timeout = 3000,
      render = "default",
      stages = "fade",
      background_colour = "#222222",
      max_height = function() return math.floor(vim.o.lines * 0.75) end,
      max_width  = function() return math.floor(vim.o.columns * 0.75) end,
    },
    config = function(_, opts)
      local notify = require("notify")
      notify.setup(opts)
      vim.notify = notify
    end,
  },

  -- Enhanced cmdline / search / notification UI (IntelliJ-like floating inputs)
  {
    "folke/noice.nvim",
    event = "VeryLazy",
    dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
    opts = {
      lsp = {
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
          ["cmp.entry.get_documentation"] = true,
        },
        signature = { enabled = false },
      },
      presets = {
        bottom_search = true,
        command_palette = true,
        long_message_to_split = true,
        lsp_doc_border = true,
      },
    },
  },

  -- Status line with custom Shane Paulus palette
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = function()
      local sp = {
        normal   = { a = { fg = "#222222", bg = "#a7ec21", gui = "bold" },
                     b = { fg = "#cfbfad", bg = "#3C3F41" },
                     c = { fg = "#cfbfad", bg = "#26292B" } },
        insert   = { a = { fg = "#222222", bg = "#20c9fb", gui = "bold" },
                     b = { fg = "#cfbfad", bg = "#3C3F41" },
                     c = { fg = "#cfbfad", bg = "#26292B" } },
        visual   = { a = { fg = "#222222", bg = "#c48cff", gui = "bold" },
                     b = { fg = "#cfbfad", bg = "#3C3F41" },
                     c = { fg = "#cfbfad", bg = "#26292B" } },
        replace  = { a = { fg = "#222222", bg = "#ff007f", gui = "bold" },
                     b = { fg = "#cfbfad", bg = "#3C3F41" },
                     c = { fg = "#cfbfad", bg = "#26292B" } },
        command  = { a = { fg = "#222222", bg = "#f7c070", gui = "bold" },
                     b = { fg = "#cfbfad", bg = "#3C3F41" },
                     c = { fg = "#cfbfad", bg = "#26292B" } },
        inactive = { a = { fg = "#808080", bg = "#26292B" },
                     b = { fg = "#808080", bg = "#26292B" },
                     c = { fg = "#808080", bg = "#26292B" } },
      }
      return {
        options = {
          theme = sp,
          globalstatus = true,
          disabled_filetypes = { statusline = { "dashboard", "alpha", "starter" } },
          component_separators = "|",
          section_separators = { left = "", right = "" },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff", "diagnostics" },
          lualine_c = { { "filename", path = 1 } },
          lualine_x = { "encoding", "fileformat", "filetype" },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
      }
    end,
  },

  -- Buffer tabs (IntelliJ editor tabs)
  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = (function()
      local keys = {
        { "<C-Tab>",   "<cmd>BufferLineCycleNext<cr>", desc = "Next buffer (Ctrl+Tab)" },
        { "<C-S-Tab>", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev buffer (Ctrl+Shift+Tab)" },
        -- Alt+Left/Right: move to the tab on the left/right (IntelliJ editor tabs)
        { "<A-Left>",  "<cmd>BufferLineCyclePrev<cr>", desc = "Tab on the left (Alt+Left)" },
        { "<A-Right>", "<cmd>BufferLineCycleNext<cr>", desc = "Tab on the right (Alt+Right)" },
        { "<C-F4>", function() Snacks.bufdelete() end, mode = { "n", "i" }, desc = "Close buffer (Ctrl+F4)" },
        { "<C-q>",  function() Snacks.bufdelete() end, mode = { "n", "i" }, desc = "Close buffer (Ctrl+Q)" },
      }
      if require("config.util").is_mac() then
        -- mac IntelliJ: ⌘W → Close tab
        table.insert(keys, { "<D-w>", function() Snacks.bufdelete() end, desc = "Close buffer (⌘W)" })
      end
      return keys
    end)(),
    opts = {
      options = {
        mode = "buffers",
        numbers = "none",
        close_command = function(n) Snacks.bufdelete(n) end,
        right_mouse_command = function(n) Snacks.bufdelete(n) end,
        diagnostics = "nvim_lsp",
        diagnostics_indicator = function(_, _, diag)
          local icons = { error = " ", warning = " " }
          return (diag.error and icons.error .. diag.error .. " " or "")
            .. (diag.warning and icons.warning .. diag.warning or "")
        end,
        offsets = {
          {
            filetype = "neo-tree",
            text = "File Explorer",
            highlight = "Directory",
            text_align = "left",
          },
        },
        show_buffer_close_icons = true,
        show_close_icon = false,
        separator_style = "thin",
      },
    },
  },

  -- Indent guides (IntelliJ indent visualization)
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = "BufReadPost",
    opts = {
      indent = { char = "│", tab_char = "│" },
      scope = { enabled = true, show_start = false, show_end = false },
      exclude = {
        filetypes = { "help", "alpha", "dashboard", "neo-tree", "Trouble",
                      "lazy", "mason", "notify" },
      },
    },
  },

  -- Smooth caret (IntelliJ 2026.1 "Snappy" mode): cursor jumps glide briefly
  -- but land almost instantly, so typing never feels delayed.
  {
    "sphamba/smear-cursor.nvim",
    event = "VeryLazy",
    opts = {
      stiffness = 0.8,
      trailing_stiffness = 0.6,
      -- Typing: softer, so the one-column glide per keystroke is visible
      -- (at 0.7 it finished before you could see it). IntelliJ glides it too.
      stiffness_insert_mode = 0.5,
      trailing_stiffness_insert_mode = 0.5,
      damping = 0.95,
      damping_insert_mode = 0.95,
      distance_stop_animating = 0.5,
      -- Smoothness: redraw at ~140fps instead of 60, and draw sub-cell
      -- shapes (Ghostty renders legacy computing symbols natively) so the
      -- insert-mode bar glides between columns instead of stepping.
      time_interval = 7,
      legacy_computing_symbols_support = true,
      legacy_computing_symbols_support_vertical_bars = true,
      distance_stop_animating_vertical_bar = 0.1,
    },
  },
}

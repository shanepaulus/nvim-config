-- mode "t" included on file-navigation keys so they still work with focus
-- inside a terminal buffer (toggleterm, Maven/Gradle floats, Claude Code panel)
local keys = {
  -- Find file (Ctrl+P — Ctrl+Shift+N is intercepted by the terminal)
  { "<C-p>", "<cmd>Telescope find_files<cr>",
    mode = { "n", "i", "t" }, desc = "Find file (Ctrl+P)" },
  -- IntelliJ: Ctrl+Shift+N → Find File (kept for terminals that pass it through)
  { "<C-S-n>", "<cmd>Telescope find_files<cr>",
    mode = { "n", "i", "t" }, desc = "Find file (Ctrl+Shift+N)" },
  -- IntelliJ: Ctrl+Shift+F → Search in project.
  -- Ctrl+F also bound to the same action: without the Kitty keyboard
  -- protocol (or an equivalent CSI-u mode), a terminal can't distinguish
  -- Ctrl+Shift+F from Ctrl+F at the protocol level — both send the same
  -- byte — so most default Linux terminals (GNOME Terminal, xterm, etc.)
  -- deliver Ctrl+Shift+F to Neovim as plain <C-f>. Binding both means it
  -- works everywhere: capable terminals (Kitty/WezTerm/Alacritty) hit
  -- <C-S-f>, everything else hits <C-f> — same fix pattern as Ctrl+P
  -- covering for Ctrl+Shift+N above. Ctrl+F is otherwise unused here.
  { "<C-S-f>", "<cmd>Telescope live_grep<cr>",
    mode = { "n", "i", "t" }, desc = "Search in project (Ctrl+Shift+F)" },
  { "<C-f>", "<cmd>Telescope live_grep<cr>",
    mode = { "n", "i", "t" }, desc = "Search in project (Ctrl+F, terminals that swallow Shift)" },
  -- Try themes with live preview (Enter applies for this session only;
  -- the default stays shane_paulus, set in lua/plugins/ui.lua)
  { "<leader>uc", "<cmd>Telescope colorscheme enable_preview=true<cr>",
    desc = "Try a theme (live preview)" },
  -- IntelliJ: Ctrl+E → Recent files
  { "<C-e>", "<cmd>Telescope oldfiles<cr>",
    mode = { "n", "i", "t" }, desc = "Recent files (Ctrl+E)" },
  -- IntelliJ: Ctrl+Shift+O → Go to symbol (workspace)
  { "<C-S-o>", "<cmd>Telescope lsp_dynamic_workspace_symbols<cr>",
    mode = { "n", "i" }, desc = "Go to symbol (Ctrl+Shift+O)" },
  -- IntelliJ: Ctrl+N → Go to class (document symbols)
  { "<C-n>", "<cmd>Telescope lsp_document_symbols<cr>",
    mode = { "n" }, desc = "Document symbols (Ctrl+N)" },
  -- Git files
  { "<leader>fg", "<cmd>Telescope git_files<cr>",        desc = "Git files" },
  -- Grep current word
  { "<leader>fw", "<cmd>Telescope grep_string<cr>",      desc = "Grep word under cursor" },
  -- Command history
  { "<leader>fc", "<cmd>Telescope command_history<cr>",  desc = "Command history" },
  -- Buffers
  { "<leader>fb", "<cmd>Telescope buffers<cr>",          desc = "Open buffers" },
  -- Diagnostics
  { "<leader>fd", "<cmd>Telescope diagnostics<cr>",      desc = "Diagnostics" },
}

-- mac IntelliJ equivalents (stock macOS keymap)
if require("config.util").is_mac() then
  vim.list_extend(keys, {
    -- mac IntelliJ: ⇧⌘O → Go to File
    { "<D-S-o>", "<cmd>Telescope find_files<cr>",
      mode = { "n", "i", "t" }, desc = "Find file (⇧⌘O)" },
    -- mac IntelliJ: ⌘E → Recent files
    { "<D-e>", "<cmd>Telescope oldfiles<cr>",
      mode = { "n", "i", "t" }, desc = "Recent files (⌘E)" },
    -- mac IntelliJ: ⇧⌘F → Search in project
    { "<D-S-f>", "<cmd>Telescope live_grep<cr>",
      mode = { "n", "i", "t" }, desc = "Search in project (⇧⌘F)" },
    -- mac IntelliJ: ⌥⌘O → Go to symbol (workspace)
    { "<D-A-o>", "<cmd>Telescope lsp_dynamic_workspace_symbols<cr>",
      mode = { "n", "i" }, desc = "Go to symbol (⌥⌘O)" },
  })
end

return {
  {
    "nvim-telescope/telescope.nvim",
    version = "^0.2.0", -- 0.1.x calls nvim-treesitter master APIs removed on main
    dependencies = {
      "nvim-lua/plenary.nvim",
      {
        "nvim-telescope/telescope-fzf-native.nvim",
        build = "make",
        cond = function() return vim.fn.executable("make") == 1 end,
      },
      "nvim-telescope/telescope-ui-select.nvim",
    },
    keys = keys,
    init = function()
      -- Code actions (Alt+Enter) etc. go through vim.ui.select. The builtin
      -- falls back to inputlist(), which noice renders as a "Confirm" popup
      -- that ignores typed numbers. Load Telescope on first use and let its
      -- ui-select extension replace this stub.
      vim.ui.select = function(...)
        require("lazy").load({ plugins = { "telescope.nvim" } })
        return vim.ui.select(...)
      end
    end,
    opts = {
      defaults = {
        prompt_prefix = " ",
        selection_caret = " ",
        path_display = { "smart" },
        sorting_strategy = "ascending",
        layout_strategy = "horizontal",
        layout_config = {
          horizontal = {
            prompt_position = "top",
            preview_width = 0.55,
            results_width = 0.8,
          },
          width = 0.87,
          height = 0.80,
          preview_cutoff = 120,
        },
        file_ignore_patterns = {
          "%.git/", "node_modules/", "target/", "build/",
          "%.class$", "%.jar$", "%.war$", "%.ear$",
        },
        mappings = {
          i = {
            ["<C-k>"] = "move_selection_previous",
            ["<C-j>"] = "move_selection_next",
            ["<esc>"] = "close",
            ["<C-u>"] = false,
            ["<C-d>"] = false,
          },
        },
      },
      extensions = {
        fzf = {
          fuzzy = true,
          override_generic_sorter = true,
          override_file_sorter = true,
          case_mode = "smart_case",
        },
      },
    },
    config = function(_, opts)
      local telescope = require("telescope")
      -- Small popup at the cursor, like IntelliJ's Alt+Enter menu.
      opts.extensions["ui-select"] = { require("telescope.themes").get_cursor() }
      telescope.setup(opts)
      pcall(telescope.load_extension, "fzf")
      telescope.load_extension("ui-select")
    end,
  },
}

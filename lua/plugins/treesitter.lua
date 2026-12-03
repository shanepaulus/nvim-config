-- Parsers every machine gets up front; anything else is installed the first
-- time a buffer of that filetype is opened (see the FileType autocmd below).
local ensure_installed = {
  "java", "go", "python", "javascript", "typescript", "tsx",
  "vue", "svelte", "astro", "scss", "graphql",
  "html", "css", "json", "yaml", "xml", "bash", "lua",
  "markdown", "markdown_inline", "query", "regex", "vim", "vimdoc",
  "dockerfile", "toml", "groovy",
  "c", "cpp", "rust", "ruby", "php", "sql", "hcl", "make", "cmake", "proto",
}

-- YAML: treesitter indent drops to column 0 after `key:`; Vim's own
-- indent/yaml.vim indents nested keys correctly.
local no_ts_indent = { yaml = true }

local function textobject(capture)
  return function()
    require("nvim-treesitter-textobjects.select").select_textobject(capture, "textobjects")
  end
end

local function move(fn, capture)
  return function()
    require("nvim-treesitter-textobjects.move")[fn](capture, "textobjects")
  end
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    -- `main`, not `master`: master is frozen and does not support Neovim 0.12.
    -- On 0.12 its custom injection directives (set-lang-from-mimetype!,
    -- set-lang-from-info-string!) crash the parser, which killed highlighting
    -- in any HTML file with <script type="..."> and in markdown code fences.
    branch = "main",
    build = ":TSUpdate",
    lazy = false, -- main does not support lazy-loading
    config = function()
      -- main compiles parsers with the tree-sitter CLI (>= 0.26.1, NOT the npm
      -- or apt package). Without it every install fails, so skip and say why.
      local ts = require("nvim-treesitter")
      local can_install = vim.fn.executable("tree-sitter") == 1
      if can_install then
        ts.install(ensure_installed)
      else
        vim.notify(
          "tree-sitter CLI not found: parsers cannot be installed. "
            .. "Install it from https://github.com/tree-sitter/tree-sitter/releases",
          vim.log.levels.WARN
        )
      end

      local available = {}
      for _, lang in ipairs(ts.get_available()) do
        available[lang] = true
      end

      local function enable(buf, ft)
        if not vim.api.nvim_buf_is_valid(buf) or not pcall(vim.treesitter.start, buf) then
          return
        end
        if not no_ts_indent[ft] then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end

      -- Highlighting + indent for every filetype with a parser. Missing parsers
      -- are installed on first open (what master's `auto_install` did), so a
      -- filetype outside ensure_installed doesn't sit there unhighlighted.
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
        callback = function(args)
          local buf, ft = args.buf, args.match
          local lang = vim.treesitter.language.get_lang(ft)
          if not lang then
            return
          end
          if vim.treesitter.language.add(lang) then
            enable(buf, ft)
          elseif can_install and available[lang] then
            ts.install(lang):await(function()
              vim.schedule(function() enable(buf, ft) end)
            end)
          end
        end,
      })
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
        move = { set_jumps = true },
      })

      local map = vim.keymap.set
      for lhs, capture in pairs({
        af = "@function.outer", ["if"] = "@function.inner",
        ac = "@class.outer",    ic = "@class.inner",
        aa = "@parameter.outer", ia = "@parameter.inner",
        ab = "@block.outer",    ib = "@block.inner",
      }) do
        map({ "x", "o" }, lhs, textobject(capture), { desc = "TS: " .. capture })
      end

      local nxo = { "n", "x", "o" }
      map(nxo, "]m", move("goto_next_start", "@function.outer"),     { desc = "Next function start" })
      map(nxo, "]]", move("goto_next_start", "@class.outer"),        { desc = "Next class start" })
      map(nxo, "]M", move("goto_next_end", "@function.outer"),       { desc = "Next function end" })
      map(nxo, "][", move("goto_next_end", "@class.outer"),          { desc = "Next class end" })
      map(nxo, "[m", move("goto_previous_start", "@function.outer"), { desc = "Prev function start" })
      map(nxo, "[[", move("goto_previous_start", "@class.outer"),    { desc = "Prev class start" })
      map(nxo, "[M", move("goto_previous_end", "@function.outer"),   { desc = "Prev function end" })
      map(nxo, "[]", move("goto_previous_end", "@class.outer"),      { desc = "Prev class end" })

      map("n", "<leader>a", function()
        require("nvim-treesitter-textobjects.swap").swap_next("@parameter.inner")
      end, { desc = "Swap parameter with next" })
      map("n", "<leader>A", function()
        require("nvim-treesitter-textobjects.swap").swap_previous("@parameter.inner")
      end, { desc = "Swap parameter with previous" })

      -- Incremental selection: main dropped it because Neovim 0.12 ships it
      -- (visual `an` = grow to parent node, `in` = shrink to child). Keep the
      -- old <C-space> / <BS> keys on top of the built-ins.
      map("n", "<C-space>", "van", { remap = true, desc = "Start node selection" })
      map("x", "<C-space>", "an",  { remap = true, desc = "Grow node selection" })
      map("x", "<BS>",      "in",  { remap = true, desc = "Shrink node selection" })
    end,
  },

  -- Auto-close/rename HTML/JSX/Vue tags (IntelliJ/WebStorm behavior: typing
  -- <div> appends </div>, editing the opening tag renames the closing one)
  {
    "windwp/nvim-ts-autotag",
    event = { "BufReadPost", "BufNewFile" },
    opts = {},
  },
}

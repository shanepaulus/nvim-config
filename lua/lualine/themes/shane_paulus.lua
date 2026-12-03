-- Statusline palette for the shane_paulus colorscheme. lualine's "auto"
-- theme loads lualine/themes/<colors_name> when it exists, so this applies
-- only while shane_paulus is active; other themes get generated colors.
return {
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

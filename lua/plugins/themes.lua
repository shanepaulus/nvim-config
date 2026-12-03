-- Extra themes to try with <leader>uc (live preview). All lazy: none load
-- until picked, so startup and the default (shane_paulus) are unaffected.
-- To make one the default, change the colorscheme call in lua/plugins/ui.lua.
return {
  -- Closest relative of shane_paulus (Monokai-inspired), with variants:
  -- monokai-pro, -octagon, -machine, -ristretto, -spectrum, -classic
  { "loctvl842/monokai-pro.nvim", lazy = true },
  -- Neon on near-black; vivid like shane_paulus
  { "scottmckendry/cyberdream.nvim", lazy = true },
  -- Cool blues/purples: tokyonight, -night, -storm, -moon
  { "folke/tokyonight.nvim", lazy = true },
  -- Soft pastels: catppuccin-mocha, -macchiato, -frappe (plain "catppuccin"
  -- in the picker is a basic copy built into Neovim 0.12, not this plugin)
  { "catppuccin/nvim", name = "catppuccin", lazy = true },
  -- Muted, warm, ink-painting: kanagawa, -wave, -dragon
  { "rebelot/kanagawa.nvim", lazy = true },
  -- Low-contrast, calm: rose-pine, -moon
  { "rose-pine/neovim", name = "rose-pine", lazy = true },
}

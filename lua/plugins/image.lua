return {
  -- Already a dependency of claudecode.nvim; opt into its image module.
  -- Renders inline via the kitty graphics protocol (WezTerm/Ghostty/Kitty):
  -- images inside markdown docs, and opening a .svg/.png/.jpg file directly
  -- (:e file.svg) shows it in place instead of raw bytes. Non-PNG formats
  -- need ImageMagick (`magick`/`convert`) to convert.
  -- image.nvim used to render markdown too; both drew the same image.
  {
    "folke/snacks.nvim",
    opts = {
      image = { enabled = true, doc = { enabled = true } },
    },
  },
}

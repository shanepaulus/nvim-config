-- Telescope's file previewer must highlight with treesitter without crashing.
-- Regression: telescope 0.1.x calls nvim-treesitter master APIs
-- (parsers.ft_to_lang) that the main branch removed.
--
--   nvim --headless -i NONE -c "luafile tests/telescope_preview.lua"

require("lazy").load({ plugins = { "telescope.nvim" } })
local putils = require("telescope.previewers.utils")

local buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "local x = 1", "return x" })

local ok, err = pcall(putils.highlighter, buf, "lua", {})
if ok then
  io.stdout:write("PASS  telescope previewer treesitter highlight\n")
  vim.cmd("qa!")
else
  io.stdout:write("FAIL  telescope previewer treesitter highlight: " .. tostring(err) .. "\n")
  vim.cmd("cq")
end

-- shane_paulus stays the default; extra themes can be previewed with
-- <leader>uc and the statusline follows whichever theme is active.
--
--   nvim --headless -i NONE -c "luafile tests/themes.lua"

local failed = 0
local function out(s) io.stdout:write(s .. "\n") end
local function check(name, fn)
  local ok, err = pcall(fn)
  if ok then out("PASS  " .. name) else failed = failed + 1; out("FAIL  " .. name .. ": " .. tostring(err)) end
end
local function eq(a, b, what)
  if a ~= b then error(string.format("%s: expected %s, got %s", what, vim.inspect(b), vim.inspect(a)), 0) end
end

require("lazy").load({ plugins = { "lualine.nvim" } })
local function statusline_bg()
  require("lualine").setup() -- what lualine itself does on ColorScheme
  return string.format("#%06x", vim.api.nvim_get_hl(0, { name = "lualine_a_normal", link = false }).bg or 0)
end

check("shane_paulus is the default", function()
  eq(vim.g.colors_name, "shane_paulus", "colors_name")
end)

check("statusline uses the shane_paulus palette", function()
  eq(statusline_bg(), "#a7ec21", "lualine_a_normal bg")
end)

check("<leader>uc opens the theme picker", function()
  assert(vim.fn.maparg("<leader>uc", "n") ~= "", "<leader>uc not mapped")
end)

for _, name in ipairs({ "tokyonight", "catppuccin-mocha", "kanagawa", "rose-pine", "monokai-pro", "cyberdream" }) do
  check("theme " .. name .. " loads", function()
    vim.cmd.colorscheme(name)
    assert(vim.g.colors_name:find(name, 1, true) == 1, "colors_name is " .. tostring(vim.g.colors_name))
  end)
end

-- Neovim 0.12 ships a basic catppuccin.vim that shadows the plugin's plain
-- "catppuccin"; the plugin's flavour names (catppuccin-mocha, ...) don't clash.
check("catppuccin-mocha is the full plugin, not Neovim's built-in copy", function()
  vim.cmd.colorscheme("catppuccin-mocha")
  assert(package.loaded["catppuccin"], "built-in catppuccin.vim was loaded instead of the plugin")
end)

check("statusline follows another theme", function()
  vim.cmd.colorscheme("tokyonight")
  assert(statusline_bg() ~= "#a7ec21", "statusline still uses shane_paulus colors")
end)

check("switching back restores shane_paulus statusline", function()
  vim.cmd.colorscheme("shane_paulus")
  eq(statusline_bg(), "#a7ec21", "lualine_a_normal bg")
end)

vim.cmd(failed == 0 and "qa!" or "cq")

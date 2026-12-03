-- Markdown images are rendered by exactly one plugin: snacks.image.
-- image.nvim also rendered them, so both drew the same image (duplicates,
-- flicker).
--
--   nvim --headless -i NONE -c "luafile tests/image.lua"

local failed = 0
local function out(s) io.stdout:write(s .. "\n") end
local function check(name, fn)
  local ok, err = pcall(fn)
  if ok then out("PASS  " .. name) else failed = failed + 1; out("FAIL  " .. name .. ": " .. tostring(err)) end
end

local plugins = require("lazy.core.config").plugins

check("image.nvim is not installed", function()
  assert(plugins["image.nvim"] == nil, "image.nvim is still in the plugin spec")
end)

check("snacks.image renders markdown docs", function()
  local opts = require("lazy.core.plugin").values(plugins["snacks.nvim"], "opts", false)
  assert(opts.image and opts.image.enabled, "snacks image not enabled")
  assert(opts.image.doc and opts.image.doc.enabled, "snacks image doc rendering not enabled")
end)

vim.cmd(failed == 0 and "qa!" or "cq")

-- IntelliJ-style "Snappy" smooth caret: smear-cursor.nvim is installed,
-- enabled, and tuned short/fast so typing never feels delayed.
--
--   nvim --headless -i NONE -c "luafile tests/smear_cursor.lua"
--
-- Exits non-zero if any check fails.

local failed = 0
local function out(s) io.stdout:write(s .. "\n") end
local function check(name, fn)
  local ok, err = pcall(fn)
  if ok then
    out("PASS  " .. name)
  else
    failed = failed + 1
    out("FAIL  " .. name .. ": " .. tostring(err))
  end
end

require("lazy").load({ plugins = { "smear-cursor.nvim" } })

check("smear cursor is enabled", function()
  local sc = require("smear_cursor")
  assert(sc.enabled, "smear_cursor.enabled is false")
end)

check("animation is snappy (fast, short)", function()
  local sc = require("smear_cursor")
  assert(sc.stiffness >= 0.8, "stiffness too low: " .. tostring(sc.stiffness))
  assert(sc.stiffness_insert_mode >= 0.7, "insert stiffness too low: " .. tostring(sc.stiffness_insert_mode))
end)

vim.cmd(failed == 0 and "qa!" or "cq")

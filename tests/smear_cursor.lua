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

check("normal-mode movement is snappy (fast, short)", function()
  local sc = require("smear_cursor")
  assert(sc.stiffness >= 0.8, "stiffness too low: " .. tostring(sc.stiffness))
end)

-- Typing moves the caret one column; at snappy stiffness that glide ends
-- before it's visible, so typing looked unanimated. IntelliJ glides it.
check("typing glides visibly without lagging", function()
  local sc = require("smear_cursor")
  local s, t = sc.stiffness_insert_mode, sc.trailing_stiffness_insert_mode
  assert(s <= 0.5 and s >= 0.3, "insert stiffness out of glide range: " .. tostring(s))
  assert(t <= 0.5 and t >= 0.3, "insert trailing stiffness out of glide range: " .. tostring(t))
end)

check("renders smoothly while typing (high fps, sub-cell bar)", function()
  local sc = require("smear_cursor")
  assert(sc.time_interval <= 8, "time_interval too high: " .. tostring(sc.time_interval))
  assert(sc.legacy_computing_symbols_support, "legacy computing symbols off (blocky smear)")
  assert(sc.legacy_computing_symbols_support_vertical_bars, "insert-mode bar renders in whole cells")
end)

vim.cmd(failed == 0 and "qa!" or "cq")

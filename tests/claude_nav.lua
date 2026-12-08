-- Keyboard-only navigation for the Claude Code panel (a terminal buffer):
-- Ctrl+H leaves it for the editor; Alt+C toggles it from any mode.
--
--   nvim --headless -i NONE -c "luafile tests/claude_nav.lua"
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

-- Headless feedkeys can't enter terminal mode (`i` stays in "nt"), so check
-- the mapping itself rather than driving it.
check("<C-h> in terminal mode leaves it and moves to the window on the left", function()
  local rhs = vim.fn.maparg("<C-h>", "t")
  if rhs ~= "<C-\\><C-N><C-W>h" then
    error("unexpected terminal-mode <C-h>: " .. vim.inspect(rhs), 0)
  end
end)

check("<A-c> toggles Claude in normal, insert and terminal mode", function()
  for _, mode in ipairs({ "n", "i", "t" }) do
    local m = vim.fn.maparg("<A-c>", mode, false, true)
    if m.desc ~= "Claude: Toggle (Alt+C)" then
      error("missing <A-c> in mode " .. mode, 0)
    end
  end
end)

out(failed == 0 and "ALL PASS" or (failed .. " FAILED"))
vim.cmd(failed == 0 and "qa!" or "cq")

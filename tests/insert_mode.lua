-- IDE-style insert mode: copy a line without leaving insert mode, Shift+keys
-- select text that typing replaces, and switching between the editor and the
-- terminal returns you to the mode you left it in.
--
--   nvim --headless -i NONE -c "luafile tests/insert_mode.lua"
--
-- Driven through a child Neovim over RPC: Select mode and scheduled
-- startinsert only behave for real in an event loop, not under feedkeys "x".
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
local function eq(a, b, what)
  if a ~= b then error(string.format("%s: expected %s, got %s", what, vim.inspect(b), vim.inspect(a)), 0) end
end

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
local file = dir .. "/sample.txt"
vim.fn.writefile({ "key: value" }, file)

local child = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "-i", "NONE", file }, { rpc = true })
local function rpc(fn, ...) return vim.rpcrequest(child, fn, ...) end
local function lua(code) return rpc("nvim_exec_lua", code, {}) end
local function settle() vim.wait(300, function() return false end) end
-- One key per nvim_input, like a person typing: Select mode only starts from
-- keys typed one at a time, not from a batch already queued in typeahead.
local function input(keys)
  local i = 1
  while i <= #keys do
    local key = keys:match("^<[^>]+>", i) or keys:sub(i, i)
    rpc("nvim_input", key)
    vim.wait(30, function() return false end)
    i = i + #key
  end
  settle()
end
local function mode() return rpc("nvim_get_mode").mode end
local function line() return rpc("nvim_get_current_line") end
local function win() return rpc("nvim_get_current_win") end
local function buftype() return lua("return vim.bo.buftype") end
-- Back to normal mode with the sample line, cursor at col, empty clipboard.
local function reset(col)
  input("<Esc><Esc>")
  lua(([[
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "key: value" })
    vim.api.nvim_win_set_cursor(0, { 1, %d })
    vim.fn.setreg("+", "")
  ]]):format(col or 0))
end
settle()
local editor = win()

check("Ctrl+C in insert mode copies the line and stays in insert", function()
  reset()
  input("i<C-c>")
  eq(mode(), "i", "mode")
  eq(lua([[return vim.fn.getreg("+")]]), "key: value\n", "clipboard")
end)

check("Ctrl+C in normal mode copies the line", function()
  reset()
  input("<C-c>")
  eq(lua([[return vim.fn.getreg("+")]]), "key: value\n", "clipboard")
end)

check("Shift+Right in insert mode: typing replaces the selection", function()
  reset()
  input("i<S-Right><S-Right><S-Right>KEY")
  eq(mode(), "i", "mode")
  eq(line(), "KEY: value", "line")
end)

-- Visual-mode maps on printable keys (indent, <leader> chords) must not fire
-- in Select mode, or typing those characters over a selection breaks.
for _, char in ipairs({ "<", ">", " " }) do
  check(("typing %q over an insert-mode selection replaces it"):format(char), function()
    reset()
    input("i<S-Right><S-Right><S-Right>" .. (char == "<" and "<lt>" or char))
    eq(line(), char .. ": value", "line")
  end)
end

check("Ctrl+C copies an insert-mode selection and keeps it selected", function()
  reset()
  input("i<S-Right><S-Right><S-Right><C-c>")
  eq(mode(), "s", "selection kept (IntelliJ)")
  eq(line(), "key: value", "line")
  eq(lua([[return vim.fn.getreg("+")]]), "key", "clipboard")
  input("<Right>")
  eq(mode(), "i", "arrow key goes back to typing")
end)

check("Ctrl+X cuts an insert-mode selection and stays in insert", function()
  reset()
  input("i<S-Right><S-Right><S-Right><C-x>")
  eq(mode(), "i", "mode")
  eq(line(), ": value", "line")
  eq(lua([[return vim.fn.getreg("+")]]), "key", "clipboard")
end)

check("Shift+End in insert mode selects to end of line", function()
  reset(5)
  input("i<S-End>X")
  eq(line(), "key: X", "line")
end)

check("Shift+Home in insert mode selects to start of line", function()
  reset(3)
  input("i<S-Home>X")
  eq(line(), "X: value", "line")
end)

check("Esc with the completion menu open closes it and stays in insert", function()
  reset()
  input("A locking loc")
  vim.wait(2000, function() return lua([[return require("cmp").visible()]]) end)
  eq(lua([[return require("cmp").visible()]]), true, "menu open")
  input("<Esc>")
  eq(lua([[return require("cmp").visible()]]), false, "menu closed")
  eq(mode(), "i", "mode")
  eq(line(), "key: value locking loc", "typed text kept")
  input("<Esc>")
  eq(mode(), "n", "second Esc leaves insert mode")
end)

check("Shift+Right in normal mode still starts Visual mode", function()
  reset()
  input("<S-Right>")
  eq(mode(), "v", "mode")
end)

check("terminal: returning to it resumes terminal (typing) mode", function()
  reset()
  input("<A-4>")
  local term = win()
  eq(buftype(), "terminal", "focused the terminal")
  eq(mode(), "t", "mode on open")
  input("<C-\\><C-n>") -- leave terminal mode, e.g. to scroll
  eq(mode(), "nt", "terminal-normal")
  rpc("nvim_set_current_win", editor) settle()
  rpc("nvim_set_current_win", term) settle()
  eq(mode(), "t", "mode on return")
  input("<A-4>")
end)

check("editor: returning from the terminal resumes insert mode", function()
  reset()
  input("A")
  eq(mode(), "i", "typing in the editor")
  input("<A-4>") -- open the terminal panel
  eq(buftype(), "terminal", "focused the terminal")
  input("<A-4>") -- close it: focus returns to the editor
  eq(win(), editor, "back in the editor")
  eq(mode(), "i", "mode on return")
  input("X")
  eq(line(), "key: valueX", "typing continues where it left off")
end)

check("editor: returning in normal mode stays in normal mode", function()
  reset()
  input("<A-4>")
  input("<A-4>")
  eq(win(), editor, "back in the editor")
  eq(mode(), "n", "mode on return")
end)

check("Shift+Home inside an expanded snippet selects to start of line", function()
  reset()
  input("A")
  lua([[require("luasnip").lsp_expand(" call(${1:arg})")]])
  settle()
  input("abc") -- typed over the placeholder: still inside the snippet
  eq(line(), "key: value call(abc)", "placeholder filled")
  input("<S-Home>X")
  eq(line(), "X)", "line")
end)

check("snippet placeholders still mirror what you type", function()
  reset()
  input("cc")
  lua([[require("luasnip").lsp_expand("${1:a} = ${1}")]])
  settle()
  input("xyz")
  eq(line(), "xyz = xyz", "mirror updated")
end)

check("errors show while typing, without leaving insert mode", function()
  reset()
  input("A")
  eq(mode(), "i", "typing")
  lua([[
    local ns = vim.api.nvim_create_namespace("test_insert_diag")
    vim.diagnostic.set(ns, 0, { { lnum = 0, col = 0, message = "Unhandled exception", severity = vim.diagnostic.severity.ERROR } })
  ]])
  settle()
  local shown = lua([[
    for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
      for _, chunk in ipairs(m[4].virt_text or {}) do
        if chunk[1]:find("Unhandled exception", 1, true) then return true end
      end
    end
    return false
  ]])
  eq(shown, true, "error message shown in insert mode")
  lua([[vim.diagnostic.reset(vim.api.nvim_create_namespace("test_insert_diag"), 0)]])
end)

vim.fn.jobstop(child)
vim.fn.delete(dir, "rf")
out(failed == 0 and "ALL PASS" or (failed .. " FAILED"))
vim.cmd(failed == 0 and "qa!" or "cq")

-- The file explorer never fills the screen: closing the last editor window
-- (any way other than :q) puts an editor window back next to it, and :q from
-- the last editor window quits instead of leaving the explorer behind.
--
--   nvim --headless -i NONE -c "luafile tests/explorer_width.lua"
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
local function eq(a, b, what)
  if a ~= b then error(string.format("%s: expected %s, got %s", what, vim.inspect(b), vim.inspect(a)), 0) end
end

local function tree_win()
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == "neo-tree" then return w end
  end
end
local function editor_wins()
  local wins = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local b = vim.api.nvim_win_get_buf(w)
    if vim.api.nvim_win_get_config(w).relative == "" and vim.bo[b].filetype ~= "neo-tree" then
      table.insert(wins, w)
    end
  end
  return wins
end
local function open_tree()
  require("lazy").load({ plugins = { "neo-tree.nvim" } })
  vim.cmd("Neotree show")
  vim.wait(2000, function() return tree_win() ~= nil end)
  assert(tree_win(), "neo-tree did not open")
end

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
for _, f in ipairs({ "a.txt", "b.txt" }) do vim.fn.writefile({ f }, dir .. "/" .. f) end
vim.cmd.cd(dir)
vim.cmd.edit("a.txt")
vim.cmd.edit("b.txt")
open_tree()

check(":close on the last editor window puts an editor back", function()
  vim.api.nvim_set_current_win(editor_wins()[1])
  vim.cmd("close")
  vim.wait(500, function() return #editor_wins() > 0 end)
  eq(#editor_wins(), 1, "editor windows")
  eq(vim.api.nvim_win_get_width(tree_win()), 45, "tree width")
end)

check("the restored editor shows a file that is still open", function()
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(editor_wins()[1])), ":t")
  eq(name == "a.txt" or name == "b.txt", true, "file shown (" .. name .. ")")
end)

check(":bdelete of the last file keeps an editor window", function()
  vim.api.nvim_set_current_win(editor_wins()[1])
  local bufs = vim.tbl_map(function(b) return b.bufnr end, vim.fn.getbufinfo({ buflisted = 1 }))
  vim.cmd("bdelete " .. table.concat(bufs, " "))
  vim.wait(500, function() return #editor_wins() > 0 end)
  eq(#editor_wins(), 1, "editor windows")
  eq(vim.api.nvim_win_get_width(tree_win()), 45, "tree width")
end)

check(":q from the last editor window quits nvim", function()
  -- Plain -c commands: :q from inside a Lua chunk exits non-zero.
  local res = vim.system({
    "nvim", "--headless", "-i", "NONE", "-c", "edit a.txt",
    "-c", 'lua require("lazy").load({ plugins = { "neo-tree.nvim" } })',
    "-c", "Neotree show", "-c", "lua vim.wait(1500)",
    "-c", "q",
    "-c", "cq 3", -- only reached if :q didn't quit
  }, { cwd = dir }):wait(20000)
  eq(res.code, 0, "exit code")
end)

vim.fn.delete(dir, "rf")
vim.cmd(failed == 0 and "qa!" or "cq")

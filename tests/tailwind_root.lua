-- tailwindcss only starts in projects that use Tailwind. Upstream falls back
-- to any .git root (for Tailwind v4), which started an extra node server in
-- every JS/TS/CSS/markdown buffer of every git repo.
--
--   nvim --headless -i NONE -c "luafile tests/tailwind_root.lua"

local failed = 0
local function out(s) io.stdout:write(s .. "\n") end
local function check(name, fn)
  local ok, err = pcall(fn)
  if ok then out("PASS  " .. name) else failed = failed + 1; out("FAIL  " .. name .. ": " .. tostring(err)) end
end

local function project(files)
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir .. "/.git", "p")
  for name, content in pairs(files) do vim.fn.writefile({ content }, dir .. "/" .. name) end
  vim.fn.writefile({ "body { color: red; }" }, dir .. "/a.css")
  return dir .. "/a.css"
end

local function tailwind_attaches(file)
  vim.cmd.edit(file)
  -- wait for another server (cssls) so tailwind has had the same chance to start
  vim.wait(15000, function() return #vim.lsp.get_clients({ bufnr = 0, name = "cssls" }) > 0 end, 100)
  vim.wait(1000)
  return #vim.lsp.get_clients({ bufnr = 0, name = "tailwindcss" }) > 0
end

check("not started in a git repo without Tailwind", function()
  local file = project({ ["package.json"] = '{"name":"x"}' })
  assert(not tailwind_attaches(file), "tailwindcss attached")
end)

check("started when package.json depends on tailwindcss (v4)", function()
  local file = project({ ["package.json"] = '{"devDependencies":{"tailwindcss":"^4.0.0"}}' })
  assert(tailwind_attaches(file), "tailwindcss did not attach")
end)

check("started when tailwind.config.js exists", function()
  local file = project({ ["tailwind.config.js"] = "module.exports = {}" })
  assert(tailwind_attaches(file), "tailwindcss did not attach")
end)

vim.cmd(failed == 0 and "qa!" or "cq")

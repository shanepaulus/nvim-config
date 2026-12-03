-- The html language server must validate <style> blocks without crashing.
-- Regression: with no `css` settings, nvim answers the server's
-- workspace/configuration request with null and vscode-css-languageservice
-- throws "Cannot read properties of null (reading 'validProperties')",
-- silently killing CSS diagnostics in .html files.
--
--   nvim --headless -i NONE -c "luafile tests/html_lsp.lua"

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
local file = dir .. "/index.html"
vim.fn.writefile({ "<html><head><style>body { color: red; }</style></head></html>" }, file)

local logf = vim.fn.stdpath("state") .. "/lsp.log"
local start = math.max(vim.fn.getfsize(logf), 0)

vim.cmd.edit(file)
local attached = vim.wait(20000, function()
  return #vim.lsp.get_clients({ bufnr = 0, name = "html" }) > 0
end, 100)
vim.wait(4000) -- let the server validate the document

local crashed = false
local fh = io.open(logf)
if fh then
  fh:seek("set", start)
  for line in fh:lines() do
    if line:find("Error while validating", 1, true) and line:find(file, 1, true) then crashed = true end
  end
  fh:close()
end

if attached and not crashed then
  io.stdout:write("PASS  html lsp validates <style> without crashing\n")
  vim.cmd("qa!")
else
  io.stdout:write("FAIL  html lsp: attached=" .. tostring(attached) .. " crashed=" .. tostring(crashed) .. "\n")
  vim.cmd("cq")
end

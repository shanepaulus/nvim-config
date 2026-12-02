-- Generate constructor (Alt+Insert) in a class with a superclass: pressing Esc
-- at "Include super class constructor(s)" without picking one uses the first
-- (no-arg) super constructor and moves on to the field list, instead of
-- silently cancelling. Then any subset of fields can be picked.
--
--   nvim --headless -i NONE -c "luafile tests/java_generate_constructor.lua"
--
-- Needs jdtls installed via Mason. Exits non-zero on failure.

local dir = vim.fn.tempname()
vim.fn.mkdir(dir .. "/src/demo", "p")
vim.fn.writefile({
  "package demo;",
  "",
  "import java.util.Random;",
  "",
  "public class Prices {",
  "    public static class PricesContainer {}",
  "",
  "    public static class PriceUpdater extends Thread {",
  "        private PricesContainer pricesContainer;",
  "        private Random random = new Random();",
  "",
  "    }",
  "}",
}, dir .. "/src/demo/Prices.java")
vim.fn.system({ "git", "init", "-q", dir })
vim.cmd("cd " .. dir)
vim.cmd("edit src/demo/Prices.java")

local function out(s) io.stdout:write(s .. "\n") end
local function finish(ok, msg)
  out((ok and "PASS  " or "FAIL  ") .. "Esc at super constructor step still offers fields: " .. msg)
  vim.cmd(ok and "qa!" or "cq")
end

-- Scripted answers to the prompts: Esc (empty) at the super-constructor step,
-- then pick field 1 (pricesContainer) only, then Esc to finish.
local answers = { "", "1", "" }
local prompts = {}
vim.fn.input = function(prompt)
  table.insert(prompts, type(prompt) == "table" and prompt.prompt or prompt)
  return table.remove(answers, 1) or ""
end

local function verify()
  local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  local asked_fields = false
  for _, p in ipairs(prompts) do
    if p:match("Include field") then asked_fields = true end
  end
  if not asked_fields then return finish(false, "field list never shown; prompts=" .. vim.inspect(prompts)) end
  if not text:match("PriceUpdater%([%w.]*PricesContainer pricesContainer%)") then
    return finish(false, "constructor not generated:\n" .. text)
  end
  finish(true, "PriceUpdater(Prices.PricesContainer pricesContainer) generated, random left out")
end

local function generate()
  vim.api.nvim_win_set_cursor(0, { 11, 0 })
  local params = vim.lsp.util.make_range_params(0, "utf-16")
  params.context = { diagnostics = {} }
  vim.lsp.commands["java.action.generateConstructorsPrompt"](
    { command = "java.action.generateConstructorsPrompt" },
    { bufnr = 0, params = params }
  )
  vim.defer_fn(verify, 8000)
end

local function wait_jdtls(n)
  if #vim.lsp.get_clients({ name = "jdtls", bufnr = 0 }) > 0 then
    vim.defer_fn(generate, 20000)
  elseif n > 0 then
    vim.defer_fn(function() wait_jdtls(n - 1) end, 1000)
  else
    finish(false, "jdtls never attached")
  end
end
vim.defer_fn(function() wait_jdtls(90) end, 1000)

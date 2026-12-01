-- Runs automatically when any *.java buffer opens (Neovim FileType autocmd).
-- Uses nvim-jdtls instead of the standard lspconfig pattern because jdtls
-- requires per-buffer workspace isolation.

local ok, jdtls = pcall(require, "jdtls")
if not ok then return end

-- ── 1. Detect JDK home ───────────────────────────────────────────────────────
-- Tries, in order: $JAVA_HOME, macOS's java_home tool, `java` on PATH.
-- No OS-specific path is ever assumed to exist — every candidate is verified
-- by resolve_jdk() before use, since a wrong guess here breaks jdtls silently.
--
-- An existing directory is not enough: Homebrew's `/opt/homebrew/opt/openjdk`
-- (the path `brew info openjdk` suggests for JAVA_HOME) is a wrapper holding
-- only bin/ symlinks — the real JDK lives under libexec/openjdk.jdk/Contents/Home.
-- Handing jdtls the wrapper makes it log "Missing system library" / "Unable to
-- locate JDK types": the project half-imports with bogus errors and
-- go-to-definition/implementation silently do nothing.
local function resolve_jdk(path)
  if not path or path == "" then return nil end
  for _, candidate in ipairs({ path, path .. "/libexec/openjdk.jdk/Contents/Home" }) do
    if vim.uv.fs_stat(candidate .. "/release") then
      return candidate
    end
  end
  return nil
end

local function get_java_home()
  local env_home = resolve_jdk(vim.env.JAVA_HOME)
  if env_home then
    return env_home
  end

  if vim.fn.has("mac") == 1 and vim.fn.executable("/usr/libexec/java_home") == 1 then
    local mac_home = vim.trim(vim.fn.system("/usr/libexec/java_home 2>/dev/null"))
    if vim.v.shell_error == 0 and resolve_jdk(mac_home) then
      return resolve_jdk(mac_home)
    end
  end

  -- Fast path: follow `java` on PATH through its symlinks (Linux:
  -- /usr/bin/java -> /usr/lib/jvm/<jdk>/bin/java). The JVM spawn below costs
  -- ~340ms and this file runs for every Java buffer opened, including each
  -- Ctrl+B jump into a JDK class.
  local java_bin = vim.uv.fs_realpath(vim.fn.exepath("java"))
  local linked_home = java_bin and resolve_jdk(vim.fn.fnamemodify(java_bin, ":h:h"))
  if linked_home then
    return linked_home
  end

  if vim.fn.executable("java") == 1 then
    local result = vim.fn.system("java -XshowSettings:all -version 2>&1")
    local home = result:match("java%.home%s*=%s*(.-)%s*\n")
      or result:match("java%.home%s*=%s*(.-)%s*$")
    if resolve_jdk(home) then
      return resolve_jdk(home)
    end
  end

  return nil
end

-- Execution-environment name for the detected JDK (e.g. "JavaSE-26"), read from
-- its `release` file so the runtime label always matches the actual JDK.
local function jdk_runtime_name(home)
  local ok_read, lines = pcall(vim.fn.readfile, home .. "/release")
  if ok_read then
    for _, line in ipairs(lines) do
      local major = line:match('^JAVA_VERSION="1%.(%d+)') or line:match('^JAVA_VERSION="(%d+)')
      if major then return "JavaSE-" .. major end
    end
  end
  return "JavaSE-25"
end

local java_home = get_java_home()
if not java_home then
  -- WARN, not ERROR: vim.notify's default handler raises ERROR-level
  -- messages as a real Vim error when called from a ftplugin script (via
  -- nvim_echo's err=true), producing a stack trace instead of a clean message.
  vim.notify(
    "jdtls: no JDK found (checked $JAVA_HOME, /usr/libexec/java_home, `java` on PATH).\n"
      .. "Install a JDK and/or set $JAVA_HOME, then reopen this file.",
    vim.log.levels.WARN
  )
  return
end

-- ── 2. jdtls binary (installed by Mason) ─────────────────────────────────────
local mason_bin      = vim.fn.stdpath("data") .. "/mason/bin/jdtls"
local mason_packages = vim.fn.stdpath("data") .. "/mason/packages"

if vim.fn.executable(mason_bin) ~= 1 then
  vim.notify(
    "jdtls: not installed/executable at " .. mason_bin
      .. "\nMason may still be installing it — check `:Mason`, then reopen this file.",
    vim.log.levels.WARN
  )
  return
end


-- ── 4. DAP bundles (java-debug-adapter + vscode-java-test) ──────────────────
local bundles = {}

local debug_jar = vim.fn.glob(
  mason_packages .. "/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
  true
)
if debug_jar ~= "" then
  table.insert(bundles, debug_jar)
end

-- Spring Boot jdtls extension: hands the project classpath to the Spring Boot
-- LS so application.yml/.properties complete the project's own properties.
local sb_ok, spring_boot = pcall(require, "spring_boot")
if sb_ok then
  vim.list_extend(bundles, spring_boot.java_extensions())
end

-- vscode-java-test (Mason's "java-test" package, currently pinned to 0.45.0)
-- is DISABLED: its com.microsoft.java.test.plugin bundle requires
-- org.objectweb.asm in range [9.9.0,9.10.0), but jdtls v1.60.0 ships
-- org.objectweb.asm 9.10.1 — outside that range, so OSGi can never resolve
-- the bundle. jdtls logs an
-- "org.osgi.framework.BundleException: Could not resolve module:
-- com.microsoft.java.test.plugin" every time it starts (i.e. on every Java
-- file opened), and the test-runner keymaps below were never functional
-- because of it. Re-enable once Mason picks up a java-test release whose
-- Require-Bundle range includes 9.10.1 (or jdtls downgrades asm).
local has_test_bundle = false
-- local test_jars = vim.fn.glob(
--   mason_packages .. "/java-test/extension/server/*.jar",
--   true, true
-- )
-- if type(test_jars) == "table" then
--   vim.list_extend(bundles, test_jars)
--   has_test_bundle = #test_jars > 0
-- end

-- ── 5. Lombok agent (bundled with Mason's jdtls package since v1.26.0) ──────
local lombok_jar = vim.fn.glob(mason_packages .. "/jdtls/lombok.jar", true)
local jvm_args = {}
if lombok_jar ~= "" then
  table.insert(jvm_args, "-javaagent:" .. lombok_jar)
end

-- ── 6. Build the cmd array ───────────────────────────────────────────────────
local cmd = { mason_bin }
for _, arg in ipairs(jvm_args) do
  table.insert(cmd, "--jvm-arg=" .. arg)
end

-- ── 7. jdtls config ──────────────────────────────────────────────────────────
-- jdtls.setup.find_root() returns the NEAREST ancestor holding any marker,
-- which is wrong for multi-module builds: for drobe/backend/src/... it stops
-- at drobe/backend (build.gradle.kts) instead of drobe/, where
-- settings.gradle.kts and gradle/libs.versions.toml actually live. jdtls then
-- tries to import the subproject as a standalone build, Gradle fails to
-- resolve `libs.*`, and every file comes back as
--   "<File>.java is a non-project file, only syntax errors are reported"
-- — no completion, no go-to-definition, just syntax highlighting.
--
-- Prefer the OUTERMOST root instead: the topmost settings.gradle(.kts) for
-- Gradle, the topmost pom.xml for Maven aggregator builds. The walk stops at
-- the enclosing git repo so an unrelated build file further up the filesystem
-- can never capture the project.
local function find_project_root()
  local file_dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:h")
  local dir = file_dir
  local function has(d, name)
    return vim.uv.fs_stat(d .. "/" .. name) ~= nil
  end

  local gradle_root, maven_root, nearest_build, git_root
  while true do
    if has(dir, "settings.gradle") or has(dir, "settings.gradle.kts") then
      gradle_root = dir -- keep overwriting while ascending: ends up outermost
    end
    if has(dir, "pom.xml") then
      maven_root = dir
    end
    if not nearest_build and (has(dir, "build.gradle") or has(dir, "build.gradle.kts")
        or has(dir, "pom.xml") or has(dir, "mvnw") or has(dir, "gradlew")) then
      nearest_build = dir
    end
    if has(dir, ".git") then
      git_root = dir
      break -- repo boundary
    end
    local parent = vim.fn.fnamemodify(dir, ":h")
    if parent == dir then
      break
    end
    dir = parent
  end

  -- No marker at all: plain Java folder (no build tool, no git), e.g. an
  -- IntelliJ-only project whose source root lives in its .iml. Use the source
  -- root implied by the `package` line: for com/acme/Demo.java declaring
  -- `package com.acme;` that's two levels up. Rooting at the file's own folder
  -- makes jdtls flag every file with
  --   The declared package "com.acme" does not match the expected package ""
  local source_root = file_dir
  for _, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, 50, false)) do
    local pkg = line:match("^%s*package%s+([%w_.]+)%s*;")
    if pkg then
      for _ in pkg:gmatch("[^.]+") do
        source_root = vim.fn.fnamemodify(source_root, ":h")
      end
      break
    end
  end
  return gradle_root or maven_root or nearest_build or git_root or source_root
end

local root_dir = find_project_root()

-- Per-project workspace cache. Keyed off root_dir rather than getcwd(): the
-- cwd depends on where nvim happened to be launched, so the same project
-- opened from two directories used to get two workspaces (re-indexing every
-- time), and two projects opened from the same cwd used to share one.
local workspace_dir = vim.fn.stdpath("cache")
  .. "/jdtls-workspace/"
  .. vim.fn.fnamemodify(root_dir, ":p:h:t")
vim.list_extend(cmd, { "-data", workspace_dir })

-- Gradle/Maven home: only set if explicitly configured via env var.
-- Neither install location is OS-portable to hardcode (Homebrew/SDKMAN paths
-- vary by machine) — omitting `home` lets jdtls fall back to project wrapper
-- scripts (gradlew/mvnw), which is correct for the vast majority of projects.
local gradle_home = vim.env.GRADLE_HOME
local maven_home  = vim.env.MAVEN_HOME

local config = {
  cmd = cmd,

  root_dir = root_dir,

  capabilities = require("cmp_nvim_lsp").default_capabilities(),

  settings = {
    java = {
      home = java_home,
      eclipse = { downloadSources = true },
      configuration = {
        updateBuildConfiguration = "interactive",
        runtimes = {
          {
            name = jdk_runtime_name(java_home),
            path = java_home,
          },
        },
      },
      maven = {
        downloadSources  = true,
        updateSnapshots  = true,
        defaultMojoExecutionAction = "warn",
      },
      gradle = {
        enabled = true,
        home    = gradle_home,
      },
      implementationsCodeLens = { enabled = true },
      referencesCodeLens      = { enabled = true },
      references = { includeDecompiledSources = true },
      inlayHints = {
        parameterNames = { enabled = "all" },
      },
      format = {
        enabled = true,
        settings = {
          -- Per-project formatter XML takes precedence; falls back to Google style
          url     = vim.fn.glob(root_dir .. "/eclipse-formatter.xml"),
          profile = "GoogleStyle",
        },
      },
      signatureHelp = { enabled = true },
      completion = {
        favoriteStaticMembers = {
          "org.junit.Assert.*",
          "org.junit.jupiter.api.Assertions.*",
          "org.mockito.Mockito.*",
          "org.mockito.ArgumentMatchers.*",
          "java.util.Objects.requireNonNull",
          "java.util.Objects.requireNonNullElse",
        },
        -- No "com.sun.*": it hid public JDK APIs such as
        -- com.sun.net.httpserver.HttpServer from completion and auto-import.
        -- JDK internals live in unexported packages, so jdtls never offers them.
        filteredTypes = {
          "io.micrometer.shaded.*",
          "java.awt.*", "jdk.*", "sun.*",
        },
        -- "off": Enter leaves the cursor inside the parens in insert mode.
        -- true guessed args (e.g. `null`) and dropped into select mode on them.
        guessMethodArguments = "off",
      },
      sources = {
        organizeImports = {
          starThreshold       = 9999,
          staticStarThreshold = 9999,
        },
      },
      codeGeneration = {
        toString = {
          template = "${object.className}{${member.name()}=${member.value}, ${otherMembers}}",
        },
        hashCodeEquals = { useJava7Objects = true },
        useBlocks = true,
      },
      import = {
        gradle = {
          enabled = true,
          home    = gradle_home,
        },
        maven = {
          enabled = true,
          home    = maven_home,
        },
        exclusions = {
          "**/node_modules/**", "**/.metadata/**",
          "**/archetype-resources/**", "**/META-INF/maven/**",
        },
      },
    },
  },

  init_options = {
    bundles = bundles,
  },

  on_attach = function(client, bufnr)
    -- Register DAP capabilities with jdtls
    if #bundles > 0 then
      require("jdtls").setup_dap({ hotcodereplace = "auto" })
      require("jdtls.dap").setup_dap_main_class_configs()
    end

    local map = function(lhs, rhs, desc, mode)
      mode = mode or "n"
      vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = "Java: " .. desc })
    end

    -- Shared LSP keymaps (Ctrl+B, ⌘B, ⌥⌘B, Alt+F7, ...) come from the LspAttach
    -- autocmd in lua/plugins/lsp.lua, which covers jdtls too. Java-only extras below.

    -- ── Java-specific IntelliJ keymaps ─────────────────────────────────────────
    -- IntelliJ: Alt+Insert → Generate (constructors, getters, toString, etc.)
    -- jdtls has no standalone `generate()` function (that name only exists
    -- under `jdtls.tests`, for generating test scaffolding) — its "generate
    -- constructor/toString/equals&hashCode/delegate" actions are surfaced as
    -- regular LSP code actions, so this opens the code-action menu.
    map("<A-Insert>", vim.lsp.buf.code_action, "Generate code (Alt+Insert)")
    map("<A-Insert>", vim.lsp.buf.code_action, "Generate code (Alt+Insert)", "i")

    -- IntelliJ: Ctrl+Alt+O → Optimize / organize imports
    map("<C-A-o>", jdtls.organize_imports, "Organize imports (Ctrl+Alt+O)")
    map("<C-A-o>", jdtls.organize_imports, "Organize imports (Ctrl+Alt+O)", "i")

    -- Extract refactorings (no direct IntelliJ equivalent, via <leader>j)
    map("<leader>jv", jdtls.extract_variable, "Extract variable")
    map("<leader>jv", jdtls.extract_variable, "Extract variable", "x")
    map("<leader>jm", jdtls.extract_method,   "Extract method")
    map("<leader>jm", jdtls.extract_method,   "Extract method", "x")
    map("<leader>jc", jdtls.extract_constant, "Extract constant")

    -- Test running (requires vscode-java-test bundle — currently disabled,
    -- see has_test_bundle comment above)
    -- test_nearest_method runs with DAP attached (noDebug=false by default)
    -- pass noDebug=true for a plain run without the debugger
    if has_test_bundle then
      local dap = require("jdtls.dap")
      -- IntelliJ: Shift+F10 → Run test (no debugger)
      map("<S-F10>", function() dap.test_nearest_method({ config_overrides = { noDebug = true } }) end,  "Run test method (Shift+F10)")
      -- IntelliJ: Shift+F9 → Debug test (with debugger attached)
      map("<S-F9>",  function() dap.test_nearest_method() end, "Debug test method (Shift+F9)")
      map("<leader>jt", function() dap.test_nearest_method() end,  "Test nearest method")
      map("<leader>jT", function() dap.test_class() end,           "Test class")
    end

    -- Update project config when build files change
    map("<leader>ju", jdtls.update_project_config, "Update project config")
  end,
}

-- start_or_attach is idempotent: reattaches to existing server for the same project
local start_ok, start_err = pcall(function() require("jdtls").start_or_attach(config) end)
if not start_ok then
  vim.notify("jdtls: failed to start — " .. tostring(start_err), vim.log.levels.WARN)
end

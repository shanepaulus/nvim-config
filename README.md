# nvim-config

A full IntelliJ-like Neovim IDE configuration. Built to make the transition from IntelliJ/JetBrains as seamless as possible — IntelliJ keyboard shortcuts work in both Normal and Insert mode, and the custom `shane_paulus` colorscheme is converted from the original IntelliJ theme.

## Features

- IntelliJ keyboard shortcuts (Ctrl+B, Alt+Enter, Shift+F6, Ctrl+D, etc.)
- Custom `shane_paulus` dark colorscheme (ported from IntelliJ)
- Java LSP via `nvim-jdtls` (Lombok, DAP debugging, test runner, code generation)
- LSP for Go, Python, TypeScript, Vue, HTML, CSS, Tailwind, JSON, YAML, XML, Lua, Bash, C#/.NET (`roslyn_ls`, requires the .NET SDK on `PATH`)
- Auto-closing/renaming HTML/JSX/Vue tags via `nvim-ts-autotag`
- Telescope fuzzy finder (Ctrl+Shift+N, Ctrl+Shift+F, Ctrl+E)
- neo-tree file explorer (Alt+1)
- DAP debugging with UI (F5/F8/F7/F9)
- Format on save via conform.nvim (Prettier for Vue, React/JSX/TSX, JS/TS, HTML and web styles)
- Git integration via gitsigns + lazygit + vim-fugitive (IntelliJ-style Annotate blame column)
- Completion via nvim-cmp + LuaSnip
- Claude Code agent mode via claudecode.nvim (live diffs, selection context, `<leader>c*`)
- Call hierarchy: callers (Ctrl+Alt+H) / callees (Ctrl+Alt+Shift+H)
- Breadcrumbs in the winbar via dropbar.nvim (Alt+Home to jump in)
- Bookmarks on global marks A–Z: F11 toggle (gutter shows 1–9, then letters), Ctrl+Shift+1…9 set numbered, Ctrl+1…9 jump, Shift+F11 list, `:BookmarksClear` removes all
- Shortcut finder (F1): searchable list of every shortcut in this config, Enter runs it
- Local History via Neovim 0.12's built-in undo tree (`<leader>uu`; needs nvim 0.12+)

## Requirements

### Neovim

Version **0.11+** is required (the config uses `vim.lsp.config` / `vim.lsp.enable` — the native 0.11 API).

```bash
# Ubuntu/Debian — install from the Neovim PPA or download the appimage
sudo add-apt-repository ppa:neovim-ppa/unstable
sudo apt update && sudo apt install neovim

# macOS
brew install neovim
```

### System dependencies

These need to be on your `PATH`:

| Tool | Purpose | Install |
|------|---------|---------|
| `git` | plugin manager | system package |
| `fd` | telescope file search | `cargo install fd-find` or [release](https://github.com/sharkdp/fd/releases) |
| `fzf` | fuzzy matching | `brew install fzf` / `apt install fzf` |
| `lazygit` | git UI (F4) | [release binary](https://github.com/jesseduffield/lazygit/releases) (no `apt` package on Ubuntu/Debian/Mint — see snippet below) · `brew install lazygit` (macOS) · [full install docs](https://github.com/jesseduffield/lazygit#installation) |
| `vim-fugitive` (bundled, no install) | `:Git blame` annotate column (`<leader>ga`) | installed automatically by lazy.nvim |
| `ripgrep` | live grep | `brew install ripgrep` / `apt install ripgrep` |
| `node` + `npm` | TypeScript / Vue language servers | [nodejs.org](https://nodejs.org) / `brew install node` |
| `dotnet` (.NET SDK **10.0.400**, pinned) | C# / `roslyn_ls` — optional; the server is only installed when `dotnet` is on `PATH` | `curl -fsSL https://dot.net/v1/dotnet-install.sh \| bash -s -- --version 10.0.400` (installs to `~/.dotnet`, no root, works on both Linux and macOS/Apple Silicon) |
| `xclip` / `wl-clipboard` | system clipboard (Linux only — macOS uses built-in `pbcopy`) | `apt install xclip` (X11) / `apt install wl-clipboard` (Wayland) |
| `claude` | Claude Code agent mode (`<leader>cc`) | [install](https://docs.claude.com/claude-code) |
| A [Nerd Font](https://www.nerdfonts.com/) | icons in the UI | set as your terminal font |

**Installing `lazygit` on Ubuntu/Debian/Mint** (no current `apt` package):
```bash
LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*')
curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz"
tar xf lazygit.tar.gz lazygit
sudo install lazygit /usr/local/bin
```

**Why the .NET version is pinned, not `--channel LTS`:** the C# auto-import fix (see Troubleshooting)
works around a real bug in a specific `roslyn_ls` build — a stale/truncated completion response
that under-reports as complete. `--channel LTS` resolves to whatever the latest LTS build is *at
install time*, which drifts: a Mac set up next month could pull a newer SDK, a newer Roslyn, and
inherit a different (unverified) version of that bug, or none at all. Pinning `--version 10.0.400`
guarantees the exact SDK this fix was built and measured against. Bump this pin deliberately, and
re-run `./tests/autoimport.sh cs` after, rather than letting it float.

### Java (if you work with Java projects)

- **JDK 17+** on your `PATH` — `jdtls` will auto-detect it via `java -XshowSettings:all`
- **Gradle** is expected at `/opt/gradle` — change `java.gradle.home` in `ftplugin/java.lua` if yours is elsewhere
- **Maven** is expected at `/opt/maven` — change `java.import.maven.home` similarly

> Mason installs `jdtls`, `java-debug-adapter`, and `java-test` automatically on first launch — you don't need to install them manually.

## Installation

```bash
# 1. Back up any existing config
mv ~/.config/nvim ~/.config/nvim.bak   # skip if you have nothing to save

# 2. Clone this repo as your Neovim config
git clone https://github.com/shanepaulus/nvim-config ~/.config/nvim

# 3. Launch Neovim — lazy.nvim bootstraps itself and installs all plugins
nvim
```

On the **first launch**:
1. `lazy.nvim` clones and installs all plugins (~1-2 min)
2. `mason-tool-installer` downloads LSP servers and formatters (~5-10 min)
3. **Restart Neovim** after Mason finishes
4. Open a Java file — `jdtls` indexes your project on first open (15-60s)

### Web formatting and indentation

Saving with `Ctrl+S`, `⌘S` (macOS), or `:w` runs Prettier for JavaScript,
TypeScript, React (`.jsx`/`.tsx`), Vue, HTML, CSS/SCSS/Less, JSON/JSONC, YAML,
GraphQL, MDX and Handlebars. Svelte and Astro are also mapped to Prettier;
install and configure `prettier-plugin-svelte` or `prettier-plugin-astro` in
those projects. Conform prefers the project's `node_modules/.bin/prettier`
and falls back to Mason's installed Prettier, respecting project formatting
settings and `.prettierignore`.

While typing, Tree-sitter handles indentation with a two-space default for web
files, including Vue, Svelte and Astro. A project's `.editorconfig` can override
the indentation settings. Prettier formats on save, rather than after each
keystroke. To format immediately, use `Ctrl+Alt+L` (`⌥⌘L` on macOS).

If saving doesn't format a file, run `:ConformInfo` in that buffer to see the
selected formatter and its log. Syntax errors, ignored files, and missing
project plugins can prevent formatting.

### ⚠️ New Mac? Two files outside this repo need setting up

This repo only syncs `~/.config/nvim`. On every new Mac, set up these two by hand as well, or ⌘/⌥ shortcuts and Java navigation won't work:

**1. Ghostty config**: `~/.config/ghostty/config` (create it, it doesn't exist by default)

```
macos-option-as-alt = true

# Font: match the Linux setup (JetBrains Mono ships inside Ghostty, nothing to install).
# font-thicken brings macOS's thinner rendering closer to Linux; drop it if too bold.
font-family = JetBrains Mono
font-size = 13
font-thicken = true

# Colors: make the theme look as vivid and crisp as on Linux.
# macOS color-manages hex colors as sRGB, which mutes neon themes like
# shane_paulus; display-p3 maps them onto the Mac's wider gamut instead.
window-colorspace = display-p3
# macOS defaults to "native" blending, which darkens the edges of colored
# text on dark backgrounds; Linux's default avoids that.
alpha-blending = linear-corrected

# Release Ghostty defaults that collide with the IntelliJ-style maps:
# new split, close surface, select all, search selection (⌘E), prev/next split, goto tab 1 (⌘1).
# Ghostty rejects trailing comments on a line, so keep comments on their own lines.
keybind = super+d=unbind
keybind = super+w=unbind
keybind = super+a=unbind
keybind = super+e=unbind
keybind = super+left_bracket=unbind
keybind = super+right_bracket=unbind
keybind = super+physical:one=unbind
keybind = super+digit_1=unbind
# Shift+Home/End select to line start/end in Neovim (Ghostty binds them to scrollback)
keybind = shift+home=unbind
keybind = shift+end=unbind
```

Then validate it and **fully quit Ghostty (⌘Q)** and reopen it (new windows alone don't reload the Option-as-Alt setting):

```bash
/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config
```

Without `macos-option-as-alt`, Option types characters (`∫` for ⌥B) instead of acting as Alt, so `⌥⌘B`, `Ctrl+Alt+B`, `Alt+J/K`, `Alt+Enter`, `Alt+F7` all do nothing.

**2. `JAVA_HOME` in `~/.zshrc`** (Homebrew JDK): point it at the real JDK home, **not** `/opt/homebrew/opt/openjdk` (that's a wrapper with only `bin/` symlinks):

```bash
export JAVA_HOME="/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
```

`ftplugin/java.lua` copes with the wrapper path on its own, but Maven/Gradle and other tools need the correct one.

**Quick check afterwards:** open any code file in `nvim`, put the cursor on a function call and press `⌘B` (definition) and `⌥⌘B` (implementation).

### Linux: Ghostty keybindings

Ghostty's Linux defaults grab keys this config needs: `Alt+1`–`Alt+9` (switch Ghostty tab — blocks `Alt+1` explorer, `Alt+4` terminal) and `Shift+Home`/`Shift+End` (scroll the scrollback — blocks selecting to line start/end). Release them in `~/.config/ghostty/config.ghostty`:

```
# Alt+N: Neovim panels (Alt+1 explorer, Alt+4 terminal), not Ghostty tabs
keybind = alt+1=unbind
keybind = alt+2=unbind
keybind = alt+3=unbind
keybind = alt+4=unbind
keybind = alt+5=unbind
keybind = alt+6=unbind
keybind = alt+7=unbind
keybind = alt+8=unbind
keybind = alt+9=unbind
keybind = alt+digit_1=unbind
keybind = alt+digit_2=unbind
keybind = alt+digit_3=unbind
keybind = alt+digit_4=unbind
keybind = alt+digit_5=unbind
keybind = alt+digit_6=unbind
keybind = alt+digit_7=unbind
keybind = alt+digit_8=unbind
# Shift+Home/End select to line start/end in Neovim (Ghostty binds them to scrollback)
keybind = shift+home=unbind
keybind = shift+end=unbind
```

Validate with `ghostty +validate-config`, then reload: `Ctrl+Shift+,`, or close **every** Ghostty window and reopen. All windows share one process, so opening a new window does not pick up the change. `ghostty +list-keybinds` shows what's active.

### Linux Mint (Cinnamon): free Alt+F7

Cinnamon binds `Alt+F7` to "move window", so Find usages never reaches Neovim. Release it:

```bash
gsettings set org.cinnamon.desktop.keybindings.wm begin-move "[]"
```

## Themes

The default is `shane_paulus` (converted from the IntelliJ theme). Press `<leader>uc` (Space u c)
to try others with live preview: arrows preview, Enter applies for this session, Esc reverts.
Installed extras (each loads only when picked): `monokai-pro-*`, `cyberdream`, `tokyonight-*`,
`catppuccin-*`, `kanagawa-*`, `rose-pine-*`. The statusline follows the active theme.

To make one permanent, change `vim.cmd.colorscheme("shane_paulus")` in `lua/plugins/ui.lua`.

Colors look duller on the Mac than on Linux? Add the `window-colorspace` and `alpha-blending`
lines from the Mac Ghostty config above, then fully quit Ghostty (⌘Q) and reopen it.

## Updating

```bash
# Pull latest config changes
cd ~/.config/nvim && git pull

# Inside Neovim, update plugins
:Lazy update

# Update Mason-managed LSP servers/tools
:MasonUpdate

# Check nothing broke (restart Neovim first)
./tests/run.sh
```

If a test fails, `:Lazy restore` rolls every plugin back to `lazy-lock.json`. If all pass, commit
`lazy-lock.json` so the working set is recorded.

## Key Bindings

`<leader>` is **Space**. Unless noted, keys work in Normal mode; most IntelliJ-style keys also work in Insert mode.

### Find any shortcut

Don't remember a key? Press **F1** (or `<leader>fk`): a searchable list of every shortcut in this
config with its description, built live from your setup, so it never goes stale. Type part of a
name (`rename`, `blame`, `bookmark`) or a key (`F11`), then **Enter** runs it, like IntelliJ's
Find Action. Ctrl+Shift+A isn't used because Ghostty reserves it for select-all.

Pressing `<leader>` and pausing also pops up which-key with the next available keys.

### Navigation (IntelliJ-style)

| Key | Action |
|-----|--------|
| `Ctrl+B` | Go to definition (jumps directly if there is one target, otherwise a pick-list popup at the cursor) |
| `Ctrl+Alt+B` | Go to implementation (jumps directly if there is one, otherwise a pick-list popup at the cursor) |
| `Alt+F7` | Find usages |
| `Ctrl+Alt+H` | Call hierarchy: who calls this method |
| `Ctrl+Alt+Shift+H` | Call hierarchy: what this method calls |
| `Ctrl+Shift+I` | Hover documentation |
| `Alt+Enter` | Code action / quick fix |
| `Shift+F6` | Rename symbol |
| `Ctrl+F12` | File structure |
| `Ctrl+Shift+O` | Workspace symbols |
| `Ctrl+Shift+N` (or `Ctrl+P`) | Find file by name |
| `Ctrl+N` | Symbols in current file |
| `Ctrl+Shift+F` (or `Ctrl+F`) | Live grep (search in files) — both bound to the same action, see note below |
| `Ctrl+E` | Recent files |
| `Ctrl+G` | Go to line number |
| `Alt+Left / Alt+Right` | Move to the open tab on the left / right |
| `Ctrl+Alt+Left / Ctrl+Alt+Right` | Jump back / forward |
| `Ctrl+Tab / Ctrl+Shift+Tab` | Next / previous buffer |
| `Ctrl+F4` | Close buffer |
| `F2` / `Shift+F2` | Next / previous error |
| `Alt+Home` | Jump into the breadcrumbs bar (letters pick a segment, `j`/`k` + `Enter` to jump). Clicking a segment also works |
| `]m` / `[m` | Next / previous method (`]]` / `[[` for class) |
| `Ctrl+H/J/K/L` | Move between split windows. `Ctrl+H` also works from inside a terminal (e.g. Claude panel → editor) |

### Editor

| Key | Action |
|-----|--------|
| `Ctrl+S` | Save |
| `Ctrl+Z` | Undo |
| `Ctrl+Y` / `Ctrl+Shift+Z` | Redo |
| `Ctrl+D` | Insert mode: duplicate line. Normal mode: select next occurrence (multi-cursor, see below) |
| `Ctrl+Shift+D` | Delete line |
| `Ctrl+/` | Toggle comment |
| `Ctrl+A` | Select all |
| `Shift+Arrows` / `Shift+Home/End` | Select text; plain arrows end the selection. From Insert mode typing replaces the selection (needs the Ghostty `shift+home/end` unbind) |
| `Ctrl+C` | Copy selection to clipboard; no selection: copy the line (works in Insert mode) |
| `Ctrl+X` (visual) | Cut to clipboard |
| `Ctrl+V` | Paste from clipboard |
| `Ctrl+Q` | Close buffer |
| `Alt+J / Alt+K` | Move line down / up |
| `Ctrl+Alt+W` | Toggle whitespace visibility |
| `Ctrl+Alt+L` | Format file |
| `Ctrl+Space` / `Backspace` | Extend / shrink selection by syntax node |
| `<leader>uu` | Local History: undo tree of every change, survives restarts. `j`/`k` previews, `Ctrl+L` back to the file, `Ctrl+S` keeps that version |
| `<leader>uc` | Switch theme with live preview: arrows preview, type to filter, `Enter` keeps it for this session, `Esc` reverts (see [Themes](#themes)) |
| `Shift+Alt+Enter/Up/Down/Left/Right` | Cycle alternatives (true↔false, &&↔\|\|, etc.) |

### Multi-cursor

| Key | Action |
|-----|--------|
| `Ctrl+D` (Normal) | Select word, press again to add the next occurrence |
| `Ctrl+Shift+L` | Select all occurrences |
| `Ctrl+Shift+Up` / `Ctrl+Shift+Down` | Add cursor above / below |
| `Esc` | Back to a single cursor |

### Bookmarks (IntelliJ-style)

Bookmarks are global marks, so they work across files and survive restarts. Bookmarks 1–9 show
their number in the gutter.

| Key | Action |
|-----|--------|
| `Ctrl+Shift+1…9` | Set bookmark N on this line (moves it if already used, removes it if already here) |
| `Ctrl+1…9` | Jump to bookmark N |
| `F11` | Toggle a bookmark on this line (next free number) |
| `Shift+F11` | List all bookmarks with preview |
| `:BookmarksClear` | Remove all bookmarks |

### Search (`<leader>f`)

| Key | Action |
|-----|--------|
| `<leader>fk` | Find shortcut / action (same as F1) |
| `<leader>fg` | Git-tracked files |
| `<leader>fw` | Grep word under cursor |
| `<leader>fb` | Open buffers |
| `<leader>fd` | Diagnostics |
| `<leader>fc` | Command history |

### Problems & structure

| Key | Action |
|-----|--------|
| `<leader>xx` | All diagnostics (Trouble) |
| `<leader>xX` | Current-file diagnostics |
| `<leader>xQ` / `<leader>xL` | Quickfix / location list |
| `<leader>cs` | Symbols panel (Trouble) |
| `<leader>co` | Code outline (Aerial) |

### Panels

| Key | Action |
|-----|--------|
| `Alt+1` | Toggle file explorer (neo-tree) |
| `Alt+4` | Toggle terminal panel (opens at the bottom, remembers last tab). Switching back to the terminal resumes typing; back to a file resumes Insert mode if you left it there |
| `<N>Alt+4` | Jump to/create terminal tab N (type the digit first in Normal mode, e.g. `2` then `Alt+4`) |

### Git Workflow (IntelliJ-style)

| Key | Action |
|-----|--------|
| `F4` (or `<leader>gg`) | Open LazyGit |
| `<leader>ga` | Annotate — persistent per-line blame column (`:Git blame`, IntelliJ "Annotate") |
| `<leader>gb` | Blame current line (popup) |
| `<leader>gtb` | Toggle live current-line blame (virtual text) |
| `<leader>gh` | File history |
| `<leader>gH` | Repo history |
| `<leader>gv` | Diff view (working tree) |
| `]h` / `[h` | Next / previous hunk |
| `<leader>gs` / `<leader>gr` | Stage / reset hunk |
| `<leader>gS` / `<leader>gR` | Stage / reset whole file |
| `<leader>gu` | Undo stage hunk |
| `<leader>gd` | Diff this file |

**Committing (inside LazyGit, `F4`):**
1. `space` on a file in the Files panel — stage/unstage it (`a` stages all)
2. `c` — commit message prompt, `Enter` to confirm
3. `P` — push, `p` — pull
4. `2` — jump to the commits/log panel (history), `Enter` on a commit to view its diff
5. `q` — quit back to Neovim

**Annotate / blame like IntelliJ:** `<leader>ga` opens a scroll-bound blame column down the left
side of the file (author, date, commit summary per line) via `vim-fugitive`'s `:Git blame` — press
`q` in the blame column to close it. gitsigns' `<leader>gb`/`<leader>gtb` only annotate the single
line under the cursor, not the whole file.

### Terminal Tabs (IntelliJ-style)

The terminal panel opens as a horizontal split at the bottom of the window, with numbered tabs — same on macOS and Linux, since none of these are Cmd-based chords.

| Key | Action |
|-----|--------|
| `Alt+T` | New terminal tab |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous terminal tab (while focused in a terminal) |
| `Ctrl+F4` | Close current terminal tab |
| `Ctrl+Up` / `Ctrl+Down` | Resize terminal panel height |

`Ctrl+Alt+T` was deliberately avoided for "new tab" — it's Cinnamon's (and some other Linux DEs') global "open terminal" shortcut and never reaches Neovim.

### Debugging (DAP)

| Key | Action |
|-----|--------|
| `F9` | Toggle breakpoint |
| `F5` | Continue |
| `F8` | Step over |
| `F7` | Step into |
| `Shift+F8` | Step out |
| `Ctrl+F2` | Stop |
| `<leader>dB` | Conditional breakpoint |
| `<leader>dl` | Log point |
| `<leader>dr` | REPL |
| `<leader>du` | Toggle debug UI |

### Java-specific

| Key | Action |
|-----|--------|
| `Shift+F10` | Run nearest test |
| `Shift+F9` | Debug nearest test |
| `Alt+Insert` | Generate code (constructors, getters, etc.) |
| `Ctrl+Alt+O` | Organize imports |
| `<leader>jv` | Extract variable |
| `<leader>jm` | Extract method |
| `<leader>jc` | Extract constant |

### AI (`<leader>c`)

| Key | Action |
|-----|--------|
| `<leader>cc` | Claude: toggle (Visual: send selection) |
| `Alt+C` | Claude: toggle from any mode, including inside the Claude panel |
| `<leader>ca` | Claude: add current file (Visual: add selection) |
| `<leader>cf` | Claude: focus |
| `<leader>cy` / `<leader>cn` | Claude: accept / reject diff |

### File Explorer (neo-tree, when focused)

| Key | Action |
|-----|--------|
| `Enter` or `l` | Open file / expand folder |
| `h` | Collapse folder |
| `a` | New file |
| `A` | New directory |
| `d` | Delete |
| `r` | Rename |
| `R` | Refresh |
| `I` | Toggle gitignored files |
| `?` | Show all keys |

### macOS (Ghostty)

On macOS the config additionally registers Cmd-based shortcuts mirroring the **stock macOS IntelliJ keymap**, alongside all the Ctrl/Alt bindings above. Neovim ≥ 0.10 receives ⌘ chords from Ghostty via the kitty keyboard protocol as the `D-` (super) modifier.

| Key | Action |
|-----|--------|
| `⌘S` | Save |
| `⌘Z` / `⇧⌘Z` | Undo / Redo |
| `⌘A` | Select all |
| `⌘C` (visual) / `⌘V` | Copy / paste clipboard |
| `⌘D` | Duplicate line |
| `⌘⌫` | Delete line |
| `⌘/` | Toggle comment |
| `⌘L` | Go to line number |
| `⌘[` / `⌘]` | Jump back / forward |
| `⌘W` | Close buffer |
| `⌘B` / `⌥⌘B` | Go to definition / implementation |
| `⌘Y` | Hover documentation (quick definition) |
| `⇧⌘O` | Find file by name |
| `⌘E` | Recent files |
| `⇧⌘F` | Live grep (search in files) |
| `⌥⌘O` | Workspace symbols |
| `⌥⌘L` | Format file |
| `⌘1` | Toggle file explorer |
| `⌘F2` | Debug: stop |

Required `~/.config/ghostty/config` on the Mac — Option must act as Alt (for `Alt+J/K`, `Alt+1`, `Alt+4`, `Alt+T`, `Alt+Enter`, `Alt+F7`), and Ghostty's own ⌘ bindings must be released for the chords Neovim needs:

```
macos-option-as-alt = true

# Font: match the Linux setup (JetBrains Mono ships inside Ghostty, nothing to install).
# font-thicken brings macOS's thinner rendering closer to Linux; drop it if too bold.
font-family = JetBrains Mono
font-size = 13
font-thicken = true

# Colors: make the theme look as vivid and crisp as on Linux.
# macOS color-manages hex colors as sRGB, which mutes neon themes like
# shane_paulus; display-p3 maps them onto the Mac's wider gamut instead.
window-colorspace = display-p3
# macOS defaults to "native" blending, which darkens the edges of colored
# text on dark backgrounds; Linux's default avoids that.
alpha-blending = linear-corrected

# Release Ghostty defaults that collide with the IntelliJ-style maps:
# new split, close surface, select all, search selection (⌘E), prev/next split, goto tab 1 (⌘1).
# Ghostty rejects trailing comments on a line, so keep comments on their own lines.
keybind = super+d=unbind
keybind = super+w=unbind
keybind = super+a=unbind
keybind = super+e=unbind
keybind = super+left_bracket=unbind
keybind = super+right_bracket=unbind
keybind = super+physical:one=unbind
keybind = super+digit_1=unbind
# Shift+Home/End select to line start/end in Neovim (Ghostty binds them to scrollback)
keybind = shift+home=unbind
keybind = shift+end=unbind
```

Check the exact defaults on your Ghostty version with `ghostty +list-keybinds --default` — any ⌘ chord left unbound passes through to Neovim automatically. `⌘C`/`⌘V` need no unbinding: Ghostty's copy only fires when a terminal selection exists, and its paste works in Neovim via bracketed paste.

Testing note: the Cmd maps are gated on `has("mac")`; set `NVIM_MAC_KEYS=1` to force-register them on Linux (see `lua/config/util.lua`).

**If `⌘B` / `⌥⌘B` (or any ⌘ chord) do nothing:**

1. Confirm Ghostty isn't swallowing the chord itself: `ghostty +list-keybinds --default | grep -i "super+b\|super+alt+b\|super+opt+b"`. Ghostty intercepts some Alt combos before the kitty protocol ever sees them (it does this for `alt+left`/`alt+right` by default); if `super+b` or `super+alt+b` shows up, unbind it the same way as the entries above.
2. Confirm Ghostty is sending the kitty-protocol sequence at all: open Ghostty's inspector (`⌘⌥I`) → Keyboard tab, press the chord, and check a CSI-u sequence is emitted rather than nothing/a plain byte.
3. Confirm Neovim is requesting/receiving it: `:echo has('nvim-0.10')` (need ≥0.10), then in Neovim run `:lua vim.on_key(function(k) vim.print(k) end)`, press the chord, and check `:messages` for the raw bytes.
4. If step 2 shows nothing reaches the pty, `macos-option-as-alt = true` may not be set, or the Ghostty version predates full kitty-protocol support — update Ghostty and re-check.

## Troubleshooting

**Colors look wrong:**
```
:set termguicolors
```
If that fixes it, ensure your terminal supports 24-bit color (most modern terminals do).

**LSP not starting:**
```
:checkhealth vim.lsp
:LspInfo
```

**Java: go-to-definition/implementation does nothing, bogus errors in every file (macOS / Homebrew):**
Check `~/.cache/nvim/jdtls-workspace/<project>/.metadata/.log` for `Missing system library` or
`Unable to locate JDK types`. It means jdtls was handed a folder that isn't a real JDK home. The usual cause is
`export JAVA_HOME="/opt/homebrew/opt/openjdk"`: that's Homebrew's wrapper (only `bin/` symlinks). The real JDK is
under `libexec/openjdk.jdk/Contents/Home`:
```bash
export JAVA_HOME="/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
```
`ftplugin/java.lua` now resolves the wrapper path on its own, but a correct `JAVA_HOME` keeps Maven/Gradle happy too.
After fixing, delete the stale workspace (`rm -rf ~/.cache/nvim/jdtls-workspace/<project>`) and reopen the file.
The `sun.misc.Unsafe` / `final field mutation` / `incubator modules` warnings in `lsp.log` are harmless noise from newer JDKs.

**LSP shortcuts (Ctrl+B, ⌘B, Alt+F7, ...) missing in some languages but not others:** the shared LSP keymaps
live in an `LspAttach` autocmd in `lua/plugins/lsp.lua`, so they apply to every server. Don't move them back into
`vim.lsp.config("*", { on_attach = ... })`: that is the lowest-priority layer, and nvim-lspconfig's own
`basedpyright`, `ts_ls` and `roslyn_ls` configs define an `on_attach` that silently replaces it (Python, JS/TS/Vue and
C# lost every LSP shortcut that way). Check a buffer with `:verbose nmap <C-b>`.

**⌥ shortcuts (Alt+J/K, Ctrl+Alt+B, ⌥⌘B) do nothing on macOS:** Ghostty is missing
`macos-option-as-alt = true` (see "macOS (Ghostty)" above). Validate the config with
`/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config`, then fully quit and reopen Ghostty.

**jdtls failing on Java files:**
```
# Check if Mason installed jdtls correctly
:echo glob(stdpath('data')..'/mason/packages/jdtls/bin/jdtls')

# If lombok line errors: check if lombok.jar exists
:echo glob(stdpath('data')..'/mason/packages/jdtls/lombok.jar')
```

**Wrong error line numbers after editing config:**
```bash
rm -rf ~/.cache/nvim/luac
```
Then restart Neovim. Stale bytecode cache.

**Ctrl+Shift / Ctrl+Alt shortcuts not working in terminal:**
Without the Kitty keyboard protocol (or an equivalent CSI-u mode), a terminal can't distinguish e.g. `Ctrl+Shift+F` from `Ctrl+F` at the protocol level — both send the identical byte — so most default Linux terminals (GNOME Terminal, xterm, etc.) deliver the plain, un-shifted combo to Neovim instead. Terminals known to send the full combo correctly: WezTerm, Alacritty, Kitty.

Where this bites, the fix used in this config is to bind the same action to both the "real" IntelliJ chord and its Shift-stripped fallback (e.g. `Ctrl+Shift+F` and `Ctrl+F` both trigger live grep; `Ctrl+Shift+N` and `Ctrl+P` both trigger find-file) so it works everywhere regardless of terminal capability. If you hit a shortcut in this README that doesn't have a fallback yet and isn't working, that's the same root cause — either switch to a terminal with full keyboard-protocol support, or add a `<C-x>`-style fallback mapping next to the `<C-S-x>` one in the relevant `lua/plugins/*.lua` file.

**Global search (`Ctrl+Shift+F`/`Ctrl+F`) does nothing, but find-file (`Ctrl+P`) works fine:**
This is a missing `ripgrep` install, not a keybinding problem. `find_files` (`Ctrl+P`) falls back through `rg` → `fd` → plain `find`, and `find` is always present on Linux — so it silently keeps working even without `rg`. `live_grep` has no such fallback; it hard-requires `rg` and just does nothing without it. Check with:
```bash
rg --version
```
If that fails, install it (`fd` is optional — only speeds up/improves `find_files`, not required):
```bash
sudo apt install ripgrep fd-find   # Debian/Ubuntu/Mint
brew install ripgrep fd            # macOS
```
No restart or config change needed after installing — Telescope picks it up on the next search.

**Yanking in Neovim doesn't reach the system clipboard (paste into another app gives the wrong text):**
`opt.clipboard = "unnamedplus"` does not talk to the OS by itself — it delegates to an external
provider, and on Linux none of them ship with Neovim. Without `xclip`/`xsel` (X11) or `wl-clipboard`
(Wayland) every yank stays inside Neovim and nothing warns you at startup. macOS is unaffected:
`pbcopy`/`pbpaste` are always present. Check with:
```
:checkhealth vim.provider
```
A `clipboard: No provider` line is the confirmation. Install one:
```bash
sudo apt install xclip          # X11 (echo $XDG_SESSION_TYPE == x11)
sudo apt install wl-clipboard   # Wayland
```
As a safety net, `lua/config/options.lua` falls back to OSC 52 when no provider is found, so copying
still works over SSH or on a bare box — the terminal itself carries the yank. That fallback is
copy-only: pasting reads Neovim's own register, because an OSC 52 clipboard *read* makes most
terminals prompt (or hang) on every `p`. Installing a real provider restores true two-way sync and
disables the fallback automatically.

**Java completion returns nothing (`this.` shows no fields/methods), but the file still highlights:**
Check the diagnostics on line 1 of the file — the giveaway is:
```
<File>.java is a non-project file, only syntax errors are reported
```
jdtls attached but never imported the build, so it has no classpath and no semantic model: syntax
highlighting keeps working while completion, go-to-definition and find-usages all come back empty.
The usual cause is jdtls rooting itself at a **submodule** instead of the real build root — a Gradle
subproject whose `build.gradle(.kts)` resolves `libs.*` from a root `gradle/libs.versions.toml`
cannot be configured standalone. `ftplugin/java.lua` picks the outermost `settings.gradle(.kts)`
(Gradle) or `pom.xml` (Maven aggregator), bounded by the enclosing git repo, so this should resolve
itself. Confirm which root it chose:
```
:lua =vim.lsp.get_clients({ bufnr = 0 })[1].root_dir
```
It must be the directory holding `settings.gradle(.kts)` / the parent `pom.xml`, not the submodule.
If a stale workspace is cached from a previous bad root, clear it and reopen:
```bash
rm -rf ~/.cache/nvim/jdtls-workspace/<project-name>
```
Importing a Gradle/Maven project also makes jdtls write Eclipse metadata (`.project`, `.classpath`,
`.settings/`, `bin/`) into the project — add those to the project's `.gitignore`.

**Bookmarks, breadcrumbs, call hierarchy, shortcut finder or local history not working:**
```bash
nvim --headless -i NONE -c "luafile tests/features.lua"   # -i NONE keeps test marks out of your shada
```

**Completion works but auto-import doesn't (or Vue files get no completion at all):**
Run the suite — it drives a real Neovim per language, types an unimported symbol, confirms the
completion and asserts the import statement actually landed:
```bash
./tests/autoimport.sh            # everything available
./tests/autoimport.sh vue java   # just these
```
A missing toolchain reports SKIP, never FAIL. Two things this has caught:

- **Vue: `ts_ls` attaches but answers nothing.** `vue_ls` runs in hybrid mode and handles only the
  template/style blocks; TypeScript comes from `ts_ls`. Plain `tsserver` cannot parse a single-file
  component, so unless it loads `@vue/typescript-plugin` it returns no completions, no auto-imports
  and no types for `.vue` buffers — while `:LspInfo` still shows both servers happily attached,
  which makes it read as a completion bug rather than a missing plugin.
- **Python: pyright has no library index.** Stock pyright only auto-imports symbols from files it
  has already parsed, so `Path` never offers `from pathlib import Path`. The index that makes this
  work in Pylance is closed-source, so this config uses **basedpyright**, the drop-in fork that
  ships one.

**C#: `roslyn_ls` answers completion requests with a stale, truncated list.**
Immediately after a keystroke, `roslyn_ls` returns a *truncated* completion list but marks it
`isIncomplete = false` — nvim-cmp takes that as authoritative, caches the slice and never
re-queries, so the menu stays empty for anything past a couple of characters even though the
symbol exists. Measured, identical request, same buffer text, two timings:
```
+60ms   items=545   isIncomplete=false   StringBuilder absent   <- stale, falsely "complete"
+2000ms items=1000  isIncomplete=true    StringBuilder present
```
The settle time varies with project size and machine — a single fixed delay (250ms, 500ms, 800ms
were each tried) is not reliable. `lua/plugins/completion.lua` works around this for `cs` buffers
only: on every keystroke it re-issues `cmp.complete()` on a short retry ladder (400/1000/2000ms),
stopping as soon as the menu has entries. Every other language's server reports `isIncomplete`
honestly and needs none of this. Covered by `./tests/autoimport.sh cs` (requires the .NET SDK —
see the dependency table above).

## Structure

```
~/.config/nvim/
├── init.lua                  # Entry point: lazy.nvim bootstrap
├── colors/
│   └── shane_paulus.lua      # Custom colorscheme (IntelliJ port)
├── ftplugin/
│   └── java.lua              # Java LSP via nvim-jdtls (per-buffer)
└── lua/
    ├── config/
    │   ├── autocmds.lua      # Filetype overrides, yank highlight
    │   ├── keymaps.lua       # Global IntelliJ-style keymaps
    │   └── options.lua       # Editor options
    └── plugins/
        ├── aerial.lua        # Code structure outline (Ctrl+F12 fallback)
        ├── claude.lua        # claudecode.nvim: Claude Code agent mode (<leader>c*)
        ├── completion.lua    # nvim-cmp + LuaSnip
        ├── dap.lua           # Debug adapter + UI
        ├── editor.lua        # autopairs, surround, multi-cursor, comments
        ├── formatter.lua     # conform.nvim (palantir-java-format, prettier, etc.)
        ├── git.lua           # gitsigns + lazygit + vim-fugitive (Annotate)
        ├── lsp.lua           # Mason + lspconfig (all non-Java LSPs)
        ├── neo-tree.lua      # File explorer
        ├── telescope.lua     # Fuzzy finder
        ├── terminal.lua      # toggleterm
        ├── treesitter.lua    # Syntax + textobjects
        ├── trouble.lua       # Diagnostics panel
        ├── ui.lua            # Colorscheme, lualine, bufferline, noice
        └── which-key.lua     # Key hint popups
```

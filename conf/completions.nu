# completions.nu — completion behaviour, the engine behind Tab, tool specs

# ── Behaviour ─────────────────────────────────────────────────────────────────
# defaults.nu sets `completions.algorithm` (fuzzy) and `completions.partial`;
# the rest is Nushell's (case-insensitive, quick completion, external
# commands from PATH). `config nu --doc` documents every completions.* key.
# The engine below honours algorithm and case_sensitive in its own filtering
# and ranks what it finds (docs/concepts/completion.md, "Filtering").

# ── The engine ────────────────────────────────────────────────────────────────
# modules/nu-complete: docs/concepts/completion.md explains it. In short, three layers:
#   1. Nushell's own completer (built-ins, flags, cell paths, files).
#   2. `@complete` externs with a spec per tool (completions/brew.nu, git.nu):
#      positional completion from the tool's own data, carapace as fallback.
#   3. The Tab menu source `nu-complete smart`, the only place that sees the
#      whole line: columns/operators/values for `ls | where ⌶`, no files after
#      commands that take no argument, no duplicate entries.
# nu-complete itself is loaded by conf/modules.nu, which runs first.
# Published for tooling; the const itself is parse-time and invisible to it.
$env.NU_SMART_TAB = $SMART_TAB

# ── Tool specs ────────────────────────────────────────────────────────────────
# One module per tool in completions/ (on NU_LIB_DIRS). `use` is parse-time,
# so these cannot sit inside `if (which brew ...)`; an extern for a tool that
# is not installed only ever affects completion, never execution.
use brew.nu *     # subcommands, flags, packages with descriptions, installed, taps
use git.nu *      # subcommands, branches by recency, remotes, changed files, stashes
use cargo.nu *    # subcommands, flags from --help, packages/targets/features of the workspace, crate names
use uv.nu *       # subcommands and flags from `uv -h`, Python versions, tools, the project's scripts, extras, groups, dependencies
# A completion you fetch or generate is YOURS: `nustro completion fetch
# docker` (from nu_scripts) and `nustro completion generate rg` (from the
# tool's carapace spec, fish/zsh completions, man page or --help) save it in
# your completions/, which comes first on NU_LIB_DIRS, and you wire it in
# from your own settings.nu with `use docker-completions.nu *`.

# ── External argument completer ───────────────────────────────────────────────
# When carapace is installed, its generated init file (nustro bootstrap tools setup)
# sets $env.config.completions.external.completer. The specs above hand it
# whatever they have no opinion on; without carapace those slots fall back to
# Nushell's own knowledge of a command and then to file paths.
#   brew install carapace  →  nustro bootstrap tools setup

# ── Tab: the smart menu ───────────────────────────────────────────────────────
# A custom menu is the only kind whose `source` closure gets the whole buffer
# (a `source` on the stock completion_menu is ignored by Nushell 0.115), so
# Tab is rebound to this one. Same look as completion_menu in keybindings.nu.
# SMART_TAB is a knob in defaults.nu.
if $SMART_TAB {
  $env.config.menus ++= [{
    name: smart_menu
    input_mode: cursor_prefix          # $buffer is the line up to the cursor
    marker: "| "
    type: {
      layout: columnar
      columns: 1
      col_width: 80
      col_padding: 2
    }
    style: {
      text: green
      selected_text: green_reverse
      description_text: yellow
      match_text: green
      selected_match_text: green_reverse
    }
    # Nushell binds a source's inputs by the names it declares: `buffer` the
    # line, `place` the slot at the cursor (`commandline complete --input`).
    # The old `{|buffer, position|}` still works, with a deprecation warning.
    source: {|buffer, place| nu-complete smart $buffer $place }
  }]
  # The stock Tab chain, pointed at the smart menu.
  $env.config.keybindings ++= [{
    name: smart_tab
    modifier: none
    keycode: tab
    mode: [emacs vi_normal vi_insert]
    event: {
      until: [
        { send: menu, name: smart_menu }
        { send: menunext }
        { edit: complete }
      ]
    }
  }]
}

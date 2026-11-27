# defaults.nu — every knob this distribution ships, with its default value.
#
# READ THIS FILE, DO NOT EDIT IT. It belongs to the distro and `git pull` will
# overwrite it. To change any value below, copy the line into your own
# settings.nu (next to your config.nu) and change it there:
#
#   nustro edit    opens your settings.nu
#   nustro knobs   every knob, its default, and your value
#
# Your settings.nu is sourced immediately after this file, so a `const` there
# shadows the one here and an `$env.` assignment there overwrites this one.
# Anything you do not mention keeps the value below, including knobs added by
# a later `git pull`.
#
# This file holds VALUES ONLY. Behaviour — hooks, menus, keybindings, the
# things that read these values — lives in conf/. Every $env.config key that
# exists:  config nu --doc | nu-highlight | less -R

# ── Colours ───────────────────────────────────────────────────────────────────
# Not a knob. The theme is chosen with `terminal theme use <name>` — one of Ghostty's
# 463 — and rendered for everything at once: tables, `ls`, bat and the prompt
# follow it, in this window and every new one. Until then the shell uses the
# terminal's own sixteen colours by name. docs/concepts/theming.md.

# ── Editor ────────────────────────────────────────────────────────────────────
# Candidates in order; the first one found on PATH becomes $env.EDITOR,
# $env.VISUAL and the Ctrl+O buffer editor. GUI editors need their blocking flag.
const EDITORS = [
  ["zed" "--wait"]
  ["nvim"]
  ["vim"]
  ["vi"]
]

# ── Line editing ──────────────────────────────────────────────────────────────
# emacs | vi | helix
$env.config.edit_mode = "vi"

# Paint an external command differently once it resolves on PATH, so a typo is
# visible before you press Enter (shape_external vs shape_external_resolved).
# Nushell ships this false: the highlighter looks the word up on PATH as you
# type. It used to be set by each of the four Catppuccin theme files, which is
# the wrong place — a theme runs after your settings.nu and would overwrite you.
$env.config.highlight_resolved_externals = true

# How the cursor looks per mode; it is how you see which vi mode you are in.
$env.config.cursor_shape.emacs = "line"
$env.config.cursor_shape.vi_insert = "line"
$env.config.cursor_shape.vi_normal = "block"

# Reedline abbreviations: `{ gs: "git status" }` expands in place as you type,
# so the full command is visible and editable before Enter — unlike an alias,
# which substitutes silently at parse time. None are shipped: an abbreviation
# is muscle memory and yours, not a distro's.
$env.config.abbreviations = {}

# The status line: one line under the one you are typing (Nushell 0.117),
# erased when the line runs. It shows the first parse or type error before
# you press Enter; with none, the signature of the command at the cursor with
# the parameter being typed emphasised, the type the pipeline outputs, and —
# for a line built only from const commands, `"a,b" | split row ","` — its
# value. Nushell's defaults, every part on. A command of a lazy module not
# loaded yet gets no line and no error (pty, 2026-11-27). `enable` false
# turns the whole line off; the other four switch one part each. Its colours
# are the theme's: `status_line` and `status_line_error` in themes/nushell.nu.
$env.config.status_line.enable = true
$env.config.status_line.errors = true
$env.config.status_line.signature = true
$env.config.status_line.type = true
$env.config.status_line.preview = true

# ── Banner ────────────────────────────────────────────────────────────────────
# true | "short" | false
$env.config.show_banner = false

# ── History ───────────────────────────────────────────────────────────────────
# "sqlite" keeps timestamps, cwd and exit codes and is queryable with `history`;
# "plaintext" is one command per line. These are read once at startup.
$env.config.history.file_format = "sqlite"
$env.config.history.max_size = 1_000_000
$env.config.history.isolation = false            # true: ↑ shows only this session's history
$env.config.history.sync_on_enter = true
$env.config.history.ignore_space_prefixed = true # " secret-cmd" stays out of history

# ── Tables ────────────────────────────────────────────────────────────────────
# Border style; `table --list` shows every option.
$env.config.table.mode = "markdown"
$env.config.table.index_mode = "always"
$env.config.table.header_on_separator = false
$env.config.table.show_empty = true
$env.config.footer_mode = 25              # repeat the header at the bottom past this many rows

# ── Values ────────────────────────────────────────────────────────────────────
$env.config.filesize.unit = "metric"      # kB/MB/GB; "binary" for KiB/MiB/GiB
$env.config.filesize.precision = 1
$env.config.float_precision = 2
$env.config.datetime_format.table = null  # null = humanised ("2 hours ago"); or a strftime string
$env.config.datetime_format.normal = null

# ── Errors ────────────────────────────────────────────────────────────────────
$env.config.error_style = "fancy"                     # "plain" for screen readers
$env.config.display_errors.exit_code = false          # externals already print their own error
$env.config.display_errors.termination_signal = true

# ── Filesystem ────────────────────────────────────────────────────────────────
$env.config.rm.always_trash = false       # true: `rm` moves to the system trash by default
$env.config.auto_cd_implicit = false      # require ./ or an absolute path to auto-cd

# ── Terminal integration ──────────────────────────────────────────────────────
# OSC escape sequences; every modern terminal supports these.
$env.config.shell_integration.osc2 = true      # window / tab title
$env.config.shell_integration.osc7 = true      # report cwd, so new tabs inherit it
$env.config.shell_integration.osc8 = true      # clickable links in `ls`
$env.config.shell_integration.osc133 = true    # prompt marks: jump between prompts
$env.config.shell_integration.osc633 = true    # VS Code's extension of osc133
$env.config.use_ansi_coloring = "auto"
$env.config.bracketed_paste = true
# true lets Tab and Ctrl+I be bound separately, which needs a terminal that
# implements the Kitty keyboard protocol. Ghostty and WezTerm do; `terminal
# current` is how you tell what you are in. Left false because it is a behaviour change and
# a shell started somewhere else would lose the keys.
$env.config.use_kitty_protocol = false

# ── Pager ─────────────────────────────────────────────────────────────────────
# -R keeps colour, -F quits when it fits on one screen, -X leaves output visible.
$env.PAGER = "less"
$env.LESS = "-RFX"

# ── Completion ────────────────────────────────────────────────────────────────
# Tab runs the pipeline-aware engine in modules/nu-complete (columns, operators
# and values for `where`/`get`/`select`..., no file noise after `ps`, one entry
# per command). false: Nushell's stock completion menu.
const SMART_TAB = true

# What the engine may run to offer columns and values — NU_COMPLETE_EVAL,
# safe | all | off — is the module's knob: modules/nu-complete/meta.nuon,
# rendered into settings.nu like every knob here.

# Partial completion: Tab first inserts what every candidate shares (`bits r`
# → `bits ro`), and only then opens the menu. It was off while Nushell's
# sourced menus replaced the wrong span after that insert (nushell#19053,
# fixed in 0.116.0; verified in a pty, 2026-09-27).
$env.config.completions.partial = true

# Keep the Tab menu open while you edit: Backspace refilters it instead of
# closing it, and Enter then takes the selected item rather than running the
# line. Nushell's default, off; works with the smart menu (pty, 2026-09-27).
$env.config.completions.persistent_menus = false

# How a candidate matches what is typed. "fuzzy": its letters in that order
# (`gsw` is `git switch`, `rgrep` is ripgrep), which Nushell ranks by match
# quality for its own candidates and the engine ranks in tiers for a spec's
# — starts with it, contains it, letters in order, and last a match only in
# the description (`brew install "silver searcher"` finds ripgrep). "prefix"
# and "substring" are Nushell's other two; the engine follows the same
# setting, and searches descriptions under substring too, never under prefix.
$env.config.completions.algorithm = "fuzzy"

# ── Modules ───────────────────────────────────────────────────────────────────
# Which modules this shell has. Each is a directory under modules/ with a
# mod.nu, a load.nu and a meta.nuon — docs/concepts/modules.md is the
# contract, `nustro module list` shows what is on.
#
# A module carries its OWN defaults, so its knobs are not listed in this file;
# `nustro knobs` reads them out of each module's meta.nuon. To add one of
# your own, drop it in <your>/modules/ and `use` it from your settings.nu.
const MODULES = [nustro nu-complete terminal agent odata worktree]

# Of those, the ones NOT parsed at startup. A lazy module is loaded by a
# pre_execution hook on the first line that mentions it — measured at 828 ns
# per Enter to check, against 18 ms (agent) and 97 ms (odata) to load.
#
# The catch, and it is inherent: pre_execution does not fire for `nu -c` or a
# script, so a lazy module is interactive-only and a script has to say
# `use odata *` itself. Move a name out of this list to have it always loaded.
const MODULES_LAZY = [terminal agent odata worktree]

# Extra words that should also trigger a lazy module, beyond its own name.
# `odata`'s `expand` is a pipeline stage that does not repeat the module name.
# `terminal` needs none: every command of it starts with the word.
const MODULES_TRIGGERS = { odata: [expand] }

# ── Updates ───────────────────────────────────────────────────────────────────
# How often an interactive shell checks whether the distro checkout is behind
# its remote. The check is a background `git fetch`, never on the startup
# path: a start reads the LAST result and prints one line when there is
# something to pull — `nustro upgrade` pulls it. 0sec: never check.
const UPDATE_CHECK_EVERY = 1day

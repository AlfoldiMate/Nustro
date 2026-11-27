# keybindings.nu — Reedline menus and keybindings
#
# Nushell's defaults are in effect: the columnar completion menu on Tab,
# history menu on Ctrl+R (atuin takes that key over when installed), help
# menu on F1. One key is overridden, on macOS: Ctrl+W, at the end of the file.
#
# Both lists merge into Nushell's defaults BY NAME: an entry with the same
# name as a default replaces it, anything else is added. To add or change a
# binding, append to the list — never assign the whole thing:
#   $env.config.keybindings ++= [{ name: ..., modifier: ..., keycode: ..., mode: [...], event: {...} }]
#   $env.config.menus ++= [{ name: ..., ... }]
# Remove a default binding by rebinding its key to `{ send: none }`.
#
# Abbreviations are a value, not behaviour: the `abbreviations` knob in
# defaults.nu.
#
# Discovery:
#   keybindings list          every modifier, keycode, event and edit
#   keybindings default       the defaults, as records you can copy
#   keybindings listen        press a key, see what Reedline calls it
#   $env.config.menus         the default menus, as records you can copy

# ── Menus ─────────────────────────────────────────────────────────────────────
# The default Tab menu is a 4-column grid, which is hard to scan for paths.
# Same name as the default → replaces it: one candidate per line, full width,
# so `ls <Tab>` and directory completions read as a list. With SMART_TAB
# (a knob in defaults.nu) Tab opens smart_menu from conf/completions.nu, which
# copies this look; this one stays for `keybindings` that name it.
$env.config.menus ++= [{
  name: completion_menu
  only_buffer_difference: false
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
    # Reedline underlines the matched part of each candidate unless told
    # otherwise; same colour as the rest turns that off.
    match_text: green
    selected_match_text: green_reverse
  }
}]

# ── Keys ──────────────────────────────────────────────────────────────────────
# macOS takes Ctrl+Right for Mission Control (the next Space), so what
# Reedline has on that key never reaches the shell: accept the next word of
# the history hint, or with no hint jump forward over a word. Ctrl+W does it
# there instead, in every mode. The cost is Ctrl+W's own default, deleting
# the word before the cursor, which Alt+Backspace does below.
if $nu.os-info.name == "macos" {
  $env.config.keybindings ++= [{
    name: word_right
    modifier: control
    keycode: char_w
    mode: [emacs vi_insert vi_normal]
    event: { until: [{ send: historyhintwordcomplete } { edit: movewordright }] }
  }]
}

# Delete the word before the cursor: Alt+Backspace (Option+Backspace on a
# Mac) and Ctrl+Backspace, on every platform. Reedline has the first in
# emacs mode only, and Ctrl+W and Ctrl+Backspace in vi insert — one taken
# above, and the other never arrives as itself: without the Kitty keyboard
# protocol a terminal sends Ctrl+Backspace as the byte 0x08, which is
# Ctrl+H, and Reedline has plain Backspace on that. So Ctrl+H is the word
# too, which is what makes Ctrl+Backspace work; the cost is Ctrl+H as a
# second Backspace. Alt+Backspace arrives as ESC DEL whatever the Option
# keys are set to type (`terminal option`).
$env.config.keybindings ++= [
  {
    name: delete_word_left
    modifier: alt
    keycode: backspace
    mode: [vi_insert vi_normal]
    event: { edit: backspaceword }
  }
  {
    name: delete_word_left_ctrl
    modifier: control
    keycode: char_h
    mode: [emacs vi_insert vi_normal]
    event: { edit: backspaceword }
  }
]

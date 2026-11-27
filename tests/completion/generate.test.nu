# `nustro completion generate`: Nushell's `generate completions` (0.117),
# with the distro's part — the file lands in the USER's completions/ and
# loads from there. The tool is a script of the test's own that prints a
# help text, so nothing depends on what this machine has installed.

use std/assert
use lib.nu *

# A `hellogen` that answers `--help`, alone in a directory to put on PATH.
def fake-tool []: nothing -> string {
  if $nu.os-info.name == "windows" { skip-test "the fake tool is a sh script" }
  let bin = scratch | path join bin
  mkdir $bin
  "#!/bin/sh
cat <<'EOF'
Usage: hellogen [OPTIONS] <NAME>

Greets somebody.

Options:
  -l, --loud           Shout the greeting
      --times <N>      How many times
  -h, --help           Print help
EOF
" | save ($bin | path join hellogen)
  ^chmod +x ($bin | path join hellogen)
  $bin
}

def "test generate writes externs into the user completions and Tab reads them" [] {
  let bin = fake-tool
  let dir = user-dir --settings "const UPDATE_CHECK_EVERY = 0sec\n"
  let made = with-env { PATH: ($env.PATH | prepend $bin) } { nu-l $dir 'nustro completion generate hellogen --source help' }
  assert equal $made.exit_code 0 $made.stderr
  let file = $dir.config | path join completions hellogen-completions.nu
  assert ($file | path exists) $made.stdout
  assert ($made.stdout =~ 'use hellogen-completions.nu \*') "the line that loads it is printed"
  let body = open --raw $file
  assert ($body =~ 'export extern "hellogen"') $body
  assert ($body =~ '--loud\(-l\)') $body

  # Wired in the way the printed line says, Nushell completes the flags itself.
  "const UPDATE_CHECK_EVERY = 0sec\nuse hellogen-completions.nu *\n" | save -f ($dir.config | path join settings.nu)
  let tab = nu-l $dir '"hellogen --lo" | commandline complete | to nuon'
  assert equal $tab.exit_code 0 $tab.stderr
  assert equal ($tab.stdout | from nuon) ["--loud"]
}

def "test generate refuses a tool that has a shipped spec" [] {
  let dir = user-dir --settings "const UPDATE_CHECK_EVERY = 0sec\n"
  let r = nu-l $dir 'nustro completion generate git'
  assert ($r.exit_code != 0) $r.stdout
  assert ($r.stderr =~ 'has a spec already') $r.stderr
  assert equal ($dir.config | path join completions git-completions.nu | path exists) false "and nothing is written"
}

def "test generate of a tool nothing knows is an error and writes nothing" [] {
  let dir = user-dir --settings "const UPDATE_CHECK_EVERY = 0sec\n"
  let r = nu-l $dir 'nustro completion generate no-such-tool-xyzzy'
  assert ($r.exit_code != 0) $r.stdout
  assert equal ($dir.config | path join completions no-such-tool-xyzzy-completions.nu | path exists) false
}

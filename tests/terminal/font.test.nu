# modules/terminal/font.nu against the fake ghostty: what Ghostty is asked
# about a family, the registry with what is installed, an install from a
# release archive (a fixture directory stands in for the release, through
# NERD_FONTS_RELEASE), and `terminal font use`. The font directory is under the run's
# fake HOME, so nothing is installed for real.
use lib.nu *
use std/assert
use terminal *
# What the module keeps to itself, by file: the two backends and the plumbing.
use terminal/ghostty.nu *
use terminal/wezterm.nu *
use terminal/registry.nu *
use terminal/theme.nu *
use terminal/palette.nu *
use terminal/font.nu *

def faces [fake: record, ...families: string] {
  $families | str join "\n" | save -f ($fake.root | path join faces)
}

def "test face asks Ghostty with no config loaded and the family last" [] {
  let fake = fake-ghostty
  faces $fake "Hack Nerd Font"
  assert equal (terminal font face "Hack Nerd Font") "Hack Nerd Font"
  assert equal (terminal font face "Nope Nerd Font") "JetBrains Mono" "an unknown family falls back to the built-in font"
  let call = ghostty-calls $fake | where {|c| $c.0 == "+show-face" } | first
  # `--config-default-files=false` must come before the family, or the
  # user's own font-family answers instead (the bug fixed in M10).
  assert equal $call ["+show-face" "--config-default-files=false" "--font-family=Hack Nerd Font" "--string=A"]
}

def "test list marks what Ghostty finds and what it is using" [] {
  let fake = fake-ghostty
  faces $fake "Hack Nerd Font" "FiraCode Nerd Font"
  "font-family = FiraCode Nerd Font Mono\n" | save ($fake.root | path join show-config)
  let rows = terminal font list
  assert equal ($rows | columns) [font installed current family what]
  assert equal ($rows | where installed | get font) [FiraCode Hack] "in registry order"
  assert equal ($rows | where current | get font) [FiraCode] "a variant of the family counts as current"
  assert equal ($rows | where font == Hack | get 0.family) "Hack Nerd Font"
  assert equal ($rows | length) 15
}

def "test TERMINAL_FONTS adds yours after the fifteen, and a name of theirs replaces it" [] {
  let fake = fake-ghostty
  faces $fake "Mine Nerd Font Mono"
  $env.TERMINAL_FONTS = [
    { name: "Mine", family: "Mine Nerd Font Mono" }
    { name: "Hack", family: "Hack Patched Nerd Font", what: "my own Hack" }
  ]
  let rows = terminal font list
  assert equal ($rows | length) 16
  assert equal ($rows | last 2 | get font) [Mine Hack] "yours last, in your order"
  assert equal ($rows | where font == Mine | get 0) { font: Mine, installed: true, current: false, family: "Mine Nerd Font Mono", what: "your own" }
  assert equal ($rows | where font == Hack | get family) ["Hack Patched Nerd Font"]
  let err = try { $env.TERMINAL_FONTS = [{ name: "NoFamily" }]; terminal font list; null } catch {|e| $e.msg }
  assert ($err | str contains "needs a name and a family") $err
}

def "test install of one of yours copies its four faces from source, .otf too" [] {
  let fake = fake-ghostty
  let src = scratch
  for f in [Regular Bold Italic BoldItalic] { $"not really a font: ($f)\n" | save ($src | path join $"MineNerdFontMono-($f).otf") }
  # The rest of a font-patcher output directory, which stays where it is.
  for f in [MineNerdFont-Regular.otf MineNerdFontMono-Light.otf README.md] { "noise\n" | save ($src | path join $f) }
  $env.TERMINAL_FONTS = [{ name: "Mine", family: "Mine Nerd Font Mono", source: $src }]
  terminal font install Mine --yes
  assert equal (ls (terminal font dir) | get name | path basename | sort) [MineNerdFontMono-Bold.otf MineNerdFontMono-BoldItalic.otf MineNerdFontMono-Italic.otf MineNerdFontMono-Regular.otf]
  assert equal (terminal font list | where font == Mine | get 0.installed) true
}

def "test install of one of yours without a source says so" [] {
  let fake = fake-ghostty
  $env.TERMINAL_FONTS = [{ name: "Mine", family: "Mine Nerd Font Mono" }]
  let err = try { terminal font install Mine --yes; null } catch {|e| $e.msg }
  assert ($err | str contains "no `source`") $err
}

def "test installed means the face Ghostty names starts with the family" [] {
  let fake = fake-ghostty
  # A face that merely contains the family is a different font.
  faces $fake "Not Hack Nerd Font"
  assert equal (terminal font list | where font == Hack | get 0.installed) false
}

# A release directory with Hack's archive: the four faces the installer
# wants, plus the noise a real archive has. .tar.xz on Linux, .zip elsewhere,
# the way `terminal font install` chooses.
def release-with-hack [--without-faces]: nothing -> string {
  let release = scratch
  let src = scratch
  let files = if $without_faces { [] } else { [Regular Bold Italic BoldItalic] | each {|f| $"HackNerdFont-($f).ttf" } }
  for f in ($files ++ [HackNerdFontMono-Regular.ttf HackNerdFontPropo-Bold.ttf README.md LICENSE]) {
    $"not really a font: ($f)\n" | save ($src | path join $f)
  }
  cd $src
  if $nu.os-info.name == "linux" {
    ^tar -cJf ($release | path join Hack.tar.xz) ...(ls | get name | path basename)
  } else {
    ^tar -a -cf ($release | path join Hack.zip) ...(ls | get name | path basename)
  }
  $release
}

def temp-dirs []: nothing -> list<string> {
  glob ($nu.temp-dir + "/nerd-font-*")
}

def "test install --archive takes exactly the four faces and cleans up" [] {
  let fake = fake-ghostty
  $env.NERD_FONTS_RELEASE = release-with-hack
  let before = temp-dirs
  terminal font install Hack --yes --archive
  let dest = terminal font dir
  assert ($dest | str starts-with $nu.home-dir) "the font dir is under HOME"
  assert equal (ls $dest | get name | path basename | sort) [HackNerdFont-Bold.ttf HackNerdFont-BoldItalic.ttf HackNerdFont-Italic.ttf HackNerdFont-Regular.ttf]
  assert equal (temp-dirs) $before "the temporary directory is removed"
}

def "test install waits for Ghostty to find the font it just installed" [] {
  let fake = fake-ghostty
  $env.NERD_FONTS_RELEASE = release-with-hack
  # The fake finds the files only from 600 ms on, the way macOS registers a
  # font after it lands (1.7 s after brew returned, measured 2026-09-19).
  ((date now) + 600ms | into int | into string) | save ($fake.root | path join settles-at)
  let t0 = date now
  terminal font install Hack --yes --archive
  assert (((date now) - $t0) >= 600ms) "reported before the face was found"
  assert equal (terminal font list | where font == Hack | get 0.installed) true
}

def "test install --archive fails cleanly when the archive has no faces" [] {
  let fake = fake-ghostty
  $env.NERD_FONTS_RELEASE = release-with-hack --without-faces
  let before = temp-dirs
  let err = try { terminal font install Hack --yes --archive; null } catch {|e| $e.msg }
  assert ($err | str contains "holds no HackNerdFont-*.ttf") $err
  assert equal (temp-dirs) $before "the temporary directory is removed on failure too"
  assert not (terminal font dir | path join HackNerdFontMono-Regular.ttf | path exists)
}

def "test install says so when the font is already there" [] {
  let fake = fake-ghostty
  faces $fake "Hack Nerd Font"
  $env.NERD_FONTS_RELEASE = "/nowhere"
  terminal font install Hack --yes --archive
  # Ghostty was asked what is installed and what is current, nothing else.
  assert equal (ghostty-calls $fake | each {|c| $c.0 } | uniq | sort) ["+show-config" "+show-face"]
}

def "test use writes the family Ghostty reports and reloads" [] {
  let fake = fake-ghostty
  faces $fake "Hack Nerd Font"
  "font-family = Their Font\n" | save ($fake.config | path join config.ghostty)
  terminal font use Hack
  assert equal (ghostty settings | get font-family) "Hack Nerd Font"
  assert equal (ghostty live font-family) "Hack Nerd Font" "ours wins over theirs through the reset line"
  assert equal (terminal font list | where current | get font) [Hack]
}

def "test use --size writes the size next to the family, and terminal font size alone changes it" [] {
  let fake = fake-ghostty
  faces $fake "Hack Nerd Font"
  terminal font use Hack --size 15
  # Settings read back as the text in the file.
  assert equal (ghostty settings | select font-family font-size) { font-family: "Hack Nerd Font", font-size: "15" }
  terminal font size 14.5
  assert equal (ghostty settings | get font-size) "14.5"
  assert equal (ghostty settings | get font-family) "Hack Nerd Font" "the family is untouched"
  terminal font size --reset
  assert equal (ghostty settings | get -o font-size) null
  let err = try { terminal font size 100; null } catch {|e| $e.msg }
  assert ($err | str contains "outside 4..72") $err
}

def "test use of a font that is not installed asks first, and cannot here" [] {
  let fake = fake-ghostty
  # `terminal font use` installs after asking; headless there is no one to ask.
  let err = try { terminal font use Hack; null } catch {|e| $e.msg }
  assert ($err | str contains "no terminal to ask on") $err
  assert equal (ghostty settings) {}
}

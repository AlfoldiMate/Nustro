# completion — Tab, as a person asks about it
#
#   nustro completion explain "<line>"   which rule answered a line, what it offered, what it cost
#   nustro completion status             what is cached, and where
#   nustro completion clear              forget the session's memoised answers
#   nustro completion fetch <tool>       vendor a completion module from nu_scripts into YOUR completions/
#   nustro completion generate <tool>    generate one from what this machine knows about the tool, same place
#
# The engine is modules/nu-complete, and its `nu-complete …` commands are what
# a spec in completions/ calls; these are the five a person types.

use nu-complete *

const NU_SCRIPTS = "https://raw.githubusercontent.com/nushell/nu_scripts/main"
# The shipped specs, to say so when a tool has one.
const COMPLETIONS = path self ../../completions

# Which rule answered a line, what it offered and what each stage cost — the
# same code path as Tab, for a slot that offers the wrong thing or is slow.
export def "completion explain" [
  line: string   # the line up to the cursor, as typed
]: nothing -> record {
  nu-complete explain $line
}

# What the engine has cached, and where.
export def "completion status" []: nothing -> table<what: string, where: string, size: string, age: string> {
  nu-complete status
}

# Forget the session's memoised answers: the next Tab asks the tool again.
export def "completion clear" []: nothing -> nothing {
  nu-complete cache clear
}

# Vendor a completion module from nu_scripts into YOUR completions/. Anything
# fetched belongs to you, not to the distro, so it lands in your directory —
# which is also first on NU_LIB_DIRS, so it shadows a shipped file of the
# same name.
#   nustro completion fetch docker
export def "completion fetch" [tool: string]: nothing -> nothing {
  let url = $"($NU_SCRIPTS)/custom-completions/($tool)/($tool)-completions.nu"
  let body = (try { http get $url } catch { error make { msg: $"nothing at ($url)", help: $"`nustro completion generate ($tool)` builds one from the tool itself" } })
  keep $tool $body
}

# Generate a completion module from what this machine knows about a tool —
# its carapace spec, its fish or zsh completions, its man page, its `--help`,
# in that order — into YOUR completions/, like `fetch`. The generator is
# Nushell's own `generate completions` (0.117); what this adds is where the
# file goes and the line that loads it.
#
# What you get is `extern`s: the subcommands and flags are Nushell's from
# then on, so Tab offers them without starting a process, the status line
# under the prompt shows the signature, and it works on a machine with no
# carapace. Whatever a source computes at Tab time stays live where it
# translates (branches, a cobra tool's own `__complete`), and every other
# argument goes to the external completer. It is not a spec: nothing is read
# from the tool's data, described or ranked — for that, `agent completion
# <tool>`.
#   nustro completion generate rg
#   nustro completion generate jq --source help
export def "completion generate" [
  tool: string            # the command, as you type it
  --source (-s): string   # carapace, fish, zsh, man, help, or all of them merged; default: the first that knows any flag
]: nothing -> nothing {
  # A shipped spec knows the tool's data; a generated extern of the same name
  # would only compete with it for the command.
  let shipped = ($COMPLETIONS | path join $"($tool).nu")
  if ($shipped | path exists) {
    error make { msg: $"($tool) has a spec already: ($shipped)", help: "to change it, copy it into your completions/ and edit the copy (docs/cookbook/override-completion.md)" }
  }
  let body = (if $source == null { generate completions $tool } else { generate completions $tool --source $source })
  keep $tool $body
}

# Save a module in the user's completions/ and say how to load it. The name
# carries `-completions` because `use` names a module after its file, and a
# module cannot export an extern with its own name.
def keep [tool: string, body: string]: nothing -> nothing {
  let dir = ($nu.config-path | path dirname | path expand | path join completions)
  mkdir $dir
  let dest = ($dir | path join $"($tool)-completions.nu")
  $body | save -f $dest
  print $"saved ($dest)"
  print $"add to your settings.nu:   use ($tool)-completions.nu *"
}

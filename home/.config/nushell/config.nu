$env.config.show_banner = false
$env.config.keybindings = (($env.config.keybindings? | default []) ++ [
	{
		name: accept_completion
		modifier: none
		keycode: tab
		mode: [emacs vi_normal vi_insert]
		event: { send: historyhintcomplete }
	}
])

alias z = zellij
alias oc = opencode
alias c = clear
alias q = exit

def --env --wrapped e [...args] {
  let elio = ($env.HOME | path join ".cargo" "bin" "elio")
  let has_chooser_file = ($args | any {|arg|
    let value = ($arg | into string)
    ($value == '--chooser-file') or ($value | str starts-with '--chooser-file=')
  })

  if $has_chooser_file {
    let status_code = (
      try {
        run-external $elio ...$args
        $env.LAST_EXIT_CODE
      } catch {|e| ($e.exit_code? | default 127) }
    )

    $env.LAST_EXIT_CODE = $status_code
    return
  }

  if (($args | length) > 0) and (
    (($args.0 | into string) == 'shell') or
    (($args.0 | into string) | str starts-with '-')
  ) {
    let result = (
      try {
        run-external $elio ...$args | complete
      } catch {|e| { stdout: "", stderr: ($e.msg? | default ""), exit_code: ($e.exit_code? | default 127) } }
    )

    if ($result.stderr | is-not-empty) {
      print -e --no-newline $result.stderr
    }

    $env.LAST_EXIT_CODE = $result.exit_code

    if (is-terminal --stdout) {
      if ($result.stdout | is-not-empty) {
        print --no-newline $result.stdout
      }
      return
    }

    return $result.stdout
  }

  let tmp = (mktemp -t "elio-cwd.XXXXXX")
  let command_args = (["--cwd-file", $tmp] ++ $args)

  let status_code = (
    try {
      run-external $elio ...$command_args
      $env.LAST_EXIT_CODE
    } catch {|e| ($e.exit_code? | default 127) }
  )

  let cwd = if ($tmp | path exists) { open --raw $tmp } else { "" }
  rm -f $tmp

  if ($cwd | is-not-empty) and ($cwd != $env.PWD) and (($cwd | path type) == 'dir') {
    cd $cwd
  }

  $env.LAST_EXIT_CODE = $status_code
}

# mise's generated hook script does `upsert hooks.env_change.PWD`, but Nushell
# initializes `hooks.env_change` to null and `upsert` cannot create a key under
# a null value (error: "Cannot find column 'PWD'"). Normalize the intermediate
# records before loading the generated mise module.
$env.config.hooks = ($env.config.hooks? | default {})
$env.config.hooks.env_change = ($env.config.hooks.env_change? | default {})

if (which starship | is-not-empty) {
  mkdir ($nu.data-dir | path join "vendor/autoload")
  starship init nu | save -f ($nu.data-dir | path join "vendor/autoload/starship.nu")
}

use ($nu.default-config-dir | path join mise.nu)
source "~/.cargo/env.nu"
# Must be sourced at top level: aliases defined inside an `if` block are
# scoped to that block and disappear (env.nu regenerates this file).
source ~/.zoxide.nu

# Matugen-generated colors
source ~/.config/nushell/theme.nu

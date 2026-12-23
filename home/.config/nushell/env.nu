$env.EDITOR = "hx"
# Flutter web tooling: use Helium (Chromium-based) instead of Chrome
$env.CHROME_EXECUTABLE = "/usr/bin/helium-browser-bin"
$env.ANDROID_HOME = ($env.HOME | path join "Android" "Sdk")

# pnpm
$env.PNPM_HOME = ($env.HOME | path join ".local" "share" "pnpm")

# All PATH additions in one place, deduplicated so nested shells don't grow PATH.
# Keep this before `mise activate` below: mise bakes the current PATH into the
# module it generates.
$env.PATH = ($env.PATH | split row (char esep) | prepend [
  ($env.ANDROID_HOME | path join "emulator")
  ($env.ANDROID_HOME | path join "platform-tools")
  ($env.ANDROID_HOME | path join "cmdline-tools" "latest" "bin")
  ($env.PNPM_HOME | path join "bin")
  ($env.HOME | path join ".local" "bin")
] | uniq)

if (which zoxide | is-not-empty) {
  zoxide init --cmd cd nushell | save -f ~/.zoxide.nu
} else if not ("~/.zoxide.nu" | path exists) {
  # config.nu sources this file unconditionally; keep it valid without zoxide.
  "" | save -f ~/.zoxide.nu
}

# Nushell 0.118 deprecated `from csv/tsv --no-infer`; mise and vite-plus still
# emit it in their generated Nushell files, which causes a startup warning.
# Strip it after generation - remove this once both tools stop emitting it.
let no_infer = '--no-infer'

# Regenerate mise's Nushell integration. mise.nu is entirely generated - don't
# hand-edit it, this overwrites it on every shell start.
if (which mise | is-not-empty) {
  ^mise activate nu
    | str replace --all $no_infer ''
    | save ($nu.default-config-dir | path join mise.nu) --force
}

# vite-plus's generated env file is sourced from Nushell's vendor autoload
# (~/.local/share/nushell/vendor/autoload/vite-plus.nu). Patch it in place only
# when needed, i.e. once after each vp upgrade.
let vp_env = ($env.HOME | path join ".config" "vite-plus" "env.nu")
if ($vp_env | path exists) {
  let vp_text = (open --raw $vp_env)
  if ($vp_text | str contains $no_infer) {
    $vp_text | str replace --all $no_infer '' | save -f $vp_env
  }
}

# OpenCode Go credentials for fx (custom connection in ~/.fx/settings.json).
# The key lives outside the tracked dotfiles; mise doesn't commit ~/.secrets.
let oc_secrets = ($env.HOME | path join ".secrets" "opencode.nuon")
if ($oc_secrets | path exists) { load-env (open $oc_secrets) }
if "FX_OPENCODE_KEY" in $env {
  $env.OPENCODE_API_KEY = $env.FX_OPENCODE_KEY
}
# OpenCode Go requires an x-opencode-session header; one stable id per shell.
if "OPENCODE_GO_SESSION" not-in $env { $env.OPENCODE_GO_SESSION = "ses_" + (random chars --length 24) }

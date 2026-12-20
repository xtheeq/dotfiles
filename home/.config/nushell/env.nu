$env.EDITOR = "hx"
# Flutter web tooling: use Helium (Chromium-based) instead of Chrome
$env.CHROME_EXECUTABLE = "/usr/bin/helium-browser-bin"
$env.ANDROID_HOME = ($env.HOME | path join "Android" "Sdk")
$env.PATH = ($env.PATH | split row (char esep) | prepend [
  ($env.ANDROID_HOME | path join "emulator")
  ($env.ANDROID_HOME | path join "platform-tools")
  ($env.ANDROID_HOME | path join "cmdline-tools" "latest" "bin")
])

zoxide init --cmd cd nushell | save -f ~/.zoxide.nu

# pnpm
$env.PNPM_HOME = "/home/atheeq/.local/share/pnpm"

$env.PATH = ($env.PATH | split row (char esep) | prepend ($env.PNPM_HOME | path join "bin") )
# pnpm end

$env.PATH = ($env.PATH | split row (char esep) | prepend ($env.HOME | path join ".local" "bin"))

let mise_path = $nu.default-config-dir | path join mise.nu
^mise activate nu | save $mise_path --force

# OpenCode Go credentials for fx (custom connection in ~/.fx/settings.json).
# The key lives outside the tracked dotfiles; mise doesn't commit ~/.secrets.
let oc_secrets = ($env.HOME | path join ".secrets" "opencode.nuon")
if ($oc_secrets | path exists) { load-env (open $oc_secrets) }
if "FX_OPENCODE_KEY" in $env {
  $env.OPENCODE_API_KEY = $env.FX_OPENCODE_KEY
}
# OpenCode Go requires an x-opencode-session header; one stable id per shell.
if "OPENCODE_GO_SESSION" not-in $env { $env.OPENCODE_GO_SESSION = "ses_" + (random chars --length 24) }

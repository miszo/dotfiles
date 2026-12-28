# List available commands
default:
    @just --list

kanata-install:
    scripts/kanata.sh install

kanata-status:
    scripts/kanata.sh status

kanata-restart:
    scripts/kanata.sh restart

kanata-uninstall:
    scripts/kanata.sh uninstall

hammerspoon-check: scripts-check
    ./node_modules/.bin/tsc --noEmit --project home/dot_config/hammerspoon
    node --test '__tests__/hammerspoon/*.test.ts'
    chezmoi cat ~/.config/hammerspoon/init.js | node --check

scripts_glob := "**/*.{js,ts,mjs,cjs,mts,cts,jsx,tsx}"

scripts-check:
    ./node_modules/.bin/oxlint --deny-warnings .
    ./node_modules/.bin/oxfmt --check '{{scripts_glob}}'

stablebar-check: scripts-check
    ./node_modules/.bin/tsc --noEmit
    node --test '__tests__/stablebar/*.test.ts'

[positional-arguments]
scripts-fix *files:
    ./node_modules/.bin/oxlint --fix --deny-warnings "${@:-.}"
    glob='{{scripts_glob}}'; ./node_modules/.bin/oxfmt --write "${@:-$glob}"

# Bootstrap dependencies
bootstrap:
    @printf "Bootstrapping dependencies...\n"
    @scripts/bootstrap.sh
    @just gitleaks
    @just op
    @just chezmoi_init

# Signin to 1Password CLI
op:
    @printf "Bootstrapping dependencies...\n"
    @scripts/op.sh signin

# Detect GitLeaks
gitleaks:
    @printf "Detecting GitLeaks...\n"
    @gitleaks detect --source . -v

# Initialize (or update) chezmoi config file on your machine
chezmoi_init:
    @printf "Running `chezmoi init`...\n"
    @chezmoi init

# Apply current chezmoi state to your machine
chezmoi_apply:
    @printf "Applying current chezmoi state to your machine...\n"
    @chezmoi apply

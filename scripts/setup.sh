#!/usr/bin/env zsh
set -e
set -o pipefail

if ! command -v brew >/dev/null 2>&1; then
  echo "Install Homebrew (https://brew.sh/) before running setup." >&2
  exit 1
fi

if ! docker compose version >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  echo "Install Docker with Compose and start Docker before running setup." >&2
  exit 1
fi

# Install Bun for JavaScript package management:
# https://bun.com/get
if ! command -v bun >/dev/null 2>&1; then
  curl -fsSL https://bun.sh/install | bash
fi

# Add Bun to PATH
export PATH="$HOME/.bun/bin:$PATH"
if ! grep -Fxq 'export PATH="$HOME/.bun/bin:$PATH"' ~/.zshrc 2>/dev/null; then
  echo 'export PATH="$HOME/.bun/bin:$PATH"' >>~/.zshrc
fi

# Activate Bun completions in zsh on startup
if ! grep -q 'source <(SHELL=zsh bun completions)' ~/.zshrc; then
  echo 'source <(SHELL=zsh bun completions)' >>~/.zshrc
fi

# Install Node.js (e.g. Vitest need a Node runtime).
# https://nodejs.org/
brew install node

# Install shfmt for shell script formatting
# https://formulae.brew.sh/formula/shfmt
brew install shfmt

# Install editorconfig-checker for linting with EditorConfig
# https://github.com/editorconfig-checker/editorconfig-checker?tab=readme-ov-file#6-using-homebrew
brew install editorconfig-checker

# Install OpenBao for secret management.
# Removes the `brew info openbao` command due to errors.
# https://openbao.org/docs/install/
brew install openbao

# Install Secretspec for secret management.
# https://secretspec.dev/docs/installation/
brew install secretspec

# Install Bun dependencies
bun install

# Install Playwright Chromium and OS libraries for end-to-end tests.
# https://playwright.dev/docs/browsers
bunx playwright install chromium --with-deps

# Login to OpenBao to have access to secrets.
bun run secrets

# Build API
bun run build:api

# Run DB migrations
docker compose -f packages/db/docker/compose.dev.yml up --wait
(cd packages/db && bun run db:migrate)

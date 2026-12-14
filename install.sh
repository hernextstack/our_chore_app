#!/usr/bin/env bash
#
# Our Chore App installer: sets up everything you need, on your own computer.
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/hernextstack/our_chore_app/main/install.sh)"
#
# Works on macOS and on Linux (Ubuntu/Debian). On Windows, install WSL
# (Windows' built-in Linux) first, then run the line above in its Ubuntu window.
#
# What it does (each step is skipped if it's already done):
#   1. Installs the developer tools: Git and the things Ruby needs to build
#      (on a Mac: Apple's Command Line Tools and Homebrew)
#   2. Installs rbenv, which installs and switches Ruby versions
#   3. Installs Ruby (the version in .ruby-version)
#   4. Downloads the app into ~/our_chore_app
#   5. Installs the app's gems (Rails and friends) and creates the database
#
# Settings (optional):
#   OUR_CHORE_APP_DIR=~/somewhere    where to put the app (default ~/our_chore_app)
#   OUR_CHORE_APP_REPO=<git url>     your own copy (fork) instead of the original
#
set -euo pipefail

REPO="${OUR_CHORE_APP_REPO:-https://github.com/hernextstack/our_chore_app.git}"
APP_DIR="${OUR_CHORE_APP_DIR:-$HOME/our_chore_app}"
DEFAULT_RUBY="3.2.4"

bold=$'\e[1m'; pink=$'\e[38;5;205m'; dim=$'\e[2m'; reset=$'\e[0m'
step() { printf '\n%s♡ %s%s\n' "$pink$bold" "$1" "$reset"; }
say()  { printf '  %s\n' "$1"; }
done_() { printf '  %s✓ %s%s\n' "$dim" "$1" "$reset"; }
die()  { printf '\n  %sStopped:%s %s\n\n' "$bold" "$reset" "$1" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

printf '\n%sOur Chore App installer%s\n' "$pink$bold" "$reset"
say "You bring the curiosity. We'll bring the setup."
say "This can take 10–20 minutes the first time (Ruby is built from scratch)."
say "If your computer asks for your password, it's your normal login password."
say "Nothing shows while you type it; that's normal."

# ---- Which computer is this? ------------------------------------------------
case "$(uname -s)" in
  Darwin) OS=mac ;;
  Linux)
    if have apt-get; then OS=debian
    else die "This installer knows Ubuntu/Debian Linux. On other Linux, install rbenv and Ruby $DEFAULT_RUBY yourself, then run bin/setup in the app."
    fi ;;
  MINGW*|MSYS*|CYGWIN*)
    die "On Windows, install WSL first (open PowerShell as administrator and run: wsl --install), restart, then run this installer in the Ubuntu window." ;;
  *) die "Sorry, this installer doesn't know $(uname -s) yet." ;;
esac

# Which file the terminal reads when it starts (to remember rbenv).
case "$(basename "${SHELL:-bash}")" in
  zsh) PROFILE="$HOME/.zshrc";   SHELL_NAME=zsh ;;
  *)   PROFILE="$HOME/.bashrc";  SHELL_NAME=bash
       [ "$OS" = mac ] && PROFILE="$HOME/.bash_profile" ;;
esac
remember() { # add a line to the shell profile once
  touch "$PROFILE"
  grep -qsF "$1" "$PROFILE" || printf '\n# Added by the Our Chore App installer\n%s\n' "$1" >> "$PROFILE"
}

# ---- 1. Developer tools -----------------------------------------------------
step "1/5  Developer tools"
if [ "$OS" = mac ]; then
  if xcode-select -p >/dev/null 2>&1; then
    done_ "Apple's Command Line Tools"
  else
    say "Installing Apple's Command Line Tools. A window will pop up: click Install."
    xcode-select --install >/dev/null 2>&1 || true
    until xcode-select -p >/dev/null 2>&1; do sleep 10; done
    done_ "Apple's Command Line Tools"
  fi

  if ! have brew; then
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && break; done
  fi
  if have brew; then
    done_ "Homebrew"
  else
    say "Installing Homebrew (the Mac's app store for developer tools)…"
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && break; done
    have brew || die "Homebrew didn't install. Try again, or see https://brew.sh"
    remember "eval \"\$($(command -v brew) shellenv)\""
    done_ "Homebrew"
  fi
  say "Installing Git and the libraries Ruby needs…"
  brew install --quiet git openssl@3 libyaml gmp rbenv ruby-build >/dev/null
  done_ "git, openssl, libyaml, rbenv"
else
  say "Installing Git and the libraries Ruby needs (asks for your password)…"
  sudo apt-get update -qq
  sudo apt-get install -y -qq git curl build-essential autoconf libssl-dev libyaml-dev \
    zlib1g-dev libffi-dev libgmp-dev libreadline-dev libsqlite3-dev sqlite3 >/dev/null
  done_ "git, compilers and libraries"
fi

# ---- 2. rbenv -----------------------------------------------------------------
step "2/5  rbenv (installs Ruby versions)"
if [ "$OS" = debian ] && [ ! -d "$HOME/.rbenv" ] && ! have rbenv; then
  git clone -q https://github.com/rbenv/rbenv.git "$HOME/.rbenv"
  git clone -q https://github.com/rbenv/ruby-build.git "$HOME/.rbenv/plugins/ruby-build"
fi
[ -d "$HOME/.rbenv/bin" ] && export PATH="$HOME/.rbenv/bin:$PATH"
have rbenv || die "rbenv didn't install."
eval "$(rbenv init - "$SHELL_NAME")"
if ! grep -qs "rbenv init" "$PROFILE"; then
  [ "$OS" = debian ] && remember 'export PATH="$HOME/.rbenv/bin:$PATH"'
  remember "eval \"\$(rbenv init - $SHELL_NAME)\""
fi
# Keep ruby-build's list of Ruby versions up to date
if [ -d "$HOME/.rbenv/plugins/ruby-build/.git" ]; then git -C "$HOME/.rbenv/plugins/ruby-build" pull -q || true; fi
done_ "rbenv $(rbenv --version | awk '{print $2}')"

# ---- 3. Download the app (to learn which Ruby it wants) ------------------------
step "3/5  Downloading the app"
if [ -d "$APP_DIR/.git" ]; then
  done_ "Already downloaded: $APP_DIR (left as it is)"
elif [ -e "$APP_DIR" ]; then
  die "$APP_DIR already exists but isn't the app. Move it, or choose another place: OUR_CHORE_APP_DIR=~/elsewhere"
else
  git clone -q "$REPO" "$APP_DIR"
  done_ "Downloaded to $APP_DIR"
fi
cd "$APP_DIR"
RUBY_VERSION="$(cat .ruby-version 2>/dev/null || echo "$DEFAULT_RUBY")"

# ---- 4. Ruby ------------------------------------------------------------------
step "4/5  Ruby $RUBY_VERSION"
if rbenv versions --bare | grep -qx "$RUBY_VERSION"; then
  done_ "Ruby $RUBY_VERSION is already installed"
else
  say "Building Ruby $RUBY_VERSION. This is the slow part; grab a cup of tea ☕"
  if [ "$OS" = mac ]; then
    RUBY_CONFIGURE_OPTS="--with-openssl-dir=$(brew --prefix openssl@3) --with-libyaml-dir=$(brew --prefix libyaml)" \
      rbenv install "$RUBY_VERSION"
  else
    rbenv install "$RUBY_VERSION"
  fi
  done_ "Ruby $RUBY_VERSION"
fi
rbenv shell "$RUBY_VERSION" 2>/dev/null || export RBENV_VERSION="$RUBY_VERSION"

# ---- 5. Gems and database -----------------------------------------------------
step "5/5  Rails, gems and the database"
gem install bundler --conservative --no-document >/dev/null
bundle install --quiet
bin/rails db:prepare >/dev/null
done_ "Everything is installed"

# ---- Done ---------------------------------------------------------------------
printf '\n%s♡ All set! ♡%s\n\n' "$pink$bold" "$reset"
say "To start your chore app, open a new Terminal window and type:"
say ""
say "    ${bold}cd $APP_DIR && bin/start${reset}"
say ""
say "Then open ${bold}http://localhost:3000${reset}. The welcome screen will guide you."
say "Other devices at home (like a tablet on the fridge) can use it too:"
say "bin/start shows the address to type on them."
say "To put it on the internet instead, run: ${bold}bin/fly-setup${reset}"
printf '\n'

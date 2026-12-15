#!/usr/bin/env bash
# Gir pnpm tilgang til @navikt-pakker på GitHub Packages (npm.pkg.github.com).
#
#   ./scripts/setup-npm-auth.sh          sett opp tilgangen (kjøres utenfor cplt-sandboxen)
#   ./scripts/setup-npm-auth.sh --check  sjekk tilgangen uten å endre noe (exit 1 hvis den mangler)
#
# Tokenet lagres ikke i klartekst. ~/.npmrc peker på ${NODE_AUTH_TOKEN}, og
# ~/.zshrc setter variabelen fra `gh auth token`. Tokenet til gh må ha scopet
# read:packages.
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

ok()   { echo -e "  ${GREEN}✓${NC}  $1"; }
skip() { echo -e "  ${YELLOW}⟳${NC}  $1"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; }
fail() { echo -e "  ${RED}✗${NC}  $1" >&2; exit 1; }
info() { echo -e "  ${BOLD}ℹ${NC}  $1"; }

NPMRC="$HOME/.npmrc"
ZSHRC="$HOME/.zshrc"
REGISTRY_HOST="//npm.pkg.github.com/"
NPMRC_LINE="${REGISTRY_HOST}:_authToken=\${NODE_AUTH_TOKEN}"
ZSHRC_LINE='export NODE_AUTH_TOKEN="$(gh auth token 2>/dev/null)"'
TEST_URL="https://npm.pkg.github.com/@navikt%2ffnr-guard"

MODE=setup
case "${1:-}" in
    "") ;;
    --check) MODE=check ;;
    *) fail "Ukjent argument: $1. Bruk --check eller ingen argumenter." ;;
esac

has_access() {
    local token="${NODE_AUTH_TOKEN:-}"
    [[ -n "$token" ]] || token="$(gh auth token 2>/dev/null || true)"
    [[ -n "$token" ]] || return 1
    curl -sf -o /dev/null -H "Authorization: Bearer $token" "$TEST_URL"
}

if [[ "$MODE" == check ]]; then
    if has_access; then
        ok "Tilgang til GitHub Packages"
        exit 0
    fi
    if [[ -n "${__CPLT_WRAPPED:-}" ]]; then
        warn "Fikk ikke sjekket GitHub Packages fra sandboxen. Kjør ./scripts/setup-npm-auth.sh i en vanlig terminal hvis pnpm install feiler med 401"
        exit 0
    fi
    echo -e "  ${RED}✗${NC}  Mangler tilgang til GitHub Packages. Kjør: ./scripts/setup-npm-auth.sh" >&2
    exit 1
fi

[[ -z "${__CPLT_WRAPPED:-}" ]] || fail "Kjør setup-npm-auth.sh i en vanlig terminal, ikke inne i cplt-sandboxen."
command -v gh &>/dev/null || fail "gh mangler. Kjør ./scripts/bootstrap.sh først."
gh auth status --active --hostname github.com &>/dev/null || fail "gh er ikke innlogget. Kjør: gh auth login"

echo ""
echo -e "${BOLD}GitHub Packages (npm):${NC}"

if gh auth status --active --hostname github.com 2>&1 | grep -q "read:packages"; then
    skip "gh-tokenet har read:packages"
else
    info "gh-tokenet mangler read:packages. Godkjenn i nettleseren som åpnes."
    gh auth refresh --hostname github.com --scopes read:packages
    ok "La til read:packages på gh-tokenet"
fi

touch "$NPMRC"
chmod 600 "$NPMRC"
if grep -Fqx "$NPMRC_LINE" "$NPMRC"; then
    skip "~/.npmrc bruker allerede \${NODE_AUTH_TOKEN}"
elif grep -Fq "${REGISTRY_HOST}:_authToken=" "$NPMRC"; then
    backup="$NPMRC.bak.$(date +%Y%m%d-%H%M%S)"
    cp -p "$NPMRC" "$backup"
    grep -Fv "${REGISTRY_HOST}:_authToken=" "$backup" > "$NPMRC" || true
    printf '%s\n' "$NPMRC_LINE" >> "$NPMRC"
    ok "Byttet ut token i ~/.npmrc med \${NODE_AUTH_TOKEN} (backup: $backup)"
    warn "Backupen inneholder det gamle tokenet. Slett den og trekk tilbake tokenet på github.com/settings/tokens hvis du ikke trenger det lenger"
else
    printf '%s\n' "$NPMRC_LINE" >> "$NPMRC"
    ok "La til GitHub Packages i ~/.npmrc"
fi

touch "$ZSHRC"
if grep -Fqx "$ZSHRC_LINE" "$ZSHRC"; then
    skip "~/.zshrc setter allerede NODE_AUTH_TOKEN"
else
    printf '\n%s\n' "$ZSHRC_LINE" >> "$ZSHRC"
    ok "~/.zshrc setter NODE_AUTH_TOKEN fra gh"
fi

NODE_AUTH_TOKEN="$(gh auth token)"
export NODE_AUTH_TOKEN
if has_access; then
    ok "Tilgang til GitHub Packages er bekreftet"
else
    fail "Får fortsatt ikke tilgang til GitHub Packages. Sjekk at du er medlem av navikt-organisasjonen."
fi

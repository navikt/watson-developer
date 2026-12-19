#!/usr/bin/env bash
# Gir agenter i cplt-sandboxen tilgang til Confluence (confluence.adeo.no).
#
#   ./scripts/setup-confluence.sh               sett opp tilgangen (kjøres utenfor cplt-sandboxen)
#   ./scripts/setup-confluence.sh --nytt-token  bytt tokenet, for eksempel når det har gått ut
#   ./scripts/setup-confluence.sh --check       sjekk tilgangen uten å endre noe (exit 1 hvis den mangler)
#
# Tokenet er et personlig Confluence-token og lagres i Nøkkelring, ikke i klartekst.
# ~/.zshrc henter det inn som CONFLUENCE_TOKEN, og cplt sender variabelen inn i sandboxen.
# Agenten får de samme rettighetene i Confluence som du har. Gi tokenet kort levetid.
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

CONFLUENCE_HOST="confluence.adeo.no"
KEYCHAIN_SERVICE="confluence-adeo-pat"
TOKEN_VAR="CONFLUENCE_TOKEN"
ZSHRC="$HOME/.zshrc"
# Linja skal stå ordrett i ~/.zshrc, så tokenet hentes fra Nøkkelring hver gang skallet starter.
# shellcheck disable=SC2016
ZSHRC_LINE='export CONFLUENCE_TOKEN="$(security find-generic-password -a "$USER" -s confluence-adeo-pat -w 2>/dev/null)"'
TOKEN_URL="https://$CONFLUENCE_HOST/plugins/personalaccesstokens/usertokens.action"
TEST_URL="https://$CONFLUENCE_HOST/rest/api/user/current"
SKILL_ROTER=("$HOME/.pi" "$HOME/.agents" "$HOME/.claude" "$HOME/.copilot")

MODE=setup
case "${1:-}" in
    "") ;;
    --nytt-token) MODE=nytt-token ;;
    --check) MODE=check ;;
    *) fail "Ukjent argument: $1. Bruk --nytt-token, --check eller ingen argumenter." ;;
esac

har_token() { security find-generic-password -a "$USER" -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1; }
hent_token() { security find-generic-password -a "$USER" -s "$KEYCHAIN_SERVICE" -w 2>/dev/null; }

# Skriver HTTP-status, CONNECT-status fra en eventuell proxy og content-type.
# Tokenet sendes til curl på stdin, så det ikke havner i prosesslista.
kall_confluence() {
    printf 'Authorization: Bearer %s\n' "$1" \
        | curl -s -o /dev/null --max-time 15 -H @- \
            -w '%{http_code} %{http_connect} %{content_type}' "$TEST_URL" || true
}

vurder_svar() {
    local kode connect type
    read -r kode connect type <<< "$1"
    case "$kode" in
        200)
            [[ "$type" == *json* ]] || fail "Confluence svarte med en nettside i stedet for JSON, sannsynligvis innloggingen foran adeo-hostene. Da holder ikke tokenet alene. Spør Nav IT om API-tilgang."
            ok "Tokenet virker mot $CONFLUENCE_HOST"
            ;;
        401|403) fail "Confluence avviste tokenet (HTTP $kode). Det kan ha gått ut. Bytt det med: ./scripts/setup-confluence.sh --nytt-token" ;;
        3??) fail "Confluence sendte kallet videre til en innloggingsside (HTTP $kode). Enten er tokenet ugyldig, eller så stopper innloggingen foran adeo-hostene API-kall. Prøv --nytt-token. Feiler det fortsatt, spør Nav IT om API-tilgang." ;;
        000)
            [[ "$connect" != 403 ]] || fail "cplt-proxyen stoppet kallet. Kjør ./scripts/setup-confluence.sh i en vanlig terminal og start agenten på nytt."
            fail "Fikk ikke kontakt med $CONFLUENCE_HOST. Sjekk at naisdevice er tilkoblet."
            ;;
        *) fail "Uventet svar fra $CONFLUENCE_HOST: HTTP ${kode:-ingen}" ;;
    esac
}

if [[ "$MODE" == check ]]; then
    token="${CONFLUENCE_TOKEN:-}"
    # Inne i sandboxen er Nøkkelring sperret. Der gjelder bare variabelen cplt sendte inn.
    if [[ -z "$token" && -z "${__CPLT_WRAPPED:-}" ]]; then
        token="$(hent_token || true)"
    fi
    [[ -n "$token" ]] || fail "$TOKEN_VAR mangler. Kjør ./scripts/setup-confluence.sh i en vanlig terminal og start agenten på nytt fra en ny terminal."
    vurder_svar "$(kall_confluence "$token")"
    exit 0
fi

[[ -z "${__CPLT_WRAPPED:-}" ]] || fail "Kjør setup-confluence.sh i en vanlig terminal, ikke inne i cplt-sandboxen."
[[ "$(uname -s)" == Darwin ]] || fail "Skriptet bruker Nøkkelring og virker bare på macOS."
for kommando in security curl cplt; do
    command -v "$kommando" &>/dev/null || fail "$kommando mangler."
done

echo ""
echo -e "${BOLD}Confluence-token i Nøkkelring:${NC}"
if [[ "$MODE" == setup ]] && har_token; then
    skip "Nøkkelring har allerede $KEYCHAIN_SERVICE. Bytt det med --nytt-token"
else
    info "Lag et personlig token i Confluence: $TOKEN_URL"
    info "Velg kort utløpsdato, for eksempel 30 dager."
    info "Lim inn tokenet to ganger når du blir spurt. Det vises ikke mens du skriver."
    # -w sist og uten verdi: security spør etter tokenet, så det ikke havner i skallhistorikken eller prosesslista.
    security add-generic-password -U -a "$USER" -s "$KEYCHAIN_SERVICE" \
        -l "Confluence-token for agenter i cplt" -w \
        || fail "Klarte ikke å lagre tokenet i Nøkkelring. Tastet du det likt begge gangene?"
    har_token || fail "Fant ikke tokenet i Nøkkelring etter lagringen."
    ok "Lagret tokenet i Nøkkelring som $KEYCHAIN_SERVICE"
fi

echo ""
echo -e "${BOLD}~/.zshrc:${NC}"
touch "$ZSHRC"
if grep -Fqx "$ZSHRC_LINE" "$ZSHRC"; then
    skip "~/.zshrc henter allerede $TOKEN_VAR fra Nøkkelring"
elif linjer="$(grep -En "^[[:space:]]*(export[[:space:]]+)?$TOKEN_VAR=" "$ZSHRC" | cut -d: -f1 | paste -sd, -)" && [[ -n "$linjer" ]]; then
    # Skriver bare linjenummeret. Linja kan inneholde et token i klartekst.
    fail "Linje $linjer i ~/.zshrc setter $TOKEN_VAR på en annen måte. Fjern den, trekk tilbake tokenet hvis det står i klartekst, og kjør skriptet på nytt."
else
    printf '\n# Confluence-token for agenter i cplt, se watson-developer/scripts/setup-confluence.sh\n%s\n' "$ZSHRC_LINE" >> "$ZSHRC"
    ok "~/.zshrc henter $TOKEN_VAR fra Nøkkelring"
fi

echo ""
echo -e "${BOLD}cplt:${NC}"
sett_cplt() {
    local nokkel="$1" verdi="$2" beskrivelse="$3"
    if cplt config get "$nokkel" 2>/dev/null | grep -Fqw -- "$verdi"; then
        skip "$beskrivelse (allerede satt)"
    else
        cplt config set "$nokkel" "$verdi" >/dev/null 2>&1 || fail "Klarte ikke å sette $nokkel i cplt."
        ok "$beskrivelse"
    fi
}
sett_cplt proxy.allow_private_domains "$CONFLUENCE_HOST" "Proxyen slipper gjennom $CONFLUENCE_HOST"
sett_cplt sandbox.pass_env "$TOKEN_VAR" "Sandboxen får $TOKEN_VAR"

skill_mapper=()
while IFS= read -r fil; do
    skill_mapper+=("$(dirname "$fil")")
done < <(find "${SKILL_ROTER[@]}" -maxdepth 6 -ipath '*confluence*' -name SKILL.md 2>/dev/null)
case "${#skill_mapper[@]}" in
    0) info "Fant ingen Confluence-skill under ~/.pi, ~/.agents, ~/.claude eller ~/.copilot. Gi lesetilgang selv med: cplt config set allow.read /sti/til/skill-mappa" ;;
    1) sett_cplt allow.read "${skill_mapper[0]}" "Sandboxen kan lese skillen i ${skill_mapper[0]}" ;;
    *)
        warn "Fant flere Confluence-skills. Gi lesetilgang til den du bruker med: cplt config set allow.read /sti/til/skill-mappa"
        for mappe in "${skill_mapper[@]}"; do info "$mappe"; done
        ;;
esac
cplt config validate >/dev/null 2>&1 || fail "cplt-konfigurasjonen er ugyldig. Kjør cplt config validate for å se feilen."

echo ""
echo -e "${BOLD}Test mot Confluence:${NC}"
token="$(hent_token)" || fail "Fant ikke tokenet i Nøkkelring."
vurder_svar "$(kall_confluence "$token")"
unset token

echo ""
info "Åpne en ny terminal, eller kjør source ~/.zshrc, og start agenten derfra."
info "cplt sender bare med $TOKEN_VAR når variabelen er satt i terminalen du starter fra."

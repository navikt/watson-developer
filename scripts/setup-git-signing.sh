#!/usr/bin/env bash
# Setter opp GPG-signering av commits og tags globalt i git.
# Skriptet importerer, eksporterer og lager aldri nøkler. Importer nøkkelen selv
# først (se docs/onboarding/gpg-signering.md).
#
#   ./scripts/setup-git-signing.sh           sett opp
#   ./scripts/setup-git-signing.sh --status  bare sjekk (brukes av doctor.sh)
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

ok()   { echo -e "  ${GREEN}✓${NC}  $1"; }
skip() { echo -e "  ${YELLOW}⟳${NC}  $1"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; }
err()  { echo -e "  ${RED}✗${NC}  $1" >&2; }

STATUS_ONLY=false
[[ "${1:-}" == "--status" ]] && STATUS_ONLY=true

if [[ "$STATUS_ONLY" == false && -n "${__CPLT_WRAPPED:-}" ]]; then
    err "Kjør setup-git-signing.sh i en vanlig terminal, ikke inne i cplt-sandboxen."
    exit 1
fi

# Hent stien fra brew selv, ikke fra PATH, så vi ikke peker på en falsk gpg.
if [[ -x /opt/homebrew/bin/brew ]]; then
    BREW_PREFIX="$(/opt/homebrew/bin/brew --prefix)"
elif [[ -x /usr/local/bin/brew ]]; then
    BREW_PREFIX="$(/usr/local/bin/brew --prefix)"
else
    err "Fant ikke Homebrew. Installer det først."
    exit 1
fi
GPG="$BREW_PREFIX/bin/gpg"
PINENTRY="$BREW_PREFIX/bin/pinentry-mac"

# Alle signeringsnøkler som er gyldige: ikke utløpt, tilbakekalt eller ugyldig,
# og med signeringsevne. Skriver ut fingeravtrykk, én per linje.
signing_fingerprints() {
    "$GPG" --list-secret-keys --with-colons 2>/dev/null | awk -F: '
        $1 == "sec" { usable = ($2 !~ /^[eri]$/ && $12 ~ /[sS]/); want_fpr = 1; next }
        $1 == "fpr" && want_fpr { if (usable) print $10; want_fpr = 0 }
    '
}

key_emails() {
    "$GPG" --list-keys --with-colons "$1" 2>/dev/null | awk -F: '$1 == "uid" && $2 !~ /^[eri]$/ { print $10 }' \
        | sed -n 's/.*<\(.*\)>.*/\1/p' | tr '[:upper:]' '[:lower:]'
}

# ---------- Statussjekk ----------
if [[ "$STATUS_ONLY" == true ]]; then
    if [[ "$(git config --global --get commit.gpgsign || true)" != "true" ]]; then
        warn "commit.gpgsign er ikke på. Kjør ./scripts/setup-git-signing.sh utenfor sandboxen"
        exit 0
    fi
    key="$(git config --global --get user.signingkey || true)"
    if [[ -z "$key" ]] || ! "$GPG" --list-secret-keys "$key" &>/dev/null; then
        err "user.signingkey mangler eller peker på en nøkkel som ikke finnes"
        exit 1
    fi
    if echo test | "$GPG" --batch --pinentry-mode error --clearsign -u "$key" >/dev/null 2>&1; then
        ok "GPG-signering virker"
    else
        warn "Signering er satt opp, men passfrasen er ikke i cache. Første commit åpner pinentry-vinduet"
    fi
    exit 0
fi

# ---------- 1. Verktøy ----------
for formula in gnupg pinentry-mac; do
    if "$BREW_PREFIX/bin/brew" list --formula "$formula" &>/dev/null; then
        skip "$formula er allerede installert"
    else
        "$BREW_PREFIX/bin/brew" install "$formula"
        ok "$formula installert"
    fi
done

# ---------- 2. Nøkkel ----------
configured="$(git config --global --get user.signingkey || true)"
if [[ -n "$configured" ]]; then
    if "$GPG" --list-secret-keys "$configured" &>/dev/null; then
        skip "user.signingkey er allerede satt ($configured)"
        FPR="$configured"
    else
        warn "user.signingkey ($configured) peker på en nøkkel som ikke finnes. Rett den med git config --global user.signingkey <fingeravtrykk>"
        exit 0
    fi
else
    fprs=()
    while IFS= read -r line; do [[ -n "$line" ]] && fprs+=("$line"); done < <(signing_fingerprints)
    case "${#fprs[@]}" in
        0)
            skip "Fant ingen gyldig hemmelig signeringsnøkkel. Importer den med: gpg --import <fil>. Kjør deretter skriptet på nytt"
            exit 0
            ;;
        1)
            FPR="${fprs[0]}"
            git config --global user.signingkey "$FPR"
            ok "user.signingkey satt til $FPR"
            ;;
        *)
            skip "Fant ${#fprs[@]} signeringsnøkler. Velg én med: git config --global user.signingkey <fingeravtrykk>"
            exit 0
            ;;
    esac
fi

# ---------- 3. E-post ----------
email="$(git config --global --get user.email | tr '[:upper:]' '[:lower:]' || true)"
if [[ -z "$email" ]]; then
    warn "user.email er ikke satt. GitHub viser ikke commits som Verified uten den"
elif key_emails "$FPR" | grep -qxF "$email"; then
    ok "user.email ($email) finnes i nøkkelen"
else
    warn "user.email ($email) finnes ikke i nøkkelen. GitHub viser ikke commits som Verified"
fi

# ---------- 4. Git-config ----------
set_if_missing() {
    local current
    current="$(git config --global --get "$1" || true)"
    if [[ -z "$current" ]]; then
        git config --global "$1" "$2"
        ok "$1 = $2"
    elif [[ "$current" == "$2" ]]; then
        skip "$1 er allerede $2"
    else
        warn "$1 er satt til $current. Lar den stå"
    fi
}
set_if_missing commit.gpgsign true
set_if_missing tag.gpgsign true
set_if_missing gpg.program "$GPG"

# ---------- 5. gpg-agent ----------
GNUPG_DIR="$HOME/.gnupg"
AGENT_CONF="$GNUPG_DIR/gpg-agent.conf"
umask 077

if [[ -L "$GNUPG_DIR" ]]; then
    warn "$GNUPG_DIR er en symlenke. Hopper over gpg-agent.conf"
elif [[ -e "$GNUPG_DIR" && ! -O "$GNUPG_DIR" ]]; then
    warn "$GNUPG_DIR eies ikke av deg. Hopper over gpg-agent.conf"
else
    if [[ ! -d "$GNUPG_DIR" ]]; then
        mkdir "$GNUPG_DIR"
        chmod 700 "$GNUPG_DIR"
    elif [[ "$(stat -f '%Lp' "$GNUPG_DIR")" != "700" ]]; then
        warn "$GNUPG_DIR har rettighetene $(stat -f '%Lp' "$GNUPG_DIR"). Anbefalt: chmod 700 $GNUPG_DIR"
    fi

    if [[ -L "$AGENT_CONF" ]]; then
        warn "$AGENT_CONF er en symlenke. Lar den stå"
    else
        if [[ ! -e "$AGENT_CONF" ]]; then
            touch "$AGENT_CONF"
            chmod 600 "$AGENT_CONF"
        fi
        changed=false
        existing_pinentry="$(awk '$1 == "pinentry-program" { print $2 }' "$AGENT_CONF")"
        if [[ -z "$existing_pinentry" ]]; then
            echo "pinentry-program $PINENTRY" >> "$AGENT_CONF"
            ok "pinentry-program satt til pinentry-mac"
            changed=true
        elif [[ "$existing_pinentry" == "$PINENTRY" ]]; then
            skip "pinentry-mac er allerede valgt"
        else
            warn "gpg-agent.conf bruker allerede $existing_pinentry. Lar den stå"
        fi
        for setting in "default-cache-ttl 3600" "max-cache-ttl 28800"; do
            if ! grep -q "^${setting%% *}[[:space:]]" "$AGENT_CONF"; then
                echo "$setting" >> "$AGENT_CONF"
                ok "$setting"
                changed=true
            fi
        done
        if [[ "$changed" == true ]]; then
            "$BREW_PREFIX/bin/gpgconf" --kill gpg-agent
            ok "gpg-agent startet på nytt"
        fi
    fi
fi

# ---------- 6. Røyktest ----------
warn "Lagrer du passfrasen i Nøkkelring, kan alle prosesser som kjører som deg signere uten å spørre, også agenter. Du velger selv i pinentry-vinduet"
if echo test | "$GPG" --clearsign -u "$FPR" >/dev/null 2>&1; then
    ok "Testsignering virker"
else
    err "Testsignering feilet. Prøv: echo test | gpg --clearsign -u $FPR"
    exit 1
fi

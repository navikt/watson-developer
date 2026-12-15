#!/usr/bin/env bash
set -euo pipefail

# Resolve repos-katalogen (der sibling-repoer klones), oppretter den om nødvendig
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOS_DIR="$SCRIPT_DIR/../repos"
mkdir -p "$REPOS_DIR"
REPOS_DIR="$(cd "$REPOS_DIR" && pwd)"

# Watson repos to clone
REPOS=(
  "https://github.com/navikt/dsop-kontroll.git"
  "https://github.com/navikt/dsop-kontroll-frontend.git"
  "https://github.com/navikt/dsop-kontroll-pdf-generator.git"
  "https://github.com/navikt/dsop-kontroll-bank-frontend.git"
  "https://github.com/navikt/holmes-brain.git"
  "https://github.com/navikt/nav-persondata-api.git"
  "https://github.com/navikt/watson-admin-api.git"
  "https://github.com/navikt/watson-guide.git"
  "https://github.com/navikt/watson-sak-frontend.git"
  "https://github.com/navikt/watson-sok.git"
  "https://github.com/navikt/watson-pdfgen.git"
  "https://github.com/navikt/watson-agentpakke.git"
)

# Colors
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

echo "📁 Kloner watson-repoer til: $REPOS_DIR"
echo ""

# pnpm install henter @navikt-pakker fra GitHub Packages via ${NODE_AUTH_TOKEN} i ~/.npmrc
if [[ -z "${NODE_AUTH_TOKEN:-}" ]] && command -v gh &>/dev/null; then
  NODE_AUTH_TOKEN="$(gh auth token 2>/dev/null || true)"
  export NODE_AUTH_TOKEN
fi

clone_repo() {
  local repo_url="$1"
  local repo_name
  local repo_path

  repo_name=$(basename "$repo_url" .git)
  repo_path="$REPOS_DIR/$repo_name"

  if [ -d "$repo_path/.git" ]; then
    echo -e "${YELLOW}⟳${NC} $repo_name eksisterer allerede — oppdaterer..."
    if git -C "$repo_path" pull --ff-only --quiet 2>/dev/null; then
      echo -e "  ${GREEN}✓${NC} Oppdatert"
    else
      echo -e "  ${RED}✗${NC} Kunne ikke oppdatere (sjekk lokale endringer)"
    fi
  else
    echo -e "${GREEN}⬇${NC} Kloner $repo_name..."
    if [[ -n "${__CPLT_WRAPPED:-}" ]]; then
      echo -e "  ${RED}✗${NC} cplt-sandboxen stopper git clone (nye .git-mapper er beskyttet). Kjør ./scripts/clone-repos.sh i en vanlig terminal"
      return 1
    fi
    # En mislykket kloning kan etterlate en halvferdig mappe. Den fjernes, så neste forsøk starter rent.
    if [ -d "$repo_path" ] && [ -z "$(ls -A "$repo_path")" ]; then
      rmdir "$repo_path"
    elif [ -d "$repo_path" ] && [ ! -e "$repo_path/.git/HEAD" ]; then
      echo -e "  ${RED}✗${NC} $repo_path finnes, men er ikke et git-repo. Flytt eller slett mappen og kjør på nytt"
      return 1
    fi
    if git clone --quiet "$repo_url" "$repo_path"; then
      echo -e "  ${GREEN}✓${NC} Klonet"
    else
      echo -e "  ${RED}✗${NC} Kloning feilet"
      [ -e "$repo_path/.git/HEAD" ] || rm -rf "$repo_path"
      return 1
    fi
  fi

  # Run setup.sh if it exists in the cloned repo
  if [ -f "$repo_path/setup.sh" ]; then
    echo -e "  ${YELLOW}⚙${NC}  Kjører setup.sh..."
    (cd "$repo_path" && bash setup.sh)
  fi

  if [[ "$repo_name" == "watson-sak-frontend" || "$repo_name" == "watson-sok" || "$repo_name" == "watson-guide" ]]; then
    echo -e "  ${YELLOW}📦${NC} Installerer frontend-avhengigheter..."
    (cd "$repo_path" && pnpm install --frozen-lockfile)
  fi

  if [[ "$repo_name" == "dsop-kontroll-frontend" ]]; then
    echo -e "  ${YELLOW}📦${NC} Installerer frontend-avhengigheter..."
    (cd "$repo_path" && npm ci --legacy-peer-deps)
  elif [[ "$repo_name" == "dsop-kontroll-bank-frontend" || "$repo_name" == "dsop-kontroll-pdf-generator" ]]; then
    echo -e "  ${YELLOW}📦${NC} Installerer Node-avhengigheter..."
    (cd "$repo_path" && npm ci)
  fi
}

temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT
pids=()
output_files=()

for repo_url in "${REPOS[@]}"; do
  repo_name=$(basename "$repo_url" .git)
  output_file="$temp_dir/$repo_name"

  clone_repo "$repo_url" >"$output_file" 2>&1 &
  pids+=("$!")
  output_files+=("$output_file")
done

failed=0
for i in "${!pids[@]}"; do
  if ! wait "${pids[$i]}"; then
    failed=$((failed + 1))
  fi
  cat "${output_files[$i]}"
done

echo ""
if [ "$failed" -gt 0 ]; then
  echo -e "${RED}✗${NC} Ferdig med $failed feil"
  exit 1
fi

"$SCRIPT_DIR/install-git-hooks.sh"

echo "✅ Ferdig!"

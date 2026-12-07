---
name: watson-setup
description: Sett opp watson-developer lokalmiljø fra scratch — installerer verktøy, kloner repoer og oppretter kind-kluster
license: MIT
compatibility: macOS (fra helt ny maskin via scripts/bootstrap.sh)
metadata:
  domain: onboarding
  tags: setup onboarding watson lokalmiljø kind tilt
---

# Watson Developer — oppsett

Skillen sjekker at watson-developer er satt opp, og sier nøyaktig hva brukeren
må kjøre selv når noe mangler.

## Hvem gjør hva

Agenten kjører nesten alltid inne i cplt-sandboxen (`$__CPLT_WRAPPED` er satt).
Sandboxen stopper alt som skriver utenfor prosjektet:

| Krever vanlig terminal | Hvorfor |
| --- | --- |
| Homebrew-installasjoner | Skriver til `/opt/homebrew` |
| `~/.zshrc`, `~/.npmrc`, `~/.config/cplt` | Utenfor prosjektet |
| `n lts`, `npm install -g`, `corepack enable` | Skriver til `~/n` |
| `git clone` | cplt beskytter nye `.git`-mapper |
| `kind create cluster`, `kubectl config` | Sandboxen får ikke `~/.kube/config` |
| `gh auth login`, `gh auth refresh` | Interaktiv innlogging i nettleseren |
| `setup-harness.sh`, `setup-npm-auth.sh`, `setup-mcp.sh`, `install-git-hooks.sh` | Skriptene stopper selv i sandboxen |

`./scripts/bootstrap.sh` gjør alt dette i en vanlig terminal før agenten
starter. Agenten skal derfor **ikke** prøve å installere eller sette opp noe
fra listen over, og ikke route rundt en sperre fra cplt. Når noe mangler, gi
brukeren én samlet kodeblokk å kjøre i en vanlig terminal, og vent på svar.

Agenten kan kjøre dette i sandboxen:

- `./scripts/doctor.sh` (bare sjekk, ingen installasjon)
- `./scripts/setup-npm-auth.sh --check`
- `docker info`
- `git -C repos/<repo> status` og `ls repos/`

## Instruksjoner til agenten

Kjør i implementeringsmodus. Er planmodus aktiv, be brukeren slå den av først.

Kjør kommandoene selv. Les output, sammenlign med forventet resultat, og gå
ikke videre før steget er i orden.

## Steg 0: bootstrap

Spør om brukeren har kjørt `./scripts/bootstrap.sh` til ende. Hvis ikke, eller
hvis stegene under viser at mye mangler, be brukeren avslutte agenten og
kjøre dette i en vanlig terminal:

```bash
cd <sti til watson-developer>
./scripts/bootstrap.sh
```

Skriptet er idempotent og hopper over det som allerede er på plass. Det kan
be om passord (Homebrew) og åpne nettleseren (`gh auth login`, `gh auth
refresh -s read:packages`).

## Steg 1: verktøy

```bash
./scripts/doctor.sh
```

**Forventet:** `✅ Alt er på plass`.

Advarselen om at auto-installasjon er slått av i sandboxen er forventet.
Advarselen om at GitHub Packages ikke kunne sjekkes fra sandboxen er også
forventet, se steg 3.

Hvis noe mangler, be brukeren kjøre `./scripts/doctor.sh` i en vanlig terminal.
Den installerer det som mangler og legger nødvendige linjer i `~/.zshrc`:

- Node med `n` i `~/n` (`N_PREFIX`), så `sudo` ikke trengs
- corepack med npm, fordi Node 25 og nyere ikke har det med
- Homebrew sin `python3` først i PATH, fordi macOS har python3 3.9 i `/usr/bin`

Ble Node installert nå, må brukeren også kjøre `./scripts/setup-harness.sh`,
så sandboxen får lesetilgang til `~/n`. Deretter må agenten startes på nytt.

## Steg 2: cplt-tilganger

Sjekk at `node -v`, `pnpm -v` og `java -version` virker i sandboxen. Feiler en
av dem med «Operation not permitted» eller «command not found» mens doctor i
vanlig terminal er grønn, mangler sandboxen lesetilgang. Be brukeren kjøre
`./scripts/setup-harness.sh` i en vanlig terminal og starte agenten på nytt.

## Steg 3: GitHub Packages

```bash
./scripts/setup-npm-auth.sh --check
```

**Forventet:** `✓ Tilgang til GitHub Packages`, eller advarselen om at det
ikke kunne sjekkes fra sandboxen. Ved advarsel, spør brukeren om
`./scripts/setup-npm-auth.sh` er kjørt i en vanlig terminal. Skriptet legger
`${NODE_AUTH_TOKEN}` i `~/.npmrc` og setter variabelen fra `gh auth token`
i `~/.zshrc`. Be aldri brukeren lime inn et token, og skriv aldri et token i
klartekst til en fil.

## Steg 4: repoer

```bash
ls repos/
```

**Forventet:** `holmes-brain`, `nav-persondata-api`, `watson-admin-api`,
`watson-agentpakke`, `watson-guide`, `watson-pdfgen`, `watson-sak-frontend`
og `watson-sok`, hver med `.git`, og `node_modules` i `watson-sak-frontend`,
`watson-sok` og `watson-guide`.

Mangler noe, be brukeren kjøre `./scripts/clone-repos.sh` i en vanlig terminal.
Skriptet rydder bort halvferdige mapper fra mislykkede kloneforsøk.

## Steg 5: Docker og kind

```bash
docker info > /dev/null 2>&1 && echo "Docker kjører" || echo "Docker kjører IKKE"
```

Agenten kan ikke sjekke kind-klusteret fra sandboxen. Spør brukeren om
`./scripts/setup-kind.sh` har skrevet `✓ Klar`. Hvis ikke, be brukeren kjøre
det i en vanlig terminal.

## Etter fullført setup

```
────────────────────────────────────────
✅ Watson-oppsettet er klart!

Neste steg:
  • Start lokalmiljøet med: ./start  (i en vanlig terminal)
  • Tilt UI:                http://localhost:10350
  • Swagger UI:             http://localhost:8080/swagger-ui/index.html
  • Watson Sak:             http://localhost:5174
  • mock-oauth2:            http://localhost:8090
  • Les arkitekturkartet:   docs/arkitektur/README.md
  • Les domeneordbok:       docs/domene/ordbok.md
  • Spør i Slack:           #team-holmes
────────────────────────────────────────
```

## Feilsøking

| Problem | Løsning (i vanlig terminal) |
| --- | --- |
| `n lts`: «sudo required» | `export N_PREFIX="$HOME/n"` i `~/.zshrc`, eller kjør `./scripts/doctor.sh` |
| `corepack not found` | `npm install -g corepack && corepack enable` |
| doctor: python3 3.9 er for gammel | `./scripts/doctor.sh` legger `$(brew --prefix python@3.12)/libexec/bin` først i PATH |
| `pnpm install` gir 401 | `./scripts/setup-npm-auth.sh` |
| `git clone`: «Operation not permitted» | Kjør `./scripts/clone-repos.sh` utenfor sandboxen |
| Docker kjører ikke | Start Docker Desktop |
| Port opptatt (5432, 8080, 8090) | `lsof -i :<port>` og stopp prosessen |
| kind-kluster i dårlig tilstand | `kind delete cluster --name watson && ./scripts/setup-kind.sh` |

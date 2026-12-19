# watson-developer

![Holmes og Watson](docs/holmes-og-watson.png)

Inngangsport og utviklermiljø for **Team Holmes** sin Watson-portefølje.

> Watson er Nav Kontrolls system for å avdekke og forebygge misbruk av Nav-ytelser.
> Saksbehandlere bruker Watson til å administrere kontrollsaker og søke opp brukere.

---

## Slik henger det sammen

`watson-developer` inneholder ingen applikasjonskode og bygger ingen apper selv. Repoet samler skript, dokumentasjon og Tilt-oppsett for lokal kjøring. Selve applikasjonene klones inn i `repos/` (git-ignorert her). Hver mappe i `repos/` er et eget Git-repo med egne brancher, PR-er og bygg.

### Lokal kjøring med Tilt

`./start` velger en lokal brukerprofil og kjører `tilt up`. Tilt starter miljøet i tre lag for å unngå tunge imagebygg når du endrer kode:

- `kind` (lokalt Kubernetes-cluster) kjører `postgres` og `mock-oauth2-server`.
- Docker-containere kjører PDF-tjenestene (`watson-pdfgen`, `watson-gotenberg` og `dsop-pdfgen`).
- Lokale prosesser på Macen kjører appene direkte fra `repos/`. Backends starter med `./gradlew bootRun`, og frontends henter mock-token fra `localhost:8090` og kjører `pnpm run dev:local`.

Tilt restarter ikke tjenestene automatisk når du endrer kode. Restart i Tilt UI (`http://localhost:10350`) eller med `tilt trigger <tjenestenavn>`. Mer om oppsettet står i [docs/LOKALMILJO.md](docs/LOKALMILJO.md).

### Bygg, test og deploy

`watson-developer` har bare GitHub Actions for fødselsnummersjekk (`fnr-guard`) og daglig vaktrapport til Slack. Bygg, tester og deploy skjer i hvert enkelt repo under `repos/`:

| Del | Lokal sjekk før PR | CI og deploy i GitHub Actions |
| --- | --- | --- |
| Frontend (`watson-sak-frontend`, `watson-sok`) | `pnpm run verify` (vitest, oxlint, oxfmt, tsc og knip) | PR kjører sjekker og Playwright. Merge til `main` deployer til `dev` (eller bruk deploy-knappen i PR-en). Ny GitHub Release deployer til `prod`. |
| Backend (`watson-admin-api`, `nav-persondata-api`) | `./gradlew build` (krever at Docker kjører for Testcontainers) | PR kjører `./gradlew build`. Merge til `main` deployer til `dev`. Ny GitHub Release deployer til `prod`. |

### Daglige kommandoer

Kjør disse fra `watson-developer` i en vanlig terminal (utenfor `cplt`-sandboxen):

- `./sync.sh` henter siste `main`/`master` i `watson-developer` og i alle repoer under `repos/` uten lokale endringer.
- `./start` (eller for eksempel `./start leder`) starter hele lokalmiljøet i Tilt.
- `./scripts/doctor.sh` sjekker at Java, Node, pnpm, Docker, kind, tokens og git-hooks er i orden.

---

## Portefølje

| Repo                                                                 | Teknologi               | Beskrivelse                                            | Dokumentasjon                                                                         |
| -------------------------------------------------------------------- | ----------------------- | ------------------------------------------------------ | ------------------------------------------------------------------------------------- |
| [dsop-kontroll](https://github.com/navikt/dsop-kontroll) | Ktor + Kotlin | Backend for bankforespørsler | [Lokalmiljø](docs/LOKALMILJO.md#dsop) |
| [dsop-kontroll-frontend](https://github.com/navikt/dsop-kontroll-frontend) | React + Express | Saksbehandlergrensesnitt for DSOP (Argus) | |
| [dsop-kontroll-pdf-generator](https://github.com/navikt/dsop-kontroll-pdf-generator) | Node.js + React + pdfgen | Brev og PDF-er for DSOP | |
| [dsop-kontroll-bank-frontend](https://github.com/navikt/dsop-kontroll-bank-frontend) | Next.js + Aksel | Bankens svarskjema | |
| [holmes-brain](https://github.com/navikt/holmes-brain)               | TypeScript              | KI-drevet internwiki for Team Holmes                   |                                                                                       |
| [nav-persondata-api](https://github.com/navikt/nav-persondata-api)   | Spring Boot + Kotlin    | Persondata, ytelser og arbeidsforhold                  | [Confluence](https://confluence.adeo.no/spaces/THLMS/pages/720908266/Watson+S%C3%B8k) |
| [watson-admin-api](https://github.com/navikt/watson-admin-api)       | Spring Boot 4 + Kotlin  | Kjernebackend — kontrollsaker, tilgangskontroll, Kafka |                                                                                       |
| [watson-guide](https://github.com/navikt/watson-guide)               | TypeScript              | Brukerrettede veiledninger for Watson-porteføljen      |                                                                                       |
| [watson-pdfgen](https://github.com/navikt/watson-pdfgen)             | pdfgenrs + Docker       | PDF-renderer for Watson                                |                                                                                       |
| [watson-sak-frontend](https://github.com/navikt/watson-sak-frontend) | React Router v7 + Aksel | Saksbehandler-UI for kontrollsaker                     | [Confluence](https://confluence.adeo.no/spaces/THLMS/pages/720913429/Watson+Sak)      |
| [watson-sok](https://github.com/navikt/watson-sok)                   | React Router v7 + Aksel | Oppslag på brukere (fnr / d-nummer)                    | [Confluence](https://confluence.adeo.no/spaces/THLMS/pages/720908266/Watson+S%C3%B8k) |

---

## Lokale apper og porter

Dette er de konfigurerte adressene når du starter lokalmiljøet med `./start`.

### Frontend

| App | Adresse |
| --- | --- |
| Watson Søk | <http://localhost:5173> |
| Watson Sak | <http://localhost:5174> |
| DSOP Kontroll (Argus) | <http://127.0.0.1:8000> |
| DSOP Bank | <http://127.0.0.1:3000/samarbeidspartner/kontoopplysninger/skjema> |

Bankskjemaet trenger `?skjemaid=…` i adressen. Etter at du har opprettet en
forespørsel, viser `bash scripts/dsop-status.sh` banklenken.

### Backend og PDF

| Tjeneste | Port |
| --- | ---: |
| `watson-admin-api` | 8080 |
| `nav-persondata-api` | 8081 |
| `watson-pdfgen` | 8082 |
| `watson-gotenberg` | 8083 |
| `dsop-kontroll` | 8100 |
| `dsop-kontroll-pdf-generator` | 9000 |
| DSOP `pdfgen`-renderer | 8070 |

Se [lokalmiljøoversikten](docs/LOKALMILJO.md) for oppstart og verifisering.

## Kom i gang

> **Designer eller ikke-utvikler?** Les [Kom i gang uten å kode](docs/onboarding/uten-kode.md).

Kjør dette i Terminal på Macen din:

```bash
xcode-select --install   # bare på helt ny Mac, vent til installasjonen er ferdig
mkdir -p ~/code/nav/holmes/watson && cd ~/code/nav/holmes/watson
git clone https://github.com/navikt/watson-developer.git
cd watson-developer
./scripts/bootstrap.sh
```

`xcode-select --install` trengs bare på en helt ny Mac. Uten Xcode Command
Line Tools åpner `git clone` en installasjonsdialog i stedet for å klone.

`bootstrap.sh` spør hvilken agent du vil bruke: [opencode](https://opencode.ai/v2/docs)
(standard), [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli)
eller [pi](https://www.npmjs.com/package/@earendil-works/pi-coding-agent). Du kan
også velge med `./scripts/bootstrap.sh --agent copilot`.

Skriptet gjør hele oppsettet før agenten starter:

- installerer Homebrew, git, gh og agenten, og logger deg inn på GitHub
- installerer resten av verktøyene med `doctor.sh`, blant annet Docker, kind,
  tilt, Node (med `n` i `~/n`), pnpm, Java, naisdevice og nais
- setter opp tilgang til GitHub Packages uten token i klartekst
- kloner repoene og oppretter kind-klusteret

Agenten kjører i cplt-sandboxen og får ikke lov til å installere eller klone
noe selv. Skriptet kan be om passord og åpne nettleseren underveis. Det kan kjøres på
nytt og hopper over det som allerede er på plass. Når agenten har startet,
skriver du:

```text
Kjør skillen watson-setup
```

Skillen sjekker at alt er på plass, og forteller hva du må kjøre i en vanlig
terminal hvis noe mangler. Åpne en ny terminal, så får du med endringene i
`~/.zshrc`. Start lokalmiljøet med `./start`.

For manuelt oppsett, se [docs/SETUP.md](docs/SETUP.md).

### MCP-servere

MCP-serverne teamet bruker står i [`mcp-servere.txt`](mcp-servere.txt).
`bootstrap.sh` og `./sync.sh` setter opp de som mangler med
`nav-pilot mcp enable`. Du kan også kjøre det selv i en vanlig terminal:

```bash
./scripts/setup-mcp.sh
```

Legg nye servere til i `mcp-servere.txt`, så får resten av teamet dem ved
neste `./sync.sh`.

Ny i teamet? Start med [onboarding-sjekklisten](docs/onboarding/sjekkliste.md).

---

## Synkroniser repoene

```bash
./sync.sh
```

Sjekker ut standardbranchen (det `origin/HEAD` peker på, med fallback til `main`/`master`) og henter nyeste endringer i `watson-developer` og alle git-repoer i `repos/`.
Repoene synkroniseres parallelt. Repoer med ukommiterte endringer i sporede filer
hoppes over, slik at ingenting går tapt.

Hvis repoene bruker SSH, kan du bytte alle remotes til HTTPS fra en vanlig
terminal utenfor sandboksen:

```bash
./scripts/https-remotes.sh
```

Skriptet endrer hente-URL-er og eksplisitte push-URL-er i alle repoene direkte
under `repos/`. Det beholder remote-navnene og lar HTTPS-URL-er være uendret.
SSH-URL-er med eksplisitt port og lokale filstier støttes ikke. Skriptet lar
disse være uendret, skriver en feilmelding og avslutter med feilkode.
Det endrer ikke brancher, arbeidsfiler eller globale Git-innstillinger.

---

## fnr-guard

[fnr-guard](https://github.com/navikt/fnr-guard) stopper commits som inneholder gyldige fødselsnumre eller D-numre, i `watson-developer` og i alle repoene under `repos/`. `clone-repos.sh` og `sync.sh` installerer den. Den hentes som devDependency fra GitHub Packages. `./scripts/setup-npm-auth.sh` setter opp tilgangen (kjøres av `bootstrap.sh` og `doctor.sh`).

```bash
./scripts/install-git-hooks.sh           # installer på nytt
./scripts/install-git-hooks.sh --status  # vis status, kjøres også av doctor.sh
```

Hvilke repoer og mapper som skannes, står i `.fnr-guard.json`. Hvis et tall bare ser ut som et fødselsnummer, kan du unnta linjen med `fnr-guard-ignore: <begrunnelse>`. Se [unntak](https://github.com/navikt/fnr-guard/blob/main/docs/unntak.md).

For å sjekke om funn i historikken er ekte personer, kan du eksportere numrene til en fil utenfor repoet:

```bash
node scripts/eksporter-funn.mjs ~/fnr-funn.txt --history
```

⚠️ Fila inneholder persondata hvis numrene er ekte. Slett den når du er ferdig.

---

## Starte lokalmiljøet interaktivt

```bash
./start
```

Spør hvilken bruker du vil logge inn som i `watson-sak-frontend` (saksbehandler eller leder,
se tabellen under), setter `BRUKERPROFIL` deretter, og kjører `tilt up` med output direkte i
terminalen. Praktisk når du ikke trenger å huske hvilken profil-id som hører til hvem.

`./start` støtter også direkte valg av profil. Et tall velger profilen fra menyen,
mens tekstfiltre velger den første profilen som matcher:

```bash
./start 1
./start leder
./start saksbehandler
./start utreder
./start vanlig
./start øst
./start øst leder
./start leder vest
./start holmes
```

`utreder` og `vanlig` er aliaser for `saksbehandler`, og flere tekstfiltre kan
kombineres i valgfri rekkefølge. Ugyldige filtre avslutter med en feilmelding.

---

## Lokale adresser

Når Tilt kjører, finner du alt her. Tilt UI viser også om hver tjeneste er oppe.

### Apper (for designere og andre som vil se løsningen)

| App                 | Adresse                                        | Hva                                          |
| ------------------- | ---------------------------------------------- | -------------------------------------------- |
| Watson Sak          | [localhost:5174](http://localhost:5174)        | Saksbehandling av kontrollsaker              |
| Watson Søk          | [localhost:5173](http://localhost:5173)        | Oppslag på personer                          |
| Watson Guide        | [localhost:5175](http://localhost:5175)        | Veiledninger for Watson                      |
| Tilt UI             | [localhost:10350](http://localhost:10350)      | Status, logger og restart av alle tjenester  |

Hvilken bruker du er logget inn som i Watson Sak, styres av `BRUKERPROFIL`. Se
[Lokal ledervisning](#lokal-ledervisning).

### Backend og infrastruktur

| Tjeneste                    | Adresse                                                                          |
| --------------------------- | -------------------------------------------------------------------------------- |
| watson-admin-api            | [localhost:8080/swagger-ui](http://localhost:8080/swagger-ui/index.html), [health](http://localhost:8080/actuator/health) |
| nav-persondata-api          | [localhost:8081/actuator/health](http://localhost:8081/actuator/health)          |
| watson-pdfgen               | [localhost:8082/internal/is_ready](http://localhost:8082/internal/is_ready)      |
| watson-gotenberg            | [localhost:8083/health](http://localhost:8083/health)                            |
| mock-oauth2-server          | [localhost:8090](http://localhost:8090)                                          |
| WireMock (nav-persondata-api) | [localhost:7164/__admin/mappings](http://localhost:7164/__admin/mappings)      |
| PostgreSQL                  | `localhost:5432`                                                                 |

---

## Lokal ledervisning

I `watson-sak-frontend` kan lederoversikten startes direkte med mockdata:

```bash
cd repos/watson-sak-frontend
pnpm dev:leder
```

Dette starter frontend på `http://localhost:5174` med mockdata og logger deg inn som leder.

Med Tilt kjører lederoversikten i stedet mot en ekte lokal `watson-admin-api`
(`ENVIRONMENT=local-backend`), slik at du får reelle saker og ansatte tilbake fra backenden.
Sett profilen ved oppstart:

```bash
BRUKERPROFIL=leder-øst tilt up watson-sak-frontend
```

`BRUKERPROFIL` styrer hvilket OAuth-token `start-sak-frontend.sh` henter fra
mock-oauth2-server, og dermed hvilken mock-bruker (via `NomClientMock`/`mock-saksbehandlere.json`)
backenden logger deg inn som:

| `BRUKERPROFIL`                    | Navn               | NAVident  | Enhet                          | Leder? |
| --------------------------------- | ------------------ | --------- | ------------------------------ | ------ |
| `saksbehandler-analyse` (default) | Bjarte Byråkratsen | `L999999` | Nav Kontroll Analyse Seksjon 1 | Nei    |
| `leder-analyse`                   | Stian Sjeferud     | `L900006` | Nav Kontroll Analyse Seksjon 1 | Ja     |
| `leder-øst`                       | Ove Overordnerud   | `L900000` | Nav Kontroll Øst Seksjon 1     | Ja     |
| `leder-vest`                      | Kari Kommandørsen  | `L900001` | Nav Kontroll Vest Seksjon 1    | Ja     |
| `saksbehandler-øst-1`             | Ulrikke Utrederson | `L900002` | Nav Kontroll Øst Seksjon 1     | Nei    |
| `saksbehandler-øst-2`             | Trine Trygdesen    | `L900003` | Nav Kontroll Øst Seksjon 2     | Nei    |
| `saksbehandler-vest-1`            | Kjell Kontrollsen  | `L900004` | Nav Kontroll Vest Seksjon 1    | Nei    |
| `saksbehandler-vest-2`            | Gunnar Granskeren  | `L900005` | Nav Kontroll Vest Seksjon 2    | Nei    |
| `saksbehandler-tipsmottak`        | Tina Tipsmottaker  | `L900007` | Tipsmottak                     | Nei    |
| `leder-tipsmottak`                | Tor Tipssjef       | `L900008` | Øst Seksjon 2 og Tipsmottak    | Ja     |
| `holmes`                          | Bjarte Byråkratsen | `L999999` | Nav Kontroll Analyse Seksjon 1 | Nei    |

`holmes` er Bjarte med Holmes-gruppen i tillegg, så du kan korrigere saker under «Korriger sak».

De fire lederprofilene og saksbehandlerne under dem gjør det mulig å teste overføring av saker
mellom saksbehandlere i samme enhet og på tvers av enheter (Analyse/Øst/Vest/Tipsmottak). Tipsmottak finnes bare i Watson. Tina tilhører Øst i NOM, men backenden gir
henne enheten Tipsmottak fordi hun står på listen i `application-local.yml`. Tor leder Øst Seksjon 2
i NOM og står på lederlisten, så han leder både Øst og Tipsmottak og velger enhet på forsiden. Uten `BRUKERPROFIL` beholder Tilt dagens standard og logger deg inn som
`saksbehandler-analyse`.

Starter du Tilt fra en allerede kjørende sesjon, stopp frontend-ressursen først og start den
på nytt med miljøvariabelen satt, f.eks. `BRUKERPROFIL=leder-øst tilt trigger watson-sak-frontend`
(eller restart via Tilt UI etter å ha eksportert variabelen i terminalen Tilt kjører i).

---

## Katalogstruktur

```
watson-developer/
├── Tiltfile
├── sync.sh
├── start
├── kind/cluster.yaml
├── k8s/watson-admin-api/
├── scripts/
│   ├── clone-repos.sh
│   ├── setup-confluence.sh
│   ├── setup-kind.sh
│   ├── setup-npm-auth.sh
│   ├── sync-repos.sh
│   ├── start.sh
│   ├── start-sak-frontend.sh
│   └── doctor.sh
├── docs/
│   ├── arkitektur/
│   ├── domene/
│   └── onboarding/
└── repos/                      ← klonede sibling-repoer (git-ignorert)
    ├── holmes-brain/
    ├── nav-persondata-api/
    ├── watson-admin-api/
    ├── watson-guide/
    ├── watson-sak-frontend/
    ├── watson-sok/
    └── watson-pdfgen/
```

---

## Dokumentasjon

| Dokument                                                       | Innhold                                          |
| -------------------------------------------------------------- | ------------------------------------------------ |
| [docs/SETUP.md](docs/SETUP.md)                                 | Detaljert oppsett — verktøykrav og steg-for-steg |
| [docs/LOKALMILJO.md](docs/LOKALMILJO.md)                       | Teknisk: hybrid-modus, porter, token, deployment |
| [docs/arkitektur/](docs/arkitektur/README.md)                  | Systemkart, autentisering og dataflyt            |
| [docs/domene/ordbok.md](docs/domene/ordbok.md)                 | Domenebegreper og forkortelser                   |
| [docs/onboarding/sjekkliste.md](docs/onboarding/sjekkliste.md) | Sjekkliste for nye utviklere                     |
| [docs/onboarding/uten-kode.md](docs/onboarding/uten-kode.md)   | Kom i gang for designere og andre som ikke koder |

---

## Nyttige lenker

| Ressurs      | Lenke                                                          |
| ------------ | -------------------------------------------------------------- |
| GitHub-team  | [navikt/holmes](https://github.com/orgs/navikt/teams/holmes)   |
| Nais console | [console.nav.cloud.nais.io](https://console.nav.cloud.nais.io) |
| Slack        | `#team-holmes` — legg til kanalene manuelt                     |
| Confluence   | [Team Holmes](https://confluence.adeo.no/spaces/THLMS)         |

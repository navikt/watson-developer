# Kom i gang uten å kode

For designere, produktledere og andre som vil se og prøve Watson på sin egen
maskin, eller be KI-agenten om små endringer. Du trenger ikke kunne kode.

Oppsettet er allerede gjort for deg? Da kan du hoppe rett til
[Hver dag](#hver-dag). Hvis ikke, be en utvikler sitte med deg første gang,
eller følg [Kom i gang i README](../../README.md#kom-i-gang).

## Hver dag

### 1. Sjekk at Docker kjører

Se etter en liten hval øverst til høyre i menylinjen på Macen.

- **Ser du hvalen**, kjører Docker. Gå videre.
- **Ser du ikke hvalen**, trykk `⌘ + mellomrom`, skriv `Docker` og trykk Enter.
  Vent til hvalen dukker opp og slutter å bevege seg. Det kan ta et minutt.

Docker kan be deg logge inn. **Ikke logg inn.** Lukk vinduet eller trykk
«Skip». Docker virker helt fint uten.

### 2. Gå til watson-developer-mappen

Åpne appen **iTerm** (`⌘ + mellomrom`, skriv `iTerm`, Enter). Gå til mappen
der `watson-developer` ligger. Den ligger ofte på ett av disse stedene:

```bash
cd ~/code/nav/holmes/watson/watson-developer
cd ~/code/watson-developer
cd ~/watson-developer
```

Prøv én linje om gangen. Får du `no such file or directory`, prøv neste. Finner
du ikke mappen, spør en utvikler. Resten av guiden går ut fra at du står i
denne mappen.

### 3. Hent nyeste versjon

Gjør dette **hver gang** før du starter. Da får du det siste utviklerne har
laget, og du slipper feil som allerede er fikset:

```bash
./sync.sh
```

### 4. Start Watson

1. Skriv dette og trykk Enter:

   ```bash
   ./start
   ```

2. Du får spørsmål om hvilken bruker du vil være i Watson Sak. Skriv tallet
   ved siden av den du vil ha, og trykk Enter. Usikker? Velg 1.

La dette vinduet stå åpent så lenge du bruker Watson. Lukker du det, stopper
alt.

### 5. Vent til alt er grønt

Åpne [Tilt](http://localhost:10350) i nettleseren. Tilt viser alle delene av
Watson. Vent til alle er grønne. Første gang kan det ta flere minutter, etterpå
går det raskere.

Er noe rødt etter noen minutter? Se [Når noe ikke virker](#når-noe-ikke-virker).

### 6. Åpne appene

| App          | Lenke                                     | Hva det er                          |
| ------------ | ----------------------------------------- | ----------------------------------- |
| Watson Sak   | [localhost:5174](http://localhost:5174)   | Saksbehandling av kontrollsaker     |
| Watson Søk   | [localhost:5173](http://localhost:5173)   | Oppslag på personer                 |
| Watson Guide | [localhost:5175](http://localhost:5175)   | Brukerveiledningen                  |
| Tilt         | [localhost:10350](http://localhost:10350) | Status for alt som kjører           |

All data er testdata. Ingen ekte personer.

Lenker i iTerm åpner du ved å holde inne `⌘` og trykke på dem.

### 7. Stopp når du er ferdig

Gå til iTerm-vinduet der Watson kjører og trykk `Ctrl + C`.

## Be KI-agenten om hjelp

1. Åpne et **nytt** iTerm-vindu (`⌘ + T`), så Watson kan kjøre videre i det
   første.
2. Skriv:

   ```bash
   cd <mappen fra steg 2>
   nav-pilot
   ```

3. Skriv hva du vil ha på vanlig norsk, for eksempel «Gjør knappen Opprett sak
   i Watson Sak grønn» eller «Hvorfor ser jeg ikke saken min i listen?».

Agenten ber deg av og til godkjenne noe. Les hva den vil gjøre før du sier ja.
Er du usikker, spør den: «Hva betyr det?».

### Lag pull request og si fra til en utvikler

Be alltid agenten om å **lage en pull request** (PR) når du er fornøyd med en
endring. Da havner endringen i et forslag som en utvikler ser over før den går
videre. Slik ødelegger du ingenting ved et uhell.

- Si for eksempel: «Lag en PR med denne endringen».
- Send lenken til PR-en i `#baker-street` på Slack, eller direkte til en
  utvikler.
- Ikke be agenten om å merge, deploye eller slette noe.

### «MCP fungerer ikke»

Agenten bruker tillegg (MCP-er) for å snakke med Figma, Aha! og lignende. Sier
agenten at en MCP ikke virker, må du som regel logge inn på nytt:

1. Skriv `/mcp` i agenten og trykk Enter.
2. Velg den MCP-en som sier at den trenger innlogging.
3. Logg inn i nettleseren som åpner seg, og gå tilbake til iTerm.

## Når noe ikke virker

| Problem                                         | Prøv dette                                                                                                   |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| `./start` feiler med en gang, eller alt er rødt | Sjekk at Docker kjører (hvalen i menylinjen). Start Docker, vent, og kjør `./start` på nytt.                  |
| En app i tabellen over laster ikke              | Se i [Tilt](http://localhost:10350) om den er grønn. Vent litt til hvis den fortsatt starter.                |
| Én ting er rød i Tilt                           | Trykk på den, og så på sirkelpila (↻) for å starte den på nytt.                                              |
| «Port is already in use» eller lignende         | Watson kjører kanskje allerede i et annet vindu. Lukk det med `Ctrl + C` og kjør `./start` på nytt.          |
| Watson ser gammelt ut                           | Stopp med `Ctrl + C`, kjør `./sync.sh` for å hente nyeste versjon, og så `./start`.                          |
| Fortsatt fast                                   | Be agenten: «Kjør scripts/doctor.sh og forklar hva som er galt». Eller spør i `#baker-street`.                |
| Alt annet                                       | Omstart av Macen løser overraskende mye. Husk å starte Docker etterpå.                                       |

## Ord du kan møte

| Ord          | Betyr                                                                 |
| ------------ | --------------------------------------------------------------------- |
| Terminal     | Vinduet der du skriver kommandoer. Hos oss: iTerm.                    |
| Docker       | Programmet som kjører databasen og andre deler av Watson i bakgrunnen. |
| Tilt         | Starter alle delene av Watson og viser status for hver av dem.        |
| localhost    | Din egen maskin. Lenkene virker bare når Watson kjører hos deg.       |
| Branch       | En egen kopi av koden der du kan endre uten å påvirke andre.          |
| Pull request | Et forslag til endring som en utvikler ser over før det tas i bruk.   |
| nav-pilot    | KI-agenten du snakker med i terminalen.                               |
| Utvikler     | Svært sentral person som kan løse alle problemene dine.               |

---
name: innsikt-grafer
description: Skriv BigQuery-SQL for grafer i Innblikk (Navs Umami-baserte nettstatistikk) for hvilken som helst app. Bruk når du lager eller retter en graf, et dashboard eller en metrikk i Innblikk, eller når tall fra Umami virker rare.
license: MIT
compatibility: Innblikk (Metabase) mot BigQuery-datasettet team-researchops-prod-01d6
metadata:
  domain: analytics
  tags: innblikk umami bigquery sql metabase dashboard grafer statistikk
---

# Grafer i Innblikk

Denne skillen hjelper deg å skrive SQL for grafer i Innblikk. Innblikk er Metabase oppå Umami-data i BigQuery. Skillen gjelder alle apper som sender data til Innblikk, ikke én bestemt app.

Arbeidsflyt:

1. [Finn nettsteds-ID og hendelsene i appen](#1-finn-fakta-i-appen-før-du-skriver-sql)
2. [Velg riktig mål](#2-velg-riktig-mål)
3. [Skriv spørringen med malene](#3-maler)
4. [Sjekk fallgruvene](#4-fallgruver)

## 1. Finn fakta i appen før du skriver SQL

Ikke gjett hendelsesnavn eller datanøkler. Les dem fra koden hver gang, siden de endres oftere enn denne skillen.

**Nettsteds-ID.** Søk etter `UMAMI_SITE_ID`, `data-website-id` eller `sporingId` i Nais-filene og koden. Prod og dev har ulike ID-er. Bruk prod-ID-en med mindre brukeren ber om noe annet.

```bash
grep -rn "UMAMI_SITE_ID\|data-website-id\|websiteId" .nais/ app/ src/ 2>/dev/null
```

**Hendelser og datanøkler.** Finn sporingsfunksjonen (ofte `sporHendelse`, `track` eller `umami.track`) og alle kall til den.

```bash
grep -rn "sporHendelse(\|umami.track(\|track(" --include=*.ts --include=*.tsx app/ src/
```

Noter tre ting for hver hendelse:

- Det nøyaktige navnet. Umami kutter navn til 50 tegn.
- Nøklene i dataobjektet, for eksempel `{ kategori }` eller `{ hotkey }`.
- Om verdien er tekst eller tall. Tekst havner i `string_value`, tall i `number_value`.

**Typen som lister hendelsesnavn kan lyve.** En union-type kan inneholde navn som aldri sendes. Tell bare kall som faktisk finnes i koden.

**Anonymisering.** Sjekk om appen har en `before-send`-hook. Den kan fjerne nøkler og erstatte ID-er i URL-er, for eksempel `/saker/123` til `/saker/:sakId`. Ikke grupper på felt som hooken fjerner.

**Hvilken verdi kommer først.** Se hvordan verdien bygges før du filtrerer på den. Et eksempel er `organisasjoner.join(", ").toLowerCase()`: da er verdien skrevet med små bokstaver, og flere verdier står i én tekst.

## 2. Velg riktig mål

| Mål | SQL | Pålitelig? |
|---|---|---|
| Antall hendelser | `COUNT(*)` | Ja |
| Sidevisninger | `COUNT(*)` med `event_type = 1` | Ja |
| Besøk | `COUNT(DISTINCT visit_id)` | Delvis, for lavt i interne apper |
| Unike økter | `COUNT(DISTINCT session_id)` | Nei i interne apper |
| Unike personer | Ingen | Kan ikke måles med Umami |

**Unike økter er ikke unike brukere.** Umami lager `session_id` som en hash av nettsted, IP-adresse, user agent og et salt som byttes hver måned. Det brukes ingen cookie. Ansatte på Nav-nettet deler proxy-IP og har samme administrerte nettleser. Mange personer får derfor samme økt. I én intern app ga 200 aktive saksbehandlere bare 20–46 økter i måneden, med 30–240 sidevisninger per økt.

Når brukeren ber om «unike brukere» i en intern app:

1. Forklar at Umami ikke kan svare på det.
2. Tilby sidevisninger eller antall hendelser i stedet.
3. Hvis de trenger tallet, foreslå å telle i backend, der identen finnes. Ikke foreslå å sende en hash av NAV-identen til Umami. Identene er så få at hashen kan reverseres, så det er en personopplysning.

Slik sjekker du om økter er slått sammen:

```sql
SELECT
  e.url_path AS side,
  COUNT(*) AS sidevisninger,
  COUNT(DISTINCT e.visit_id) AS besok,
  COUNT(DISTINCT e.session_id) AS okter,
  ROUND(COUNT(*) / COUNT(DISTINCT e.session_id), 1) AS visninger_per_okt
FROM `team-researchops-prod-01d6.umami_views.event` e
WHERE e.website_id = '<NETTSTEDS-ID>'
  AND e.event_type = 1
  AND DATE(e.created_at, 'Europe/Oslo') >= DATE_SUB(CURRENT_DATE('Europe/Oslo'), INTERVAL 30 DAY)
GROUP BY side
ORDER BY sidevisninger DESC
LIMIT 20
```

Hvis `visninger_per_okt` er i hundrevis, er øktene slått sammen.

## 3. Maler

### Tabeller

| Tabell | Innhold |
|---|---|
| `team-researchops-prod-01d6.umami_views.event` | Én rad per sidevisning eller hendelse |
| `team-researchops-prod-01d6.umami_views.event_data` | Dataobjektet til hendelsen, i `event_parameters` |
| `team-researchops-prod-01d6.umami_views.session` | Økt, med blant annet `screen` |
| `team-researchops-prod-01d6.umami.public_website_event` | Eldre view med de samme hendelsene |

Viktige kolonner i `event`:

- `website_id`
- `event_type`: `1` er sidevisning og `2` er egendefinert hendelse
- `event_name`
- `url_path`
- `created_at` (UTC)
- `session_id` og `visit_id`
- `event_id`

### Filtre i Innblikk

- `[[AND {{created_at}}]]` kobler grafen til periodevelgeren. Variabelen må være et feltfilter mot `event.created_at`.
- Andre valgfrie blokker, som `[[AND e.url_path = {{url_sti}}]]`, støttes ikke alltid. Da får du `Expected "]" but got keyword AND`. Fjern blokken eller gjør filteret obligatorisk.
- Grafer med fast periode, som «siste 7 dager», skal ikke ha `{{created_at}}`. Ellers overstyrer periodevelgeren den faste perioden.

### Hendelser over tid

Bytt `WEEK(MONDAY)` med `MONTH` eller fjern `DATE_TRUNC` for per dag.

```sql
SELECT
  DATE_TRUNC(DATE(created_at, 'Europe/Oslo'), WEEK(MONDAY)) AS uke,
  event_name AS hendelse,
  COUNT(*) AS antall
FROM `team-researchops-prod-01d6.umami_views.event`
WHERE website_id = '<NETTSTEDS-ID>'
  [[AND {{created_at}}]]
  AND event_type = 2
  AND event_name IN ('<hendelse 1>', '<hendelse 2>')
GROUP BY uke, hendelse
ORDER BY uke ASC
LIMIT 1000
```

### Gruppere på en datanøkkel

Bruk denne joinen hver gang du trenger noe fra dataobjektet. Alle tre kolonnene i `ON` må være med.

```sql
WITH base_query AS (
  SELECT
    e.event_id,
    DATE_TRUNC(DATE(e.created_at, 'Europe/Oslo'), MONTH) AS maned,
    (SELECT string_value FROM UNNEST(ed.event_parameters) WHERE data_key = '<nøkkel>') AS verdi
  FROM `team-researchops-prod-01d6.umami_views.event` e
  LEFT JOIN `team-researchops-prod-01d6.umami_views.event_data` ed
    ON e.event_id = ed.website_event_id
    AND e.website_id = ed.website_id
    AND e.created_at = ed.created_at
  WHERE e.website_id = '<NETTSTEDS-ID>'
    [[AND {{created_at}}]]
    AND e.event_name = '<hendelse>'
)

SELECT
  maned,
  COALESCE(NULLIF(TRIM(verdi), ''), 'Ukjent') AS verdi,
  COUNT(*) AS antall
FROM base_query
GROUP BY maned, verdi
ORDER BY maned ASC, antall DESC
```

For et stolpediagram uten tidsakse fjerner du `maned` fra `SELECT` og `GROUP BY`.

### Løpende sum

```sql
WITH per_uke AS (
  SELECT
    DATE_TRUNC(DATE(created_at, 'Europe/Oslo'), WEEK(MONDAY)) AS uke,
    COUNT(*) AS antall
  FROM `team-researchops-prod-01d6.umami_views.event`
  WHERE website_id = '<NETTSTEDS-ID>'
    [[AND {{created_at}}]]
    AND event_name IN ('<hendelse>')
  GROUP BY uke
)

SELECT
  uke,
  antall,
  SUM(antall) OVER (ORDER BY uke ASC) AS akkumulert
FROM per_uke
ORDER BY uke ASC
```

Summen starter på 0 i begynnelsen av den valgte perioden.

### Total i tillegg til seriene

Legg til en ekstra serie med `UNION ALL`, slik at grafen viser summen som egen linje.

```sql
SELECT dato, event_name, COUNT(*) AS antall FROM base_query GROUP BY dato, event_name
UNION ALL
SELECT dato, 'Alle' AS event_name, COUNT(*) AS antall FROM base_query GROUP BY dato
ORDER BY dato ASC
```

### Fast periode

```sql
-- Inneværende uke eller måned
AND DATE(e.created_at, 'Europe/Oslo') >= DATE_TRUNC(CURRENT_DATE('Europe/Oslo'), WEEK(MONDAY))
AND DATE(e.created_at, 'Europe/Oslo') >= DATE_TRUNC(CURRENT_DATE('Europe/Oslo'), MONTH)

-- Rullerende 7 eller 30 dager
AND DATE(e.created_at, 'Europe/Oslo') >= DATE_SUB(CURRENT_DATE('Europe/Oslo'), INTERVAL 7 DAY)
```

Si fra til brukeren om valget. Inneværende periode er nesten tom mandag morgen og den 1. i måneden.

### Normalisere rotete verdier

Når fritekstverdier skal samles i grupper, bruk `LOWER` og `REGEXP_EXTRACT_ALL` og ikke en lang `CASE`:

```sql
ARRAY(
  SELECT DISTINCT gruppe
  FROM UNNEST(REGEXP_EXTRACT_ALL(LOWER(verdi), r'(<mønster 1>|<mønster 2>)')) AS gruppe
) AS grupper
```

Deretter `FROM base, UNNEST(grupper) AS gruppe`. Verdier uten treff faller bort av seg selv, og rader med flere verdier telles én gang per gruppe. Si til brukeren at summen da kan bli høyere enn antall hendelser.

Be brukeren kjøre `SELECT DISTINCT <kolonne>` mot prod før du skriver mønsteret. Verdiene i prod avviker nesten alltid fra det koden får deg til å tro.

### Oversette koder til lesbare navn

Hent navnene fra koden, for eksempel en liste over hurtigtaster eller faner. Ta med en `ELSE` som viser rå verdi, slik at nye koder ikke forsvinner:

```sql
CASE LOWER(TRIM(verdi))
  WHEN 'alt+1' THEN 'Alt + 1: <beskrivelse>'
  ELSE COALESCE(NULLIF(TRIM(verdi), ''), 'Ukjent')
END AS navn
```

### Skjermstørrelse etter Aksel-breakpoint

```sql
CASE
  WHEN bredde IS NULL THEN 'Ukjent'
  WHEN bredde >= 1440 THEN '2xl (≥ 1440px)'
  WHEN bredde >= 1280 THEN 'xl (1280–1439px)'
  WHEN bredde >= 1024 THEN 'lg (1024–1279px)'
  WHEN bredde >= 768  THEN 'md (768–1023px)'
  WHEN bredde >= 480  THEN 'sm (480–767px)'
  ELSE 'xs (< 480px)'
END
```

Hent `bredde` med `SAFE_CAST(SPLIT(screen, 'x')[SAFE_OFFSET(0)] AS INT64)` fra `session.screen`. Sjekk grensene mot `@navikt/ds-tokens` i appen.

`screen` er oppløsningen til hele skjermen, ikke vinduet. I interne apper er tallet i tillegg skjevt, fordi hver sammenslåtte økt bare har én skjerm.

## 4. Fallgruver

Sjekk disse før du leverer en spørring:

- **Tidssone.** Bruk alltid `DATE(created_at, 'Europe/Oslo')`. Uten den havner hendelser mellom midnatt og kl. 01–02 på feil dag, uke eller måned.
- **Datoakse.** Bruk `DATE(...)` eller `DATE_TRUNC(...)` og ikke `FORMAT_TIMESTAMP`. Tekst gir en dårlig tidsakse i Metabase.
- **Store og små bokstaver.** Sammenlign med `LOWER(...)`. En reserveverdi som `"Ukjent"` kan være lagret som `"ukjent"`.
- **Hendelser som bare sendes ved endring.** Faner, filtre og tidsvinduer sendes ofte bare når brukeren bytter, ikke når standardvalget vises. Grafen viser da bytter og ikke bruk. Si det til brukeren.
- **Manglende sporing.** Sjekk at alle måter å gjøre handlingen på sender hendelsen, for eksempel lenkeklikk, klikk på raden og tastatur. Hvis ikke blir tallet for lavt.
- **Flere tallkolonner i Metabase.** Metabase kan tolke en tallkolonne som gruppering. Grafen får da serier som heter «5», «22» og så videre. Returner én tallkolonne, eller be brukeren sette gruppering og verdier i grafinnstillingene.
- **Valgfrie filtre.** Et obligatorisk `{{url_sti}}`-filter gjør at grafen bare viser én side. Det er sjelden meningen i en graf som skal sammenligne sider.
- **Sidevisninger i SPA-er.** Omdirigeringer og nye innlastinger telles som egne visninger. En side med uvanlig mange visninger per besøk bør sjekkes før tallet brukes.

## 5. Når du leverer

- Gi hele spørringen klar til å lime inn, ikke bare endringen.
- Vis nettsteds-ID-en og hvor du fant den.
- Si hvilke antakelser du ikke har sjekket mot prod, for eksempel verdier, datanøkler eller om et filter virker i Innblikk.
- Si hvilken visning grafen passer til: linjediagram, stolpediagram eller talltavle. Si også hva som skal være x-akse, verdi og serie.

## Personvern

- Grupper aldri på felt som kan inneholde identer, navn eller fritekst.
- Foreslår du nye hendelser, bruk faste verdier og intervaller. Ikke bruk eksakte tall, ID-er eller fritekst. Se `analytics-taxonomy`.
- Små grupper kan peke ut personer, for eksempel en enhet med to ansatte. Ta det opp når du lager grafer per enhet.

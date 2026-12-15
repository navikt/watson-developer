---
applyTo: "**"
---

# Spørsmål til brukeren

Gjelder hver gang du trenger svar fra brukeren: intervjuer, avklaringer og valg
mellom alternativer. Mange spørsmål i én tekstblokk er slitsomt å svare på, og
svaret på ett spørsmål endrer ofte hva du bør spørre om etterpå.

## Bruk spørreverktøyet

Har klienten et verktøy for spørsmål, bruk det i stedet for å skrive
spørsmålene som tekst i svaret:

- OpenCode: `question`
- Copilot CLI: `ask_user`

Regler for verktøyet:

- Ett spørsmål per kall. Vent på svaret før du velger neste spørsmål.
- Gi 2–4 svaralternativer når svarene lar seg forutse. Klienten legger selv
  til et fritekstfelt, så du trenger ikke et «Annet»-alternativ.
- Sett alternativet du anbefaler først, og merk det med «(Anbefalt)».
- Hold etiketten kort (1–5 ord). Legg forklaringen i beskrivelsen.
- Bruk flervalg bare når flere svar kan gjelde samtidig.
- Er spørsmålet åpent (for eksempel «beskriv problemet»), still det uten
  alternativer, men fortsatt ett om gangen.

## Spør mindre

- Finn svaret selv først. Les koden, Nais-manifestet, Aha!-saken eller
  dokumentasjonen før du spør.
- Har du et sannsynlig svar, foreslå det som anbefalt alternativ. Det er
  raskere å bekrefte enn å skrive.
- Spør bare om det som endrer det du skal gjøre. Hopp over resten og si kort
  hva du antok.
- Maks 5–6 spørsmål i én runde. Trenger du flere, oppsummer det du vet og
  spør om brukeren vil fortsette.

## Uten spørreverktøy

Mangler verktøyet, eller kjører du ikke-interaktivt, avslutt svaret med maks
tre nummererte spørsmål. Gi hvert spørsmål svaralternativer merket a, b, c,
slik at brukeren kan svare «1a, 2c».

## Eksempel

Dårlig, i ett tekstsvar:

> 1. Hvem skal kalle tjenesten? 2. Behandler dere persondata? 3. Hva skjer
> når en avhengighet er nede? 4. ...

Bra, ett kall til spørreverktøyet:

- Overskrift: «Tilgang»
- Spørsmål: «Hvem skal kalle det nye endepunktet?»
- Alternativer:
  - «Saksbehandlere (Anbefalt)»: Entra ID via Wonderwall, som resten av Watson
  - «Andre Nav-tjenester»: Entra ID client credentials eller OBO
  - «Begge»: krever to sett med tilgangsregler

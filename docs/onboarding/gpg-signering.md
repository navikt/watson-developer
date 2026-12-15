# GPG-signering av commits

Signerte commits vises som «Verified» på GitHub. `bootstrap.sh` setter opp signeringen med `scripts/setup-git-signing.sh`. Skriptet importerer ikke nøkler, så du må legge inn nøkkelen selv først.

## Legg inn nøkkelen

Kjør dette i en vanlig terminal, ikke inne i cplt-sandboxen:

```bash
brew install gnupg pinentry-mac
gpg --import /sti/til/privat-nokkel.asc
gpg --list-secret-keys --keyid-format=long
gpg --edit-key <ID>        # trust → 5 → y → quit
gpg --armor --export <ID> | pbcopy
```

Lim inn den offentlige nøkkelen på GitHub under **Settings → SSH and GPG keys → New GPG key**. Slett `.asc`-filen etter importen, og legg den aldri i et repo.

E-postadressen i nøkkelen må være lik `git config user.email` og verifisert på GitHub-kontoen din.

## Sett opp signeringen

```bash
./scripts/setup-git-signing.sh
```

Skriptet:

- installerer `gnupg` og `pinentry-mac`
- setter `user.signingkey`, `commit.gpgsign`, `tag.gpgsign` og `gpg.program` i global git-config, uten å overskrive verdier du har satt selv
- velger `pinentry-mac` i `~/.gnupg/gpg-agent.conf` og cacher passfrasen i én time (maks åtte)
- tester signeringen, slik at pinentry-vinduet dukker opp første gang

Lagrer du passfrasen i Nøkkelring, kan alle prosesser som kjører som deg signere uten å spørre, også KI-agenter.

`./scripts/doctor.sh` sjekker at signeringen virker. Vil du skru den av: `git config --global commit.gpgsign false`.

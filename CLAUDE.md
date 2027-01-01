## Agent skills

### Issue tracker

Spec e ticket sono issue di GitHub su `qhamza/cassetto`, gestite con `gh api` (REST). See `docs/agents/issue-tracker.md`.

### Triage labels

Etichette predefinite, una per ruolo. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `CONTEXT.md` e `docs/adr/` nella radice. See `docs/agents/domain.md`.

## Build

L'app si compila solo su GitHub Actions: qui non ci sono né Swift né Xcode. Il repository è pubblico e le build sono gratuite, ma durano 15-20 minuti e i Mac possono farsi attendere: raggruppa i push. Un job `cancelled` con l'avviso "not acquired by Runner" non è mai partito: rilancialo.

- **Log**: `gh api repos/qhamza/cassetto/actions/jobs/<job-id>/logs`
- **IPA e screenshot**: ogni build riuscita su `main` li pubblica nella Release `ultima-build`. Trova gli id con `gh api repos/qhamza/cassetto/releases/tags/ultima-build --jq '.name, (.assets[] | "\(.id) \(.name)")'` e scarica con `gh api -H 'Accept: application/octet-stream' repos/qhamza/cassetto/releases/assets/<id> > <file>`. Controlla che il numero di build sia quello atteso.
- **Test**: le regole si provano in `CassettoTests`, passando solo dall'Archivio. `CassettoUITests` prova nel simulatore i percorsi principali di ogni ticket, al posto della prova a mano sull'iPhone. Alla persona chiedi solo ciò che il simulatore non può verificare (fotocamera, Face ID vero, notifiche ad app chiusa, firma), raggruppando più ticket in una sola installazione.
- Gli artifact delle Actions non sono scaricabili dalle sessioni cloud.

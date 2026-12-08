# Dream Atlas

- Prima di intervenire, leggere `PLAN.md`, `README.md`, `MAP.md` e `SECURITY_MODEL.md`. Controllare il worktree e preservare le modifiche dell’utente.
- Usare le skill locali `avvio-progetto`, `documentazione-progetto`, `autorizzazioni-progetto` e `github-home` secondo l’incarico. Lo sviluppo è nativo macOS. Mantenere separati interfaccia, dominio, persistenza, grafi, esportazione e integrazioni.
- Eseguire le milestone autorizzate in ordine. Usare un branch `milestone/<numero>-<slug>` dalla base verificata. Verificare identità autore noreply e account GitHub personale previsto dalle preferenze HOME locali prima delle operazioni Git e GitHub.
- Congelare ogni milestone sul commit locale e presentare hash, diff da `main`, test e limiti. Attendere l’approvazione esplicita sul commit prima di pubblicare, integrare, creare tag o rimuovere branch. Ogni modifica al commit richiede un nuovo controllo. Rispettare la checklist di `PLAN.md`.
- Usare fixture sintetiche e archivi isolati nei test. Richiedere consenso esplicito per invii a provider remoti, pubblicazione e cancellazioni. Tenere testi, immagini e segreti personali fuori dai repository e dagli output di test.
- Mantenere manuali IT/EN allineati. Aggiornare `SECURITY_MODEL.md` e `MAP.md` con le modifiche pertinenti. Usare `VERSION` come sorgente del numero di versione del bundle.
- La CI in `.github/workflows/ci.yml` usa il runner GA `xcode-27` e seleziona Xcode 27.2. Parte su push a `main`, su `pull_request` verso `main` e su `workflow_dispatch`. Le modifiche solo a `**/*.md` e `docs/**` non la avviano. Non aggiungere `schedule`. Questa configurazione non cambia `VERSION` e non richiede una release.

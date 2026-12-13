# Quality gate e regole di verifica

1. **Nessun test dichiarato superato senza esecuzione reale.** Riporta comando, esito e limiti. Gli spike (S0–S10) hanno esito «Non eseguito» finché non esiste `docs/spikes/Sx-nome.md`.
2. **Gate** (G0…G9, `docs/DEVELOPMENT_ROADMAP.md` §14): non iniziare contenuto di una regione prima del gate precedente; non iniziare le cinque regioni prima di aver validato la vertical slice.
3. **Documenti e progetto**: dopo ogni modifica ai documenti esegui `python3 tools/check_docs.py` (0 errori richiesti); dopo ogni modifica a `game/` esegui `python3 tools/check_game.py` (0 controlli falliti). Ogni decisione cambia prima `docs/OPEN_QUESTIONS.md`.
4. **Revisione**: le modifiche a determinismo, generazione, salvataggi, validatore e contenuti narrativi richiedono revisione indipendente (`qa-reviewer`) prima del commit.
5. **Slot narrativi**: nessuna modifica può assegnare un valore a N-01…N-15; ogni contenuto narrativo passa il test di compatibilità.
6. **Anti-gestionale**: respingere timer di produzione, manutenzione, valute/XP, quarti parametri di sopravvivenza, combattimento obbligatorio (`docs/GDD.md` §12).
7. **Prima di ogni commit**: diff controllato, solo i file previsti, nessun segreto, messaggio che descrive il perché. Push solo con approvazione del proprietario.
8. **Stime e rischi**: dichiara i rischi «aperti» finché non sono misurati; le stime sono in sessioni di lavoro (I-06) e si ricalibrano ai gate.

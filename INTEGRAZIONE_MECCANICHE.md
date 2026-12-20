# Integrazione meccaniche Match-3

Per la guida completa destinata a Claude, leggere [`CLAUDE_INTEGRATION_GUIDE.md`](CLAUDE_INTEGRATION_GUIDE.md) nella root del progetto. Include architettura, flusso runtime, catalogo, contratti JSON, ostacoli legacy, estensione delle meccaniche, generatore procedurale, test e limiti noti.

La documentazione tecnica specifica del runtime è in `documentation/MATCH3_MECHANICS_RUNTIME.md`; la guida del generatore è in `documentation/level_generation/AUTONOMOUS_GENERATOR.md`.

Il catalogo contiene 85 definizioni JSON (80 elementi di catalogo e 5 helper runtime). Consultare `fidelity_status` e `fidelity_notes` di ogni definizione: il supporto al contratto generico non equivale a una riproduzione fedele di ogni sequenza originale.

**Verifica:** il progetto deve essere aperto con Godot 4.x; eseguire `godot --headless --editor --quit` e `godot --headless -s tests/run_all.gd`. In questa consegna tali verifiche Godot non sono state eseguite.

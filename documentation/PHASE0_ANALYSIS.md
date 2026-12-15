# Analisi FASE 0: conflitti e decisioni da confermare
1. SQLite: Godot non lo include; serve plugin GDExtension (godot-sqlite), da verificare per iOS. Decisione proposta: backend dietro interfaccia.
2. Criceto Dorato: "10 vittorie complessive" vs "persa dopo una sconfitta" e' ambiguo. Proposta: 10 vittorie totali sbloccano l'idoneita'; lo stato dorato e' temporaneo, si perde alla sconfitta e si riottiene con nuove vittorie (soglia in config).
3. Grafica "3D cartoon commerciale": non producibile da AI nel codice. Fino alla FASE 9 asset 2D/segnaposto grafici dichiarati; la logica non ne dipende.
4. Adaptive RNG vs livello identico per tutti: identico solo stato iniziale; i refill possono differire per giocatore (coerente con la spec).
5. Password debug in chiaro nel client e' debole: salvato solo l'hash, strumenti esclusi dalla build release.
6. 10.000 simulazioni per gruppo: da eseguire headless su PC, non su telefono; ora non eseguite.
7. Build iOS richiede macOS/Xcode; test su Android e iOS non verificabili in questo ambiente.
8. Forme 4 in linea (razzo) e 5 in linea vanno distinte dal rilevamento L/T: priorita' di forma definita in config in FASE 3.

## Decisioni confermate
- Criceto Dorato: 10 vittorie totali = idoneita'; stato temporaneo, perso alla sconfitta.
- Solo Android per ora (SQLite via plugin Android). iOS rimandato.
- Grafica: 2D con aspetto 3D (sprite pre-renderizzati/ombreggiati).

# Build e test con GitHub Actions
Il workflow `.github/workflows/build.yml` (a ogni push su `main` o a mano da "Actions > Run workflow"):
1. installa Godot 4.3 + template di export + Android SDK;
2. esegue i test (`tests/run_all.gd`) e ne mostra l'esito nel riepilogo del job;
3. esporta l'APK di debug (preset "Android Debug", con gli strumenti di sviluppo) e lo salva come artifact "criceti-match".
Il preset "Android Release" (senza strumenti dev) serve per la pubblicazione e richiede una tua chiave di firma.
Se un passo fallisce, il log (test-log.txt, build-log.txt) e' nell'artifact: incollalo per far correggere il codice.

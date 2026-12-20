# Criceti Match
Match-3 originale a tema criceti. Godot 4.3+, GDScript, Android 10+, gioco offline. Stato reale: `PROJECT_STATUS.md`.

## Provare il progetto (PC)
1. `godot --headless --import` (una volta: registra le classi e importa audio/icona)
2. Test: `godot --headless -s tests/run_all.gd`  (codice di uscita 1 se qualcosa fallisce)
3. Gioco: aprire il progetto in Godot e premere Play (scena `scenes/main.tscn`).
4. Bilanciamento: `godot --headless -s scripts/simulation/batch_runner.gd -- --games 10000 --levels 20`

## Build con GitHub (senza PC)
Vedi `documentation/BUILD_GITHUB.md`: test e APK di debug si generano su GitHub Actions.

## Android
- Servono: export templates Godot, JDK 17, Android SDK; impostare in `export_presets.cfg` `package/unique_name` e il keystore di firma.
- Il preset esclude strumenti di sviluppo, test e documentazione dalla build.
- Salvataggio: SQLite se il plugin godot-sqlite e' installato (cartella `addons/`), altrimenti JSON.
- Acquisti: modalita' MOCK solo in sviluppo; in release serve un provider reale (Google Play Billing) non ancora implementato.

## Mappa del codice
`ARCHITECTURE.md` (struttura), `documentation/INTERFACES.md` (API), `documentation/ECONOMY.md`, `OBSTACLES.md`, `MATCH3_MECHANICS_RUNTIME.md`, `UI.md`.

## Generatore automatico dei livelli

Il progetto include una pipeline modulare per generare geometrie parametriche, regioni sbloccabili, ostacoli data-driven e classi di difficolta' (`normal`, `hard`, `very_hard`, `super_hard`). La generazione di cataloghi e l'ottimizzazione tramite simulazioni sono processi offline.

Documentazione: `documentation/level_generation/AUTONOMOUS_GENERATOR.md`.

Esempio per generare 10.000 livelli:

```sh
godot --headless -s scripts/levels/catalog_builder.gd -- --from 1 --count 10000 --out user://level_catalog.json
```

## Catalogo meccaniche Match-3

Il motore include 85 definizioni JSON (80 elementi di catalogo più cinque helper runtime: `pool_ball`, `toast`, `can`, `kitten`, `hat`), con interazioni, HP/strati, blocchi distinti, propagazione, generatori, obiettivi e oggetti mobili. Ogni definizione riporta anche il proprio livello di fedeltà e le semplificazioni note. Vedi `documentation/MATCH3_MECHANICS_RUNTIME.md`.

## Guida per Claude

Prima di modificare o integrare il motore, leggere [`CLAUDE_INTEGRATION_GUIDE.md`](CLAUDE_INTEGRATION_GUIDE.md): descrive architettura, flussi runtime, ostacoli/meccaniche, generatore procedurale, contratti di estensione, test e limiti noti.

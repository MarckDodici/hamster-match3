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
`ARCHITECTURE.md` (struttura), `documentation/INTERFACES.md` (API), `documentation/ECONOMY.md`, `OBSTACLES.md`, `UI.md`.

# TODO (stato reale)
1. ESEGUIRE I TEST (mai eseguiti) e correggere gli errori; provare il gioco in Godot.
2. Calibrare difficolta' con `batch_runner` (parametri level_gen.json e soglie simulation.json sono stime).
3. Verificare SqliteSaveBackend con il plugin godot-sqlite (non verificato); valutare tabelle strutturate se servono query.
4. Implementare Google Play Billing (provider reale) e disattivare MOCK nelle build pubbliche.
5. Asset grafici definitivi (sostituire tile_view.gd), musica, icona definitiva, informativa privacy.
6. Impostare package name, firma e versione in export_presets.cfg; test su dispositivi Android reali.
7. iOS (rimandato): StoreKit, export, test su macOS.
0. GitHub Actions: primo avvio da verificare (workflow non provato); vedere documentation/BUILD_GITHUB.md.

## Autonomous level generator — verification/calibration remaining
- [ ] Run `godot --headless --editor --quit` to import/register all new global classes.
- [ ] Run `godot --headless -s tests/run_all.gd` and fix runtime/parser issues.
- [ ] Run 100–500 games per representative level/class; tune difficulty targets and geometry weights.
- [ ] Verify area-unlock animations/UI on device; `BoardView` currently syncs after the event sequence.
- [ ] Registrare e testare gli handler runtime per ogni nuovo ostacolo prima di marcarlo `runtime_supported: true`.
- [ ] Eseguire e verificare in Godot stack multipli, portali, gravità orizzontale e sblocchi concatenati; il codice è stato aggiunto ma non ancora testato nel runtime Godot.
- [ ] Generate and inspect a 10,000-level catalog; check uniqueness, repeated patterns, solvability and performance.
- [ ] Compare bot estimates with real-player telemetry before treating win-rate bands as production difficulty guarantees.


## Homescapes-inspired mechanics runtime — verification remaining
- [ ] Import project in Godot 4.3 and fix all parser/class registration errors.
- [ ] Run `godot --headless -s tests/run_all.gd` and resolve failures.
- [ ] Run interaction tests for every `runtime_supported` definition: match, adjacent match, power-up, HP, state, stacking, refill and cascade behavior.
- [ ] Review each JSON `fidelity_notes` and implement/verify the exact special behavior required by the game design.
- [ ] Add visual assets/animations for each mechanic; current TileView uses generic procedural placeholders.
- [ ] Test donut exits, portals, all gravity directions, propagation, generators and dynamic objectives in real gameplay.
- [ ] Run 1,000-level and 10,000-level generation batches, then compare simulation results with actual player data.
- [ ] Verify Android performance and memory usage with stacked mechanics and long cascades.

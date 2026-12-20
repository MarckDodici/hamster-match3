# Changelog
- FASE 0: struttura cartelle, config iniziali, documentazione.
- FASE 1: motore base (griglia, match, gravita', refill, cascate, obiettivi colore, vittoria/sconfitta) e test. Non ancora eseguiti.
- FASE 2: griglie irregolari (BoardLayout, shapes.json), gravita' per segmenti, ShuffleManager integrato nell'engine. Test non eseguiti.
- FASE 3: power-up, criceti speciali/dorati, combo, catene, scambi speciali. Test non eseguiti.
- FASE 4: generatore deterministico di livelli, seed separati, difficolta' da config. Test non eseguiti.
- FASE 5: Adaptive RNG + ostacoli (cassa, cassa colorata, gabbia, tappeto) con obiettivi e generazione livelli. Test non eseguiti.
- FASE 6: SimulationEngine, LevelValidator, batch_runner. Nessuna simulazione eseguita.
- FASE 7: ricompense, progressione, gadget, profilo, salvataggio (JSON provvisorio), LevelSession. Test non eseguiti.
- FASE 8: economia (monete, vite, giornaliere, pass, offerte), acquisti con provider MOCK e registro transazioni. Test non eseguiti.
- FASE 9: UI completa (13 schermate), BoardView animata, grafica procedurale provvisoria, audio sintetizzato, strumenti dev. Mai eseguita.
- FASE 10: preset Android, icona, SqliteSaveBackend + factory, README/TODO aggiornati. Nulla verificato.
- Correzioni dopo il primo giro su GitHub Actions: test backup, ETC2/ASTC per Android, nome pacchetto, diagnostica workflow.
- UI v2: tema caramella, icone, sfondo animato, mappa a sentiero, stelle, griglia centrata con cornice, schermate rifatte.

## 2026-12-18 — Autonomous level generation foundation
- Added deterministic parametric geometry generation (6x6–10x10, configurable).
- Added data-driven obstacle definitions and registry with unlock levels, difficulty weights, movement/gravity behavior metadata and compatibility.
- Added spatial/obstacle/difficulty/progression analyzers and structural validators.
- Added locked-region state to BoardState and crate-goal-triggered area unlocking in GameEngine.
- Added deterministic candidate generation, optional simulation-based optimization, Wilson 95% win-rate intervals and 10k catalog export tool.
- Added intelligence regression tests and generator documentation. Godot runtime tests still need to be executed in Godot 4.3.


## 2026-12-18 — Homescapes-inspired mechanics runtime
- Added a data-driven catalog of 85 mechanic definitions (80 source elements plus five helpers: `pool_ball`, `toast`, `can`, `kitten`, `hat`) with staged unlocks, categories, interaction events, HP/state, movement/propagation/generator metadata and explicit implementation status.
- Added `MechanicDefinitionRegistry`, `MechanicRuntime`, `PropagationSystem`, `GeneratorSystem` and `ObjectiveManager`.
- Added per-cell mechanic instances to `BoardState`, including independent HP/state, cloning, stacking, blocking, swap-lock and gravity-lock semantics.
- Integrated match-cell, adjacent-match, color-match, power-up and cell-freed interactions into `GameEngine`.
- Added generic charge/progress/move/generator behaviors, on-destroy spread effects, deterministic expansion, turn ticks and custom mechanic handlers.
- Added mobile donut objectives that follow cardinal gravity and are collected at configured `LevelDef.goal_exits`.
- Added optional low-frequency mechanic generation to `level_gen.json`, level validation and UI labels/events.
- Added tests for catalog loading, mechanic damage, charge/progress, color matching, propagation determinism, objective accounting, cobweb gravity, donut exits and GameEngine integration.
- All catalog entries have a generic runtime contract; `fidelity_status`/`fidelity_notes` identify simplified rules that are not yet a one-to-one recreation of Homescapes.
- Godot parser/tests/simulations/Android build could not be run in this environment; verification remains required in Godot 4.3.

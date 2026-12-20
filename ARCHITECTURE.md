# Architettura
## Principi
Logica pura in `RefCounted` senza Node/scene (testabile headless e simulabile). UI legge lo stato e riceve eventi; non decide mai regole.
## Livelli (dipendenze solo verso il basso)
1. UI/scenes -> 2. GameEngine (orchestratore) -> 3. board, matches, gravity, refill, shuffle, powerups, gadgets -> 4. adaptive_rng, levels, difficulty -> 5. save/config (IO)
Player/rewards/economy/purchases dipendono da save e da eventi dell'engine, mai dal board.
## Dati chiave
- `BoardState`: griglia con maschera celle attive (`active[x,y]`), tessera, ostacolo per cella. Tutte le regole usano la maschera.
- `Move` / `ActionLog`: ogni azione e' registrata; con i seed rende la partita riproducibile.
- Eventi engine (`MatchEvent`, `CascadeStep`, `ObjectiveProgress`): separano effetto logico da rappresentazione grafica.
## Seed
LevelSeed (struttura, immutabile) | PlayerSeed | AdaptiveSeed | ShuffleSeed. Stream indipendenti derivati da seed base + id livello + tentativo.
## Persistenza
SQLite via plugin GDExtension (godot-sqlite), dietro interfaccia `SaveBackend` con migrazioni numerate. Cloud futuro = altro backend.
## Acquisti
`PurchaseProvider` (interfaccia): MockProvider ora; GooglePlay/StoreKit dopo. Catalogo da JSON; ledger transazioni con chiave di idempotenza.
## Debug
Solo build dev, password verificata via hash, strumenti esclusi dall'export release (feature tag `release`).
## Test
Un file di test per modulo in `tests/`, eseguiti headless: `godot --headless -s tests/run_all.gd`.

## Autonomous level generation (2026-12-18)

The `scripts/level_generation/` package adds a data-driven generation pipeline around the existing `LevelGenerator`, `SimulationEngine`, and `LevelValidator` contracts. See `documentation/level_generation/AUTONOMOUS_GENERATOR.md` for the pipeline, obstacle authoring contract, offline commands, and known limitations.

- Geometry: `ShapeGenerator`, `RegionGenerator`, `ConnectionGenerator`.
- Intelligence: `SpatialAnalyzer`, `ObstacleAnalyzer`, `DifficultyAnalyzer`, `ProgressionAnalyzer`.
- Obstacle data: `ObstacleRegistry`, `ObstacleCompatibility`, `ObstacleScoring`.
- Optimization: `LevelOptimizer`, `DifficultyOptimizer`, `GeometryOptimizer`, `LevelRepair`.
- Runtime unlock: `BoardState.unlocked` and `GameEngine` area unlock triggers.
- Offline catalog: `scripts/levels/catalog_builder.gd` and runtime reader `LevelCatalog`.

The runtime now supports independent obstacle layers and `BoardState.mechanic_instances`. `MechanicDefinitionRegistry` loads the Homescapes-inspired JSON catalog; `MechanicRuntime`, `PropagationSystem`, `GeneratorSystem` and `ObjectiveManager` resolve generic interactions without coupling presentation to gameplay. Gravity supports four cardinal directions, portals, donut exits and gravity-driven feathers. The mechanics runtime also supports target-seeking objects, conditional parrot movement, color-sensitive interactions, timed states, gramophone tile notes and generator-produced pool balls. Custom mechanics can register a handler through `GameEngine.register_mechanic_handler()`.

The catalog contains 85 definitions (80 source elements plus five runtime helpers: `pool_ball`, `toast`, `can`, `kitten`, `hat). All definitions are accepted by the generic runtime. Each JSON also carries `fidelity_status` and `fidelity_notes`: a usable generic interaction contract does not imply exact one-to-one Homescapes behavior. See `documentation/MATCH3_MECHANICS_RUNTIME.md` for implemented contracts and simplified mechanics.

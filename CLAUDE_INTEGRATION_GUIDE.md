# GUIDA MASTER PER CLAUDE — HAMSTER MATCH-3 ENGINE

> **Leggere questo file prima di modificare il progetto.** È la mappa d'integrazione del repository consegnato. Il codice è la fonte di verità: se una descrizione qui sotto e il codice divergono, verificare il codice e aggiornare questa guida. Non ricostruire il progetto da zero.

## 1. Che cos'è questo progetto

Progetto di gioco Match-3 originale per Godot 4.x (configurazione del progetto orientata a Godot 4.3), con motore separato dalla UI, livelli deterministici, generazione procedurale, ostacoli stratificabili, catalogo data-driven di meccaniche, obiettivi, power-up, gravità/portali, simulazione e sistemi di progressione/economia/salvataggio.

È ispirato al genere e alle famiglie di meccaniche dei puzzle Match-3. Non è una replica certificata di Homescapes: nomi e definizioni del catalogo sono riferimenti funzionali; `fidelity_status` e `fidelity_notes` descrivono le semplificazioni ancora presenti. Non copiare asset, marchi o contenuti proprietari.

## 2. Regole fondamentali per lavorare sul repository

1. **Non riscrivere il motore da zero.** Prima tracciare il flusso esistente e individuare il punto d'estensione minimo.
2. **Preservare la modularità.** Regole gameplay in classi logiche (`RefCounted`) e sistemi dedicati; UI in `scripts/ui/`; dati configurabili in JSON.
3. **Non mettere regole gameplay nella UI.** `BoardView`/`TileView` rappresentano lo stato e gli eventi, non decidono danni, match, gravità o obiettivi.
4. **Non introdurre dipendenze circolari.** Seguire la direzione indicata in `ARCHITECTURE.md`: UI → GameEngine → sistemi di gioco → livelli/configurazione/persistenza.
5. **Non usare ID numerici runtime come identificatori persistenti.** Usare gli ID stringa delle definizioni.
6. **Ogni nuova meccanica deve avere test.** Aggiungere test unitari del modello e almeno un test d'integrazione nel GameEngine; aggiornare i test di generazione/simulazione se la meccanica può comparire nei livelli procedurali.
7. **Non dichiarare test superati senza averli eseguiti.** Registrare esattamente comando, versione Godot, risultato e limiti.
8. **Non marcare `runtime_supported: true` solo perché il JSON viene caricato.** Deve esistere un comportamento realmente gestito e coperto da test.
9. Prima di cambiare uno schema JSON, cercare tutti i consumer e mantenere compatibilità con i livelli già serializzati, oppure documentare una migrazione.
10. Modifiche piccole, verificabili e coerenti. Evitare refactor ampi non richiesti.

## 3. Mappa del repository

### Root e documentazione

- `project.godot`: configurazione principale Godot.
- `README.md`: introduzione e avvio.
- `ARCHITECTURE.md`: principi, direzione delle dipendenze, seed, persistenza e test.
- `PROJECT_STATUS.md`: diario delle fasi e stato dichiarato; contiene anche annotazioni storiche superate. Le sezioni più recenti descrivono le estensioni, ma tutte le verifiche Godot restano da eseguire.
- `TODO.md`: attività aperte.
- `CHANGELOG.md`: riepilogo modifiche.
- `CLAUDE_INTEGRATION_GUIDE.md`: questa guida operativa.
- `documentation/MATCH3_MECHANICS_RUNTIME.md`: contratto del runtime delle meccaniche.
- `documentation/OBSTACLES.md`: ostacoli legacy e nuovo modello.
- `documentation/level_generation/AUTONOMOUS_GENERATOR.md`: generatore, ottimizzazione, catalogo offline e limiti.
- `documentation/BUILD_GITHUB.md`, `UI.md`, `ECONOMY.md`, `INTERFACES.md`: build e sottosistemi.

### Codice gameplay

- `scripts/board/`: `BoardState`, layout e tipi ostacolo. È il modello canonico della griglia.
- `scripts/engine/`: `GameEngine` orchestratore, `LevelSession`, caricamento configurazioni.
- `scripts/matches/`: rilevamento combinazioni e regole di scambio.
- `scripts/powerups/`: generazione, espansione e combinazioni dei potenziamenti.
- `scripts/gravity/`: caduta, direzioni cardinali e rete di portali.
- `scripts/refill/`: refill e sorgenti di tessere.
- `scripts/shuffle/`: shuffle deterministico quando il board non è giocabile.
- `scripts/mechanics/`: registry, runtime, propagazione, generatori e obiettivi per le meccaniche data-driven.
- `scripts/levels/`: `LevelDef`, `LevelGenerator`, seed, catalogo e builder offline.
- `scripts/level_generation/`: pipeline autonoma di geometria, analisi, compatibilità, scoring, ottimizzazione, riparazione e validazione spaziale/equità.
- `scripts/validation/`: validazione dei livelli.
- `scripts/simulation/`: simulazione senza UI e batch.
- `scripts/adaptive_rng/`: stream RNG e assist adattivo.
- `scripts/difficulty/`: gestione difficoltà.
- `scripts/save/`: backend e manager di salvataggio.
- `scripts/player/`, `rewards/`, `economy/`, `purchases/`, `gadgets/`: progressione e sistemi meta-game.
- `scripts/ui/` e `scenes/`: presentazione, schermate e scena principale.

### Dati e risorse

- `resources/configuration/*.json`: regole, difficoltà, economia, RNG, power-up, progressione, simulazione e UI.
- `resources/levels/shapes.json`: forme e configurazioni di geometria.
- `resources/mechanics/definitions/*.json`: catalogo meccaniche (85 file in questa versione).
- `resources/obstacles/definitions/*.json`: definizioni usate dal registry ostacoli del generatore.
- `resources/audio/`: effetti audio.
- `tests/`: test per i principali sottosistemi.

## 4. Flusso runtime della partita

1. L'applicazione crea/carica un `LevelDef` e costruisce un `BoardState` tramite `LevelGenerator.build_board()` o il percorso di caricamento previsto.
2. `GameEngine.setup(board, source, moves, goals, shuffle_seed, golden, area_unlocks)` inizializza il motore e i sistemi collegati.
3. Il giocatore invoca `GameEngine.try_swap(a, b)`. Le regole di scambio validano celle e condizioni.
4. `MatchDetector` individua i gruppi; `PowerUpManager` determina spawn e catene.
5. Il motore applica rimozioni, danni agli ostacoli e interazioni tramite `MechanicRuntime`.
6. `ObjectiveManager` aggiorna i goal; il motore controlla gli sblocchi delle aree.
7. `GravitySystem` applica gravità e trasferimenti via portale; gli oggetti mobili possono muoversi o essere raccolti alle uscite configurate.
8. `RefillSystem` riempie le celle ammissibili. Il ciclo match/caduta/refill continua fino alla stabilizzazione o al limite di cascade.
9. A fine turno vengono applicati tick/propagazioni e controllate vittoria, sconfitta e giocabilità. Lo shuffle non deve consumare una mossa.
10. Il motore restituisce eventi; la UI aggiorna la rappresentazione senza diventare proprietaria delle regole.

Il dettaglio effettivo è in `scripts/engine/game_engine.gd`; leggere il codice prima di modificare ordine o semantica degli eventi.

## 5. Modello dati del livello

`LevelDef` (`scripts/levels/level_def.gd`) contiene almeno: `id`, `seed`, `shape`, `shape_rows`, `colors`, `obstacles`, `mechanics`, `area_unlocks`, `portal_links`, `goal_exits`, `gravity_direction`, `difficulty_class`, `difficulty_metrics`, `goals`, `moves`, `difficulty`, `tier`, `special`.

- `obstacles`: record legacy, con cella, tipo, HP e colore.
- `mechanics`: record data-driven, ad esempio:

```gdscript
{"cell": [x, y], "id": "explosive_barrel", "hp": 5, "state": {}}
```

- `area_unlocks`: aree bloccate, trigger, prerequisiti e possibili ostacoli da materializzare dopo lo sblocco.
- `portal_links`: collegamenti direzionali `{from:[x,y], to:[x,y]}`; un collegamento inverso va dichiarato separatamente.
- `goal_exits`: celle di uscita per gli obiettivi mobili.
- `gravity_direction`: una delle quattro direzioni cardinali.

`LevelDef.to_dict()`, `duplicate_def()` e `from_dict()` sono i punti da aggiornare se si aggiungono campi persistenti.

## 6. BoardState: stato canonico e blocchi

`BoardState` è la fonte di verità per la griglia. Gestisce dimensioni, celle attive, tessere, speciali, note, sblocco delle regioni, strati ostacolo e istanze meccaniche. `clone()` deve copiare profondamente tutti i dati mutabili: simulazioni e candidati dipendono da questo.

Non confondere:
- cella fuori geometria (`active` false);
- cella appartenente alla geometria ma non ancora accessibile (`unlocked` false);
- ostacolo che blocca fisicamente;
- ostacolo che blocca lo scambio;
- ostacolo che blocca gravità;
- copertura che impedisce refill.

Usare i metodi dedicati (`is_blocked`, `is_locked`, `is_gravity_blocked`, `is_refill_blocked`, ecc.) invece di replicare condizioni sparse.

Il modello legacy degli ostacoli supporta più strati per cella, HP separati e danno allo strato superiore; carpet è uno strato superficie. Il nuovo `mechanic_instances` conserva ID, HP, layer e stato per ciascuna istanza.

## 7. Ostacoli legacy e nuovo catalogo: differenza

### Ostacoli legacy

`crate`, `color_crate`, `cage`, `carpet` sono gestiti dal modello ostacoli storico (`ObstacleType`, `BoardState` e handler legacy). Il registry del generatore legge definizioni JSON per disponibilità, compatibilità e scoring. Per aggiungere un tipo legacy, consultare `documentation/level_generation/AUTONOMOUS_GENERATOR.md` e registrare il comportamento con `GameEngine.register_obstacle_handler()`.

### Meccaniche data-driven

Le 85 definizioni in `resources/mechanics/definitions/` sono caricate da `MechanicDefinitionRegistry`. Il runtime generico supporta famiglie di interazione; questo non significa che ogni meccanica abbia una sequenza speciale completa. Il campo `fidelity_status` descrive la fedeltà della regola, non la sola possibilità di istanziare il JSON.

Componenti principali:

- `MechanicDefinitionRegistry`: carica, indicizza e valida definizioni; `has`, `get_definition`, `available_at`, `validate`.
- `MechanicRuntime`: posizionamento e interazione; `place_level`, `interact`, `on_match`, `on_powerup_cells`, `on_cell_freed`, `end_turn`, handler personalizzati.
- `PropagationSystem`: propagazione deterministica di elementi espansivi.
- `GeneratorSystem`: produce output dichiarati in celle valide.
- `ObjectiveManager`: inizializza, aggiunge, avanza e verifica obiettivi.

### Eventi e comportamenti generici

Eventi comuni: `match_on_cell`, `match_adjacent`, `powerup_hit`, `match_color`, `cell_freed`, `turn_tick`, propagazione, output generatori e `on_destroy`.

Comportamenti generici: `damage`, `charge`, `progress`, `move`, `generator`, `charge_effect`, `charge_move`. Leggere il JSON e l'implementazione in `mechanic_runtime.gd` prima di assumere dettagli (ordine, numero di colpi, condizioni, target, output).

Gli handler personalizzati vengono registrati su ogni istanza del motore tramite `GameEngine.register_mechanic_handler(id, handler)`. Il callback riceve board, cella, evento e contesto; rispettare esattamente il contratto restituito dal codice attuale.

### Aggiungere una nuova meccanica — procedura

1. Definire ID stringa univoco e aggiungere `resources/mechanics/definitions/<id>.json` con tutti i campi richiesti dalle definizioni esistenti: categorie, interazioni, comportamento, HP, flag blocco, stratificazione, sblocco, runtime support e note di fedeltà.
2. Stabilire se la regola rientra davvero in un comportamento generico. Non forzare un comportamento generico se servono timer globali, sequenze multi-fase, target dinamici o coordinamento tra istanze.
3. Se speciale, implementare un handler dedicato o un modulo di sistema; registrarlo in ogni creazione di `GameEngine`. Mantenere la regola nel livello logico, non nella UI.
4. Aggiungere supporto al posizionamento e alla validazione se il nuovo campo modifica il contratto del livello.
5. Aggiornare rendering/icone/animazioni in `TileView`/`BoardView` solo dopo aver stabilito gli eventi logici.
6. Aggiungere test: definizione valida, HP/stato, interazioni accettate e rifiutate, distruzione, obiettivo, clone della board, interazione con gravity/refill/power-up e integrazione GameEngine.
7. Se generabile: aggiungere compatibilità, scoring, peso/fascia di sblocco e test deterministici; verificare che il generatore non scelga elementi non supportati.
8. Aggiornare `fidelity_status`, `fidelity_notes`, documentazione e changelog. Solo dopo i test impostare `runtime_supported: true`.

## 8. Catalogo meccaniche presente

La tabella completa sotto è generata dai JSON presenti nello ZIP e riporta ID, comportamento e note di fedeltà. È la fonte per capire quali meccaniche sono generiche e quali hanno semplificazioni note.

Totale: **85** definizioni; fidelity: {'generic': 65, 'simplified': 20}.

| ID | Behavior | Fidelity | Nota dichiarata nel JSON |
|---|---|---|---|
| `apples` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `ball_of_yarn` | `move` | `simplified` | Richiede una coordinata target e usa un percorso BFS deterministico; non calcola una destinazione dinamica dal cestino. |
| `balloon` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `bear_in_a_box` | `charge` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `blanket` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `bookshelves` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `boxes` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `brick_wall` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `brooches` | `progress` | `simplified` | Progressione a colpi; manca la sequenza dedicata polvere, gioielli e riparazione. |
| `can` | `damage` | `generic` | Oggetto helper generato dal relativo contenitore; raccolto tramite match adiacente o potenziamento. |
| `capsule` | `generator` | `simplified` | Rivela due booster (bomba e razzo orizzontale) dopo l apertura. |
| `cat_house` | `generator` | `simplified` | Genera un kitten-obiettivo dopo un match adiacente; il trasferimento automatico tra cucce non è ancora implementato. |
| `cat_treats` | `progress` | `simplified` | Tre stadi HP con spostamento; manca la variazione grafica della confezione a ogni stadio. |
| `chains` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `cheese` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `cherries` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `chess_piece` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `cobwebs` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `color_lock` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `colored_boxes` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `colored_pencils` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `compass` | `charge` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `cookie_stack` | `progress` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `cookies` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `cooking_pot` | `charge` | `simplified` | Produce vapore alla distruzione; manca la produzione continua per turno e la logica completa di spegnimento. |
| `corn_container` | `charge` | `simplified` | Interazioni e HP generici; manca la chiusura temporizzata se il contenitore non viene mantenuto attivo. |
| `cupcake` | `damage` | `simplified` | Movimento automatico in direzione configurata; manca una rete di nastri trasportatori con percorso ciclico. |
| `donut_maker` | `generator` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `donuts` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `explosive_barrel` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `feather` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `filing_cabinets` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `foam` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `generator` | `generator` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `goblet` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `gramophone` | `charge_effect` | `simplified` | Dopo tre interazioni attiva note e cicla i colori delle tessere marcate; la selezione delle tessere è semplificata. |
| `hat` | `damage` | `generic` | Oggetto helper generato dal relativo contenitore; raccolto tramite match adiacente o potenziamento. |
| `hats` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `hazelnuts` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `ice` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `ivy` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `jam_jars` | `charge` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `jelly` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `jelly_package` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `jester` | `move` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `keys` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `kitten` | `damage` | `generic` | Oggetto helper generato dal relativo contenitore; raccolto tramite match adiacente o potenziamento. |
| `lanterns` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `lava_lamp` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `oil` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `oil_pitcher` | `generator` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `origami` | `progress` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `paint` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `paint_bottle` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `parrot` | `damage` | `simplified` | Sale se la cella sottostante non è stata interessata e usa le uscite; manca la logica completa di gruppo/uscita originale. |
| `phones` | `damage` | `simplified` | Finestra attiva/inattiva locale; manca il coordinatore globale che passa il turno al telefono successivo. |
| `pinata` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `pink_wall` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `plasma_ball` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `plasma_globe` | `charge` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `pool_ball` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `pool_table` | `generator` | `simplified` | Un colpo di potenziamento genera tre palle colorate raccoglibili; manca la sequenza animata del tavolo originale. |
| `refrigerators` | `generator` | `simplified` | Dopo un colpo di potenziamento genera due lattine-obiettivo; l apertura e la sequenza visiva sono semplificate. |
| `ribbons` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `rich_suds` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `rings` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `rock_carvings` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `soap` | `move` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `stained_glass` | `damage` | `simplified` | Danno basato sul colore; manca la raccolta individuale delle singole parti di vetro. |
| `steam` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `suds` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `sugar_border` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `suitcase` | `generator` | `simplified` | Genera due cappelli-obiettivo dopo un colpo di potenziamento; la sequenza dei contenuti è semplificata. |
| `surprise_box` | `generator` | `simplified` | Rivela un booster bomba dopo un match adiacente o un potenziamento. |
| `tape_measure` | `progress` | `simplified` | Progressione e avanzamento per colpo; manca la rappresentazione completa della lunghezza del nastro. |
| `tiles` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `timer` | `progress` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `toast` | `damage` | `generic` | Oggetto helper generato dal relativo contenitore; raccolto tramite match adiacente o potenziamento. |
| `toaster` | `generator` | `simplified` | Genera un toast-obiettivo dopo un match adiacente o un potenziamento. |
| `vacuums` | `charge_move` | `simplified` | Richiede una coordinata target e usa un percorso BFS dopo tre cariche; non individua autonomamente la sorgente luminosa. |
| `vases` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `watches` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `water_buckets` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `white_wall` | `damage` | `generic` | Comportamento gestito dal runtime comune secondo gli eventi e i parametri dichiarati. |
| `window_blinds` | `progress` | `simplified` | Progressione HP e movimento per colpo; manca la gestione di più segmenti di veneziana. |

## 9. Generatore autonomo dei livelli

Pipeline modulare in `scripts/level_generation/`:

- `geometry/`: `ShapeGenerator`, `RegionGenerator`, `ConnectionGenerator` — geometrie e regioni.
- `intelligence/`: `SpatialAnalyzer`, `ObstacleAnalyzer`, `DifficultyAnalyzer`, `CompatibilityAnalyzer` — misure e compatibilità.
- `obstacles/`: `ObstacleRegistry`, `ObstacleCompatibility`, `ObstacleScoring`, `ObstacleRuntimeRegistry` — dati e regole degli ostacoli.
- `optimization/`: `LevelOptimizer`, `DifficultyOptimizer`, `GeometryOptimizer`, `LevelRepair` — selezione candidati e riparazioni conservative.
- `progression/`: analisi progressione e valutazione sblocco aree.
- `validation/`: validazione spaziale e fairness.
- `generation_controller.gd`: orchestra la generazione singola/in batch.

Il flusso concettuale è: geometria deterministica → regioni/gate → posizionamento ostacoli e meccaniche → analisi spaziale/difficoltà → validazione strutturale → eventuale simulazione → ottimizzazione candidato → catalogo offline.

`LevelGenerator.generate(level_id)` produce il livello base deterministico. `generate_candidate(level_id, candidate_index)` produce una variante riproducibile per l'ottimizzazione. Gli stream Level/Player/Adaptive/Shuffle sono separati: non mischiarli né usare RNG globale per decisioni che devono essere riproducibili.

Geometrie dichiarate: 6x6–10x10 configurabili; rettangoli, angoli tagliati, L/T/U, corridoi, aree separate, anelli, croci e forme sfalsate. Le classi di difficoltà sono `normal`, `hard`, `very_hard`, `super_hard`; target e parametri sono stime da calibrare, non dati ufficiali.

### Generazione catalogo offline

Comandi documentati:

```sh
godot --headless -s scripts/levels/catalog_builder.gd -- --from 1 --count 10000 --out user://level_catalog.json
godot --headless -s scripts/levels/catalog_builder.gd -- --from 1 --count 10000 --simulate true --games 50 --candidates 6 --out user://level_catalog_optimized.json
```

La seconda modalità è molto più lenta. Non eseguirla durante il gameplay. I bot novice/average/expert sono euristiche: win rate e intervallo Wilson non equivalgono alla difficoltà percepita da esseri umani.

## 10. Portali, gravità e sblocchi

- Gravità cardinale configurabile nelle quattro direzioni.
- `portal_links` sono trasferimenti direzionali applicati durante la gravità; sono filtrati per evitare trasferimenti che arretrano rispetto al vettore di gravità. Non sono teletrasporti liberi per lo swap del giocatore.
- Regioni geometricamente presenti possono essere bloccate da `unlocked`; sblocco da goal/trigger e prerequisiti concatenati. Eventuali ostacoli vengono materializzati dopo lo sblocco e i goal devono essere aggiornati.
- Gli oggetti mobili possono seguire gravità o percorso verso target/uscite secondo il comportamento configurato. La logica specifica va controllata nelle definizioni e nel runtime.

## 11. Test e procedura di verifica

Suite presente in `tests/`, entrypoint `tests/run_all.gd`. Quando Godot 4.3 è installato, dalla root:

```sh
godot --version
godot --headless --editor --quit
godot --headless -s tests/run_all.gd
```

Poi eseguire i test specifici del modulo modificato e, se si cambia generazione/difficoltà, batch di simulazione. Infine aprire il progetto nell'editor, verificare la scena principale e provare su dispositivo Android prima di considerare la build pronta.

**Stato consegna:** gli ZIP precedenti sono stati sottoposti a controlli statici e di integrità dell'archivio; in questo ambiente non era installato Godot 4.x. Quindi non risultano eseguiti parser GDScript, import editor, `tests/run_all.gd`, simulazioni effettive o build Android. Il progetto non è certificato né pronto per la pubblicazione sulla sola base dei controlli statici.

## 12. Checklist richiesta a Claude all'apertura dello ZIP

1. Leggere questo file, `PROJECT_STATUS.md`, `TODO.md`, `ARCHITECTURE.md` e i documenti runtime.
2. Fare inventario reale dei file e identificare eventuali incongruenze tra guida, status e codice.
3. Verificare versione Godot e lanciare import/parser/test; riportare output e fallimenti senza mascherarli.
4. Correggere prima errori bloccanti e regressioni esistenti, con patch piccole e test.
5. Prima di aggiungere una feature, descrivere file coinvolti, API esistenti, dati da aggiungere e test previsti.
6. Non sostituire sistemi funzionanti con implementazioni parallele. Estendere i registry e i contratti esistenti.
7. Aggiornare questa guida e `PROJECT_STATUS.md` dopo ogni modifica strutturale, mantenendo distinti: implementato, testato, non testato, semplificato, non implementato.
8. Restituire sempre il progetto completo aggiornato, non solo frammenti, salvo richiesta esplicita di una patch.

---

**Ordine di lettura consigliato:** `CLAUDE_INTEGRATION_GUIDE.md` → `ARCHITECTURE.md` → `documentation/MATCH3_MECHANICS_RUNTIME.md` → `documentation/level_generation/AUTONOMOUS_GENERATOR.md` → codice dei moduli interessati → test corrispondenti.

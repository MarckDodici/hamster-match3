# Match-3 Mechanics Runtime

## Scopo

Il catalogo `resources/mechanics/definitions/*.json` descrive gli elementi della griglia con un contratto comune. Il runtime separa lo stato logico dalla presentazione e usa eventi per collegare MatchDetector, GameEngine, BoardState, obiettivi e BoardView.

## Componenti

- `MechanicDefinitionRegistry`: carica e registra le definizioni JSON, gli ID runtime e i metadati di compatibilità.
- `MechanicRuntime`: applica interazioni, danni, cariche, progressi, movimento, generazione, trasformazioni e tick di turno.
- `PropagationSystem`: espansione deterministica di elementi come suds, oil, ivy e jelly.
- `GeneratorSystem`: produzione controllata di tessere o altre meccaniche da celle adiacenti libere.
- `ObjectiveManager`: conteggio uniforme degli obiettivi, con supporto per progressi e aggiunta dinamica di obiettivi.
- `BoardState.tile_notes`: stato delle note che segue le tessere durante swap/caduta e permette al grammofono di ciclare i colori a fine turno.
- `BoardState.mechanic_instances`: istanze indipendenti e stratificabili, con HP e stato serializzabile nel clone della board.

## Contratto di una definizione

Ogni JSON contiene almeno `id`, `categories`, `interactions`, `behavior`, `hp`, `blocks_movement`, `locks_tile`, `blocks_gravity`, `layerable`, `runtime_supported` e `unlock_level`.

Comportamenti generici:

- `damage`: ogni interazione accettata applica HP.
- `charge`: accumula interazioni fino a `charge_required`.
- `progress`: accumula progressi fino a `progress_required` e poi rimuove lo strato corrente.
- `move`: sposta l'istanza in una cella adiacente valida.
- `generator`: produce gli output dichiarati senza essere consumato a ogni attivazione.
- `charge_effect`: attiva un effetto persistente dopo il numero richiesto di interazioni.
- `charge_move`: accumula cariche e avanza verso una destinazione.

Eventi di interazione supportati dal runtime comune: `match_on_cell`, `match_adjacent`, `powerup_hit` e `match_color`. Il runtime gestisce inoltre `turn_tick`, propagazione, output dei generatori e `on_destroy` per gli effetti dichiarati. Gli oggetti mobili possono seguire la gravità, avanzare verso un target con percorso BFS, salire condizionatamente o spostarsi su celle adiacenti.

## Inserimento di una meccanica in un livello

`LevelDef.mechanics` accetta record del tipo:

```gdscript
{"cell": [x, y], "id": "explosive_barrel", "hp": 5, "state": {}}
```

La `state` è specifica dell'istanza. Per gli elementi colorati può contenere `color`; per elementi temporali può contenere contatori o stati iniziali.

`LevelGenerator.build_board()` applica le meccaniche attraverso `BoardLayout.apply_mechanics()`. Il validatore controlla presenza della definizione, livello di sblocco, supporto runtime, coordinate e HP.

## Interazione con il gameplay

- Le combinazioni chiamano `match_on_cell` sulle celle coinvolte e `match_adjacent`/`match_color` sulle celle adiacenti.
- Le celle interessate dai potenziamenti ricevono `powerup_hit`, incluse le celle adiacenti al raggio risolto.
- Le meccaniche distinguono blocco fisico, blocco scambio, blocco gravità e blocco refill (`BoardState.is_blocked()`, `is_locked()`, `is_gravity_blocked()` e `is_refill_blocked()`).
- Le meccaniche rimangono nel modello logico; `BoardView` le visualizza e si riallinea allo stato finale dopo gli eventi.
- Gli obiettivi generati o rimossi vengono sincronizzati con `ObjectiveManager` e con il dizionario legacy `GameEngine.goals`.

## Catalogo

Il catalogo include 85 definizioni (80 elementi di catalogo più cinque helper runtime: `pool_ball`, `toast`, `can`, `kitten`, `hat`) che coprono gli ostacoli, gli oggetti, i generatori, i modificatori e gli obiettivi elencati nella documentazione di riferimento. Tutte le definizioni sono istanziabili dal runtime generico (`runtime_supported: true`). `fidelity_status` e `fidelity_notes` descrivono le semplificazioni residue delle singole meccaniche. `pool_ball`, `toast`, `can`, `kitten` e `hat` sono helper tecnici usati dai generatori e non elementi autonomi del catalogo originale.

**Importante:** il catalogo non certifica una replica fedele di ogni singola regola di Homescapes. Sono implementate le famiglie comuni di interazione, stati, progressi, cariche, movimenti, obiettivi, generatori e propagazioni; alcune sequenze specifiche sono ancora semplificate. Prima del rilascio, leggere `fidelity_notes` dei singoli JSON e completare la fedeltà richiesta dal design.

## Estensione

Per aggiungere una meccanica generica:

1. Aggiungere un JSON con ID univoco e categorie.
2. Scegliere gli eventi di interazione accettati.
3. Configurare HP, blocchi, comportamento, propagazione e obiettivo.
4. Aggiungere un test di BoardState e un test di integrazione GameEngine.
5. Impostare `runtime_supported: true` solo dopo aver verificato il comportamento.

Per una meccanica speciale, aggiungere un handler dedicato al runtime, mantenendo la logica grafica in BoardView/TileView. Non aggiungere condizioni specifiche nel generatore centrale se possono essere espresse nella definizione o in un modulo dedicato.

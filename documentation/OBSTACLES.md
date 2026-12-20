# Ostacoli e meccaniche runtime

Il progetto mantiene i quattro ostacoli originali (`crate`, `color_crate`, `cage`, `carpet`) e aggiunge un runtime data-driven per gli elementi del catalogo Homescapes.

## Ostacoli originali

- `crate`: strato principale; blocca la cella. Danno: match adiacente o potenziamento.
- `color_crate`: come crate, ma il match adiacente deve corrispondere al colore.
- `cage`: blocca lo scambio e la caduta della tessera; il match con la tessera danneggia la gabbia secondo le regole legacy.
- `carpet`: strato superficie indipendente; può coesistere con uno strato principale compatibile.

## Nuovo modello

`BoardState.mechanic_instances` conserva istanze indipendenti per cella, ognuna con ID, tipo runtime, HP, layer e stato. Le istanze vengono copiate da `BoardState.clone()` e sono visibili a `BoardView` attraverso `get_obstacle_layers()`.

`MechanicDefinitionRegistry` carica `resources/mechanics/definitions/*.json`. Ogni definizione specifica categorie, interazioni accettate, HP, blocco movimento/scambio/gravità, livello di sblocco, comportamento, propagazione, produzione, obiettivo e stato di implementazione.

`MechanicRuntime` gestisce:
- `match_on_cell`, `match_adjacent`, `match_color`, `powerup_hit` e `cell_freed`;
- comportamenti `damage`, `charge`, `progress`, `move` e `generator`;
- effetti `on_destroy`, tick temporali e movimento semplice;
- propagazione deterministica per gli elementi espansivi;
- sincronizzazione degli obiettivi tramite `ObjectiveManager`.

Per le celle bloccate si distinguono blocco dello scambio, blocco fisico, blocco della gravità e blocco del refill. Catene/ghiaccio possono mantenere la tessera ferma; le ragnatele impediscono lo scambio ma non la caduta. Alcune coperture permettono alla tessera coinvolta nel match di essere rimossa mentre la copertura resta.

## Handler personalizzati

Per gli ostacoli legacy:

`GameEngine.register_obstacle_handler(kind, handler)`

Per una meccanica del nuovo catalogo:

`GameEngine.register_mechanic_handler(id, handler)`

Il callback meccanica riceve `(board, cell, event_name, context)` e può restituire un Array di eventi o un Dictionary. Gli handler vanno registrati su ogni nuova istanza di `GameEngine` prima che la meccanica venga utilizzata.

## Stato del catalogo

Il catalogo contiene 85 definizioni (80 elementi originali più cinque helper runtime: `pool_ball`, `toast`, `can`, `kitten`, `hat`). Tutte sono istanziabili dal runtime generico; `fidelity_status` e `fidelity_notes` nei JSON segnalano le semplificazioni note. L'uso del runtime non equivale automaticamente a una replica esatta di ogni comportamento originale.

Per dettagli e lista delle semplificazioni ancora presenti, vedere `documentation/MATCH3_MECHANICS_RUNTIME.md`.

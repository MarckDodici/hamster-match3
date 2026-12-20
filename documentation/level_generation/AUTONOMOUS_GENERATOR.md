# Autonomous Level Generation Engine

## Stato e obiettivo

Il generatore e' integrato nel progetto esistente e mantiene il contratto `LevelGenerator.generate(level_id) -> LevelDef`. Il livello base resta deterministico: lo stesso `world_seed` e `level_id` producono la stessa definizione e la stessa griglia iniziale. `generate_candidate(level_id, candidate_index)` produce varianti riproducibili dello stesso ID per il processo offline di ottimizzazione.

Il sistema genera maschere parametriche da 6x6 a 10x10 (configurabili), con forme rettangolari, angoli tagliati, L, T, U, corridoi, aree separate, anelli, croci e geometrie sfalsate. La matrice e' distinta dalle celle effettivamente attive.

## Pipeline

1. `ShapeGenerator`: sceglie dimensioni e famiglia geometrica usando un seed derivato.
2. `RegionGenerator`: crea, quando la geometria lo consente, una regione iniziale e fino a due regioni bloccate concatenate.
3. `ObstacleRegistry`: carica le definizioni JSON da `resources/obstacles/definitions/`.
4. `LevelGenerator`: posiziona obiettivi e ostacoli disponibili al livello corrente.
5. `DifficultyAnalyzer`: misura geometria, spazio bloccato, costo di sblocco, densita'/resistenza degli ostacoli e carico degli obiettivi.
6. `LevelValidator`: controlla struttura, compatibilita', progressione e accessibilita'.
7. `SimulationEngine`: esegue partite senza grafica con profili novice/average/expert e riporta win rate e intervallo Wilson 95%.
8. `LevelOptimizer`: confronta candidati deterministici, usa i report simulati per penalizzare livelli fuori target e seleziona il migliore.
9. `catalog_builder.gd`: genera un catalogo offline, anche da 10.000 livelli. `LevelCatalog` lo può caricare e restituire copie indipendenti di `LevelDef`.

## Quattro classi di difficolta'

Le classi `normal`, `hard`, `very_hard` e `super_hard` sono separate dalle fasce di progressione esistenti (`intro`, `easy_mid`, ecc.). I target iniziali di win rate del bot medio sono in `resources/configuration/level_gen.json`. Sono parametri di calibrazione, non dati ufficiali di Homescapes. Vanno validati con simulazioni e poi con telemetria di giocatori reali.

## Sblocco dinamico delle aree

`LevelDef.area_unlocks` contiene aree, celle e trigger. `BoardState.active` conserva la geometria fisica; `BoardState.unlocked` determina quali celle sono accessibili. `GameEngine.setup` accetta facoltativamente le regole di sblocco. Quando il goal ostacolo indicato dal trigger raggiunge la soglia, il motore attiva le celle e il normale ciclo gravita'/refill le popola. L'evento `area_unlock` viene emesso e la UI si riallinea con `BoardView.sync()` al termine della sequenza.

Il runtime supporta più aree concatenate. I trigger possono essere `goal`, `obstacle_goal`, `obstacle_cleared`, `area_unlocked`, `all` e `any`; `prerequisite_areas` impone la sequenza. Un'area può contenere `spawn_obstacles`: questi ostacoli vengono materializzati soltanto dopo lo sblocco e i relativi goal vengono aggiunti in quel momento. Il generatore crea una o due aree bloccate quando la geometria consente due gate raggiungibili. Il generatore evita di posizionare obiettivi nella regione ancora bloccata.

## Portali e gravità direzionale

`LevelDef.portal_links` descrive collegamenti direzionali `{from:[x,y], to:[x,y]}`. Le coppie bidirezionali sono rappresentate da due link. `GravitySystem` trasferisce una tessera quando entra nella cella d'ingresso; il trasferimento è valido solo se avanza lungo il vettore di gravità, per evitare cicli. La gravità accetta le quattro direzioni cardinali (`[0,1]`, `[0,-1]`, `[1,0]`, `[-1,0]`). Le configurazioni del generatore sono controllate da `advanced_mechanics` in `level_gen.json` e sono riproducibili dal seed.

## Registry ostacoli e aggiunta di elementi futuri

Ogni file JSON descrive ID, livello di introduzione, peso di difficolta', resistenza, blocco movimento/gravita', danni, stratificazione e compatibilita'. Il registry carica automaticamente tutti i JSON della cartella.

**Importante:** il registry può conoscere e valutare una definizione futura appena viene aggiunto il JSON, ma non può inventare il comportamento di gameplay. Un nuovo ostacolo deve avere un ID runtime e un handler registrato con `GameEngine.register_obstacle_handler()` prima di essere marcato `runtime_supported: true`. Il generatore filtra gli elementi non supportati per evitare livelli che il motore non sa eseguire. Le quattro definizioni attuali sono supportate.

Il `BoardState` supporta un numero arbitrario di strati ostacolo per cella. Il tappeto continua a usare lo strato superficie; gli altri ostacoli possono essere impilati se le coppie sono compatibili nel registry. Il danno colpisce lo strato superiore e, quando viene rimosso, quello sottostante diventa accessibile. HP, colore e tipo sono conservati per ogni strato; il rendering mostra gli strati sovrapposti.

### Handler per nuovi ostacoli

Il registry JSON assegna un ID runtime ai tipi personalizzati durante la sessione (non usare l’ID numerico come dato persistente). Per ogni nuovo tipo con `runtime_supported: true`, registrare un handler nel motore:

```gdscript
engine.register_obstacle_handler("ice", func(board: BoardState, cell: Vector2i, hits: int, context: Dictionary) -> Dictionary:
    var hp := board.get_obstacle_hp(cell) - hits
    if hp <= 0:
        board.clear_obstacle(cell)
    else:
        board.set_obstacle_hp(cell, hp)
    return {"handled": true, "destroyed": hp <= 0, "remaining_hp": maxi(0, hp), "goal_key": "ice"}
)
```

L'handler gestisce la mutazione dello stato e restituisce `handled`, `destroyed`, `remaining_hp` e `goal_key`. Per gli ostacoli che devono ricevere danno da match adiacenti, registrare un handler: il motore inoltra il danno anche se l'ostacolo non blocca il movimento. L'ID deve essere presente nel registry JSON e il relativo comportamento visuale può essere personalizzato in `TileView`.

## Comandi di generazione

Generazione strutturale di 10.000 livelli:

```sh
godot --headless -s scripts/levels/catalog_builder.gd -- --from 1 --count 10000 --out user://level_catalog.json
```

Generazione con ottimizzazione simulata (molto più lenta):

```sh
godot --headless -s scripts/levels/catalog_builder.gd -- --from 1 --count 10000 --simulate true --games 50 --candidates 6 --out user://level_catalog_optimized.json
```

Il processo simulato e' offline e non deve essere eseguito all'avvio o durante il gameplay. `--games` e `--candidates` controllano costo e qualità della ricerca.

## Limiti da calibrare

- I bot simulati sono euristiche, non modelli cognitivi di giocatori umani.
- Gli intervalli Wilson quantificano l'incertezza del campione, non correggono il bias del bot.
- Il target win rate e' una prima impostazione e non garantisce da solo una difficolta' percepita corretta.
- La generazione di catene, portali e gravità orizzontale è configurabile; i livelli generati devono comunque essere simulati e controllati visivamente.
- I portali trasferiscono tessere solo nel verso che avanza lungo la gravità. Non sono teletrasporti liberamente bidirezionali per il movimento del giocatore.
- Gli handler personalizzati devono essere registrati dall'applicazione a ogni nuova istanza di `GameEngine`; il JSON da solo non implementa il gameplay.
- Eseguire i test Godot headless e i batch prima di distribuire il catalogo.

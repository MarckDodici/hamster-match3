# Unione motore esteso (ZIP "claude-complete") + modifiche del branch feature/tap-specials-landscape

Eseguita in sandbox con Godot 4.3 headless: **1905 test superati, 0 falliti**.

## Cosa e' stato unito
- Dal ZIP: meccaniche runtime (85 definizioni), generatore autonomo (geometria, ostacoli, analisi, ottimizzazione),
  portali/aree, note musicali, validatore esteso, simulazione estesa.
- Dal branch: tap sui power-up, power-up senza colore, combinazioni, movimento libero, animazioni (SpecialFx),
  difficolta' preimpostate (normale/difficile/molto difficile/super difficile), mosse -20%, forme fino a 10x10,
  serie di vittorie (3 e 10), stella unica, XP, gadget con conferma/costo, giornaliere e pass separati, reset dev.

## Errori trovati nel ZIP (mai eseguito in Godot) e corretti
1. `board_state.gd`: usava `tile_notes` e `color_count` senza dichiararli.
2. `game_engine.gd`: un `else:` in eccesso in `_process_mechanic_*` (errore di sintassi).
3. `gravity_system.gd`: variabili non tipizzate (`var next := cell + direction`).
4. `obstacle_registry.gd` e `mechanic_definition_registry.gd`: variabile `file_name` dichiarata due volte.
5. `shape_generator.gd`: indentazione dei rami `match` errata.

## Scelte di integrazione
- `LevelDef.preset` (difficolta' mostrata e usata per mosse/ostacoli/obiettivi/monete) coincide con `difficulty_class`.
- Le forme fisse di `shapes.json` (rombo, anello, H, ...) convivono con le forme parametriche del generatore:
  `ShapeGenerator.TEMPLATES` elenca quelle generate, tutte le altre sono usate cosi' come sono.
- Tetto agli ostacoli (`obstacles.max_fraction` = 0.25) per non lasciare livelli senza mosse.
- `build_board`: ultima risorsa con rimescolamento se non c'e' nessuna mossa valida.
- `BoardView._needs_sync` aggiornato al modello a strati degli ostacoli.


## Aggiornamento 2 (decisioni: comanda lo ZIP; forme e pool piu' aggiornati)
- **Difficolta':** il livello sceglie in modo deterministico la classe (normale/difficile/molto difficile/super difficile,
  `DifficultyPreset.of`) e il punteggio di difficolta' cade nella fascia di quella classe (`difficulty_classes` dello ZIP).
  La classe mostrata (`preset`) coincide con `difficulty_class`. Le classi dure si sbloccano gradualmente (12/40/100) e
  dopo due livelli impegnativi ne arriva uno normale.
- **Meccaniche:** tutte le 85 compaiono. `unlock_level` riassegnato per `difficulty_weight` crescente (30 -> 1800).
  Ogni nuova meccanica viene presentata da sola nei 2 livelli dopo lo sblocco, poi ricompare con probabilita' crescente.
- **Posizionamento "da progettista"** (`ObstaclePlacement`): barriera davanti al punto di sblocco (le casse stanno vicino
  al gate), altrimenti blocco, fascia, cornice, simmetria o scacchiera. Tetto 25% di ostacoli, area giocabile minima.
- **Aree bloccate:** ombra con lucchetto sulle celle chiuse, cornice dorata sul punto di sblocco, ombra che svanisce
  all'apertura, indicazione nel pannello ("elimina le casse (N rimaste)"). `unlock_min_initial_cells` = 18.
- **Caduta/blocchi:** il rimescolamento ora riempie evitando i tris e costruisce una mossa se manca (prima 200 tentativi
  casuali, fino a 260 ms su desktop); il controllo delle mosse e' locale (28x piu' veloce). Nessun rimescolamento fallito.
- **Volante:** priorita' ostacoli necessari -> tessere obiettivo -> altre (`PowerUpManager.target_tier`), con test.
- **Uscita:** indietro/chiusura chiedono conferma; dal gioco aprono la pausa; con una finestra aperta la chiudono.
- **Vittoria/sconfitta:** niente scorrimento, AVANTI e RIPROVA sempre visibili.

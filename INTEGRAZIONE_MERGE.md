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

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

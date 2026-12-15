# Stato progetto
Fase corrente: 10 (test eseguiti su GitHub Actions: 1520 superati; 1 errore del test di backup, corretto) (codice scritto, NON verificato; test rimandati dall'utente)
Decisioni: Criceto Dorato = idoneita' a 10 vittorie totali, stato temporaneo perso alla sconfitta; solo Android; grafica 2D con aspetto 3D.
FASE 1: BoardState, MatchDetector, GravitySystem, TileSource/StandardTileSource, RefillSystem, GameEngine.
FASE 2: BoardLayout + resources/levels/shapes.json (L, T, U, angoli, corridoio, aree separate, buco), gravita' per segmenti, ShuffleManager (seed deterministico, max_attempts, ripristino se impossibile), integrazione shuffle nell'engine (evento "shuffle", senza consumare mosse).
Test scritti ma mai eseguiti: tests/ (run_all.gd). Godot assente nell'ambiente.
Note: il fallback dello shuffle e' una serie di tentativi deterministici da seed; se tutti falliscono ok=false (il generatore di livelli dovra' evitare questi casi).
FASE 3: SpecialType, PowerUpManager, SwapRules, blocchi 2x2 come match, power-up sulle tessere (BoardState.specials), catene, combo (razzo/bomba/volante/speciale/dorato), dorato+dorato = 2 esplosioni. Il 2x2 conta come match (griglia iniziale li evita).
Da collegare in FASE 7: golden_active (idoneita' 10 vittorie).
Prima di FASE 4: eseguire i test (mai eseguiti finora).
FASE 4: SeedStreams (Level/Player/Adaptive/Shuffle), LevelDef, DifficultyManager, LevelGenerator (deterministico, livelli oltre 10000 ripetono l'ultima fascia), config level_gen.json. Ostacoli: campo presente ma vuoto (sistema ostacoli non implementato). Parametri di difficolta' = stime NON calibrate (FASE 6).
FASE 5: Adaptive RNG (Standard/Intelligent/Adaptive), AdaptiveRNG.update_assist, PerformanceStats, RngFactory, riproducibilita' via seed+action_log.
OSTACOLI (anticipati su richiesta): crate, color_crate, cage, carpet, nei livelli dal 15/40/80/150 (vedi documentation/OBSTACLES.md). Generatore aggiornato.
Non ancora: ostacoli nella debug UI, validazione di completabilita' (FASE 6), persistenza di assist/stats (FASE 7).
FASE 6: SimulationEngine (bot novice/average/expert, 3 modalita' RNG, nessun booster), LevelValidator (impossibile, troppo difficile/facile, mosse insufficienti, obiettivi sbilanciati, struttura), batch_runner.gd.
SIMULAZIONI ESEGUITE: nessuna. Le statistiche e la calibrazione di level_gen.json/soglie sono ancora da fare su PC con Godot.
FASE 7: PlayerProfile, RewardManager (serie da 3 ripetuta ogni 3; dorato dopo 10 vittorie, perso alla sconfitta e riottenuto dopo 3 vittorie), ProgressionManager (sblocchi da config), GadgetManager + API engine, StartBoosters, LevelSession, SaveManager con migrazioni/export/backup.
PERSISTENZA: attualmente JSON (JsonSaveBackend provvisorio). SQLite richiesto dalla specifica: da implementare come SaveBackend con plugin godot-sqlite (Android).
Decisioni di default da confermare: bonus serie ripetuto ai multipli di 3; gadget come drop 1/5 sui livelli con difficolta' >= 0.65 alla prima vittoria.
FASE 8: EconomyManager, ProductCatalog, PurchaseManager + provider (Mock, Google Play segnaposto), campi economia nel profilo. Vedi documentation/ECONOMY.md.
Non fatto: UI del negozio (FASE 9), provider reali Google Play/StoreKit (richiedono plugin e account sviluppatore).
FASE 9: interfaccia completa a codice (13 schermate), grafica procedurale PROVVISORIA, animazioni a eventi, particelle, suoni sintetizzati, strumenti di sviluppo con password. Vedi documentation/UI.md.
Mai avviata in Godot: layout e animazioni vanno verificati su dispositivo/editor; probabili ritocchi.
Non fatto: asset grafici definitivi, musica, icone app, export Android (FASE 10).
FASE 10 (preparazione, NON ottimizzazione misurata): preset export Android con esclusione strumenti dev, icona, low_processor_mode, vibrazione, SqliteSaveBackend (non verificato) + fallback JSON con migrazione, README con procedura, TODO reale.
Tutte le 11 fasi sono SCRITTE; NESSUNA e' stata VERIFICATA (zero test, zero avvii in Godot, zero build Android). Non e' pronto alla pubblicazione.
Prossimo: vedere TODO.md (1: eseguire i test).

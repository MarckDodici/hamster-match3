# Stato progetto
Fase corrente: 10 (revisione grafica UI v2 in corso di verifica)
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

## Generatore autonomo livelli — implementazione codice 2026-12-18
Implementati nel repository:
- Geometrie parametriche deterministiche 6x6–10x10, con famiglie rettangolo, angoli tagliati, L/T/U, corridoio, due aree, anello, croce e sfalsata.
- Registry ostacoli JSON auto-caricato con livello di introduzione, peso difficolta', resistenza, blocco movimento/gravita', stratificazione e compatibilita'.
- Analizzatori spaziale, ostacoli, difficolta' e progressione; quattro classi normal/hard/very_hard/super_hard.
- Stato `unlocked` per celle geometricamente presenti ma non ancora accessibili; sblocco dinamico di una regione tramite completamento del goal crate.
- Strato superficie separato per il tappeto: può coesistere con un ostacolo principale e mantiene HP/goal indipendenti; rendering e simulatore aggiornati.
- Generazione di candidati deterministici alternativi, ottimizzatore, riparazioni conservative e simulatore con intervallo Wilson 95%.
- Esportatore offline di cataloghi fino a 100.000 livelli, con opzione di ottimizzazione simulata.
- Test automatici aggiunti per registry, geometria, region unlock e determinismo.

NON VERIFICATO: in questo ambiente non e' installato Godot 4.x, quindi non e' stato possibile importare il progetto, eseguire il parser GDScript, eseguire `tests/run_all.gd`, lanciare simulazioni o creare una build Android. Non considerare il generatore pronto per produzione finche' tali verifiche non passano.

Limiti dichiarati nella versione precedente (superati dal blocco di estensione seguente): stack multipli, portali, sblocchi concatenati e gravità non verticale.


## Estensione funzionalità mancanti generatore — 2026-12-18
Implementato nel codice (non ancora verificato con Godot):
- Portali direzionali, coppie di link e trasferimento durante la gravità; i trasferimenti che arretrano rispetto alla gravità vengono ignorati per evitare cicli.
- Gravità cardinale configurabile e generabile in modo deterministico; refill resta compatibile con le celle vuote risultanti.
- Sblocco concatenato di due regioni, trigger ricorsivi e spawn differito del gate/obiettivo successivo.
- Stack arbitrari di ostacoli con danno allo strato superiore, stato HP indipendente e rendering sovrapposto.
- Registry di handler runtime per ostacoli personalizzati, ID dinamici e callback di danno.
- Goal totals aggiornati quando uno sblocco materializza nuovi ostacoli.
- Test aggiunti per catene, portali, gravità orizzontale, stack e handler personalizzati.

ATTENZIONE: Godot 4.x non è installato nell'ambiente; parser GDScript, suite test, simulazioni e build Android restano da eseguire. Le nuove funzionalità non sono da considerare verificate finché non passano i test nell'editor Godot.


## Catalogo meccaniche Match-3 — estensione codice 2026-12-18
Implementato nel codice:
- Catalogo JSON di 85 definizioni (80 elementi di catalogo più cinque helper runtime: `pool_ball`, `toast`, `can`, `kitten`, `hat`), con categorie, eventi accettati, HP, blocco movimento/scambio/gravita', livello di introduzione, comportamento e stato di implementazione.
- Registry data-driven con ID dinamici e cache delle definizioni.
- `BoardState.mechanic_instances`: istanze multiple per cella con HP e stato indipendenti, clone e stack.
- `MechanicRuntime`: match sulla cella, match adiacente, match colore, colpi dei power-up, cella liberata, handler personalizzati, danno, carica, progressione, movimento e generatori.
- `PropagationSystem`: propagazione deterministica con limiti di una nuova cella per sorgente/turno.
- `GeneratorSystem`: produzione configurabile di tessere, power-up e meccaniche-obiettivo; capsule e surprise box possono consumarsi dopo l'apertura.
- Blocchi distinti per movimento, scambio, gravità e refill; il refill rispetta le coperture che impediscono la generazione di tessere.
- Note del grammofono conservate durante swap, caduta e shuffle; ciclo colori a fine turno e indicatore visivo.
- Portali applicati anche agli oggetti mobili soggetti a gravità; ciambelle percorrono la griglia fino all'uscita e le piume seguono la gravità.
- Propagazione aggiorna dinamicamente gli obiettivi; gli oggetti lasciati da sapone e gli output dei generatori vengono conteggiati.
- `ObjectiveManager`: conteggio e aggiunta dinamica degli obiettivi, integrato con il dizionario legacy dell'engine.
- Separazione tra blocco fisico, blocco scambio e blocco gravita'; le ragnatele non impediscono la caduta, catene e ghiaccio possono trattenere la tessera.
- Obiettivi mobili: ciambelle raccolte sulle celle `LevelDef.goal_exits`, piume che seguono la gravita', pappagallo con movimento condizionale e oggetti con destinazione configurabile.
- Meccaniche speciali generiche: sfera al plasma con eliminazione di un colore, grammofono con note che ciclano i colori, tavolo da biliardo che genera tre palle colorate, bussola direzionale e contenitori a finestra temporale.
- Generazione opzionale e a bassa frequenza di alcune meccaniche dopo il livello 1200.
- UI procedurale generica per identificare gli ID e animazioni di base per colpi/spostamenti; note musicali e ciclo colori rappresentati.

LIMITI FUNZIONALI: tutte le 85 definizioni sono istanziabili dal runtime generico. Alcune regole specifiche restano semplificate; consultare `fidelity_notes` nei JSON e `documentation/MATCH3_MECHANICS_RUNTIME.md`. Il catalogo non equivale ancora a una replica visiva e comportamentale perfetta di Homescapes.

NON VERIFICATO: Godot 4.3 non e' installato nell'ambiente. Non sono stati eseguiti parser, `tests/run_all.gd`, simulazioni, import editor o build Android. Non considerare il motore certificato finche' tali verifiche non passano.

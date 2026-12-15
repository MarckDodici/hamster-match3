# Economia (free-to-play) e acquisti
- Valute/oggetti: monete, vite (max 5, +1 ogni 30 min), booster (bomba, razzo, speciale), gadget rari (limite 3 per tipo), mosse extra (+5, 900 monete).
- Fonti gratuite: vittorie (monete + XP stagionale), ricompensa giornaliera (7 giorni), pass stagionale (traccia gratuita e premium), eventi (moltiplicatore monete).
- Offerte: al massimo una, con cooldown, mai durante un livello; non dipendono da spesa, sconfitte o difficolta'.
- Regole: tutti i livelli completabili senza acquisti; difficolta', RNG ed esito non usano mai monete/spesa/acquisti.
- Acquisti: PurchaseManager (catalogo `shop_catalog.json`) + PurchaseProvider. MOCK = dimostrativo (`simulated: true`, avviso DEMO_NOTICE nell'esito, la UI deve mostrarlo).
  Registro pending -> delivered, `recover_pending` dopo riavvio, `restore` solo per permanenti.
  MOCK non e' disponibile nelle build di rilascio (a meno di `allow_mock_in_release`). Google Play: solo segnaposto (fallisce sempre).
- Consegna: `EconomyManager.deliver_contents` passata a PurchaseManager come Callable (nessuna dipendenza circolare).

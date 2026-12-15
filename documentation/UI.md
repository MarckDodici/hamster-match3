# Interfaccia (FASE 9)
- Entrata: `scenes/main.tscn` -> `scripts/ui/app.gd` (navigazione, contesto, audio). Schermate: `*_screen.gd` (tutte costruite a codice, base `ScreenBase`).
- `GameContext` collega servizi e profilo; le schermate non contengono regole di gioco.
- Grafica PROVVISORIA procedurale (bolle con muso di criceto, ostacoli, power-up, particelle): `tile_view.gd` e' l'unico file da sostituire con gli asset definitivi.
- Animazioni: `board_view.gd` segue gli eventi del motore (swap, clear, fall, spawn, ostacoli, power-up, mega esplosione) e alla fine fa `sync()`.
- Suoni: `resources/audio/*.wav` (toni sintetizzati, sostituibili con gli stessi nomi).
- Strumenti di sviluppo: `debug_screen.gd`, solo `OS.is_debug_build()` + password (hash in dev_config.json). Escluderlo dall'export di rilascio (filtro `scripts/ui/debug_screen.gd`, `resources/configuration/dev_config.json`).
- Schermate: menu, mappa, gameplay, vittoria, sconfitta, negozio, inventario, ricompense (giornaliere + pass), storia, personalizzazione, impostazioni, profilo, sviluppo.

## Revisione grafica (v2)
- Tema "caramella" (pulsanti con bordo 3D), font di sistema in grassetto, pannelli, titoli a nastro, badge monete/stelle/vite, icone vettoriali (`icon_view.gd`), sfondo animato (`background_view.gd`).
- Menu con mascotte animata, mappa a sentiero scorrevole (`map_view.gd`), stelle (1-3) per livello, vittoria con confetti, negozio a schede, griglia con cornice e centrata (`AspectRatioContainer`).

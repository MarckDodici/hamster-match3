# Piano FASE 1 (non implementata)
Ordine: types -> BoardManager (maschera rettangolare) -> MatchDetector (linee >=3) -> GravitySystem -> RefillSystem (TileSource standard) -> GameEngine (swap valido, cascate, mosse, obiettivi base colore, vittoria/sconfitta) -> test headless per modulo.
Fuori scopo: power-up, shuffle, forme irregolari (FASE 2), RNG adattivo.
Criterio di uscita: test superati headless e cascata deterministica a parita' di seed.

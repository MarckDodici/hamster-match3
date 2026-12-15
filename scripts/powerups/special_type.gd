class_name SpecialType
extends RefCounted
## Tipi di power-up presenti su una tessera (BoardState.specials).
const NONE := 0
const FLYING := 1      # criceto volante (2x2)
const ROCKET_H := 2    # razzo: elimina la riga (da 4 in linea orizzontale)
const ROCKET_V := 3    # razzo: elimina la colonna (da 4 in linea verticale)
const BOMB := 4        # criceto bomba (T/L)
const COLOR_BOMB := 5  # criceto speciale (5 in linea): elimina un colore
const GOLDEN := 6      # criceto dorato: elimina due colori

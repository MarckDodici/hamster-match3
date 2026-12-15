class_name ObstacleType
extends RefCounted
## Ostacoli (uno per cella). hp = numero di "stati" prima della rimozione.
const NONE := 0
const CRATE := 1        # cassa: blocca la cella; colpita da match adiacenti e da effetti diretti
const COLOR_CRATE := 2  # cassa colorata: i match adiacenti la colpiscono solo se dello stesso colore
const CAGE := 3         # gabbia: tessera bloccata (non si sposta); un match con la tessera rompe uno strato
const CARPET := 4       # tappeto: sotto la tessera; perde uno strato quando la tessera viene eliminata


static func name_of(t: int) -> String:
	match t:
		1: return "crate"
		2: return "color_crate"
		3: return "cage"
		4: return "carpet"
	return ""


static func from_name(n: String) -> int:
	match n:
		"crate": return CRATE
		"color_crate": return COLOR_CRATE
		"cage": return CAGE
		"carpet": return CARPET
	return NONE


static func is_blocking(t: int) -> bool:
	return t == CRATE or t == COLOR_CRATE

class_name RngFactory
extends RefCounted
## Crea la sorgente di tessere per la modalita' scelta (selezionabile in sviluppo).

enum Mode { STANDARD, INTELLIGENT, ADAPTIVE }


static func create(mode: Mode, seed: int, colors: int, assist: float = 0.0, cfg: Dictionary = {}) -> TileSource:
	if mode == Mode.STANDARD:
		return StandardTileSource.new(seed, colors)
	return AdaptiveTileSource.new(seed, colors, assist if mode == Mode.ADAPTIVE else 0.0, cfg)

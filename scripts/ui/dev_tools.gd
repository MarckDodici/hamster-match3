class_name DevTools
extends RefCounted
## Strumenti disponibili SOLO in build di sviluppo e dopo password (verificata con hash).


static func available() -> bool:
	return OS.is_debug_build() and not OS.has_feature("release")


static func check_password(text: String) -> bool:
	if not available() or text == "":
		return false
	var cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/dev_config.json")
	return text.sha256_text() == str(cfg.get("dev_password_sha256", ""))

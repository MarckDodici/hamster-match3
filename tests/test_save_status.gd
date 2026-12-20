extends RefCounted
## Stato del caricamento dei salvataggi: nessun reset silenzioso.


func run(t: TestHelper) -> void:
	var be := MemorySaveBackend.new()
	var sm := SaveManager.new(be)

	sm.load_profile()
	t.eq(sm.last_load_status, SaveManager.LOAD_NEW, "salvataggio: nessun file -> profilo nuovo")

	t.check(sm.save_profile(PlayerProfile.new()), "salvataggio: scrittura riuscita")
	sm.load_profile()
	t.eq(sm.last_load_status, SaveManager.LOAD_OK, "salvataggio: caricamento valido")

	be.backup = be.text # backup valido
	be.text = "non json"
	sm.load_profile()
	t.eq(sm.last_load_status, SaveManager.LOAD_RECOVERED, "salvataggio: principale corrotto -> backup")

	be.text = "non json"
	be.backup = "{rotto"
	sm.load_profile()
	t.eq(sm.last_load_status, SaveManager.LOAD_CORRUPT_RESET, "salvataggio: tutto corrotto -> segnalato, non silenzioso")

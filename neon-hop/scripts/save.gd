class_name Save

const PATH := "user://neonhop.cfg"


static func load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		return int(cfg.get_value("game", "best", 0))
	return 0


static func save_best(value: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", value)
	cfg.save(PATH)

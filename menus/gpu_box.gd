class_name UiGpuBox
## Which graphics card? A choice starts the game again. core/gpu.gd
static func open(parent: Control) -> void:
	var now := Gpu.chosen()
	var o := [["LEAVE IT", Callable()]]
	for c in [{"id": "", "name": Gpu.name_of("")}] + Gpu.cards():
		o.append([c.name, _take.bind(c.id), {"accent": Ui.GOLD if c.id == now else Ui.CYAN, "right": "CHOSEN" if c.id == now else ""}])
	UiModal.ask(parent, "GRAPHICS CARD", "Working now: %s.\n\nThe game closes and comes back with the card you choose. A strong card is faster, a weak one saves the battery." % RenderingServer.get_video_adapter_name().get_slice("(", 0).strip_edges(), o, Ui.CYAN)

static func _take(id: String) -> void:
	if id == Gpu.chosen() or not Gpu.choose(id): return
	if Updater.me: Updater.me.swap()          # an update that waits goes first, or the old version would start once more
	Gpu.restart(func(f): return OS.create_process(f, []) > 0, func(): Engine.get_main_loop().quit())

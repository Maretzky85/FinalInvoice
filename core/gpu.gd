class_name Gpu
## The graphics card, for computers with more than one. Linux only: the driver takes the card from the environment before the game starts, so tools/launcher.sh
## reads our choice from user://gpu and the game has to start again. The engine's own --gpu-index does not work with OpenGL; Windows has its own setting for it.
const FILE := "user://gpu"
const STARTER := "FINAL_INVOICE_START"          ## set by the launcher: the file to start again
const MAKERS := {"0x1002": "AMD", "0x8086": "INTEL", "0x10de": "NVIDIA"}
static var sys := "/sys/class/drm"              ## tests put their own here

static func can_choose() -> bool: return OS.get_environment(STARTER) != "" and cards().size() > 1

## [{id: what the launcher understands, name: "AMD, 12 GB"}]
static func cards() -> Array:
	var o := []
	var here := DirAccess.open(sys)
	if here == null: return o
	for c in here.get_directories():
		if RegEx.create_from_string("^card\\d+$").search(c) == null: continue
		var d := "%s/%s/device" % [sys, c]
		var slot := here.read_link(d).get_file()
		if RegEx.create_from_string("^[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\\.[0-7]$").search(slot) == null: continue
		var gb := _line(d + "/mem_info_vram_total").to_float() / 1073741824.0
		var own := here.read_link(d + "/driver").get_file() == "nvidia"          # NVIDIA's own driver has other words for it
		o.append({"id": "nvidia" if own else "pci-" + slot.replace(":", "_").replace(".", "_"), "name": MAKERS.get(_line(d + "/vendor"), "OTHER") + ("" if gb == 0.0 else ", %s GB" % (str(roundi(gb)) if gb >= 1.0 else "%.1f" % gb))})
	return o

## The first line: files in /sys say they are longer than they are.
static func _line(f: String) -> String: return FileAccess.get_file_as_string(f).get_slice("\n", 0) if FileAccess.file_exists(f) else ""

## "" = automatic
static func chosen() -> String:
	var id := _line(FILE)
	return id if cards().any(func(c): return c.id == id) else ""

static func name_of(id: String) -> String:
	for c in cards(): if c.id == id: return c.name
	return "AUTOMATIC"

static func choose(id: String) -> bool:
	if id == "": return not FileAccess.file_exists(FILE) or DirAccess.remove_absolute(FILE) == OK
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	return f != null and f.store_string(id + "\n")

## The new one asks the launcher afresh.
static func restart(launch: Callable, quit: Callable) -> void:
	for v in ["DRI_PRIME", "__NV_PRIME_RENDER_OFFLOAD", "__GLX_VENDOR_LIBRARY_NAME"]: OS.unset_environment(v)
	if launch.call(OS.get_environment(STARTER)): quit.call()

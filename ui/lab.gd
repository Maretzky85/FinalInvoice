extends UiScreen
## The test lab, a place of its own: no port, no career behind it. All it has is the menu (ui/dev_sheet.gd); closing that leads back to the title.
## The port of the lab's pilot is one of the choices there.
var menu_: UiDev

func _init() -> void:
	music = "title"
	Dev.enter()

func _ready() -> void:
	super()
	menu_ = UiDev.open(stage)
	menu_.closed.connect(leave.bind("title"))

func backdrop() -> void: UiBackdrop.make(self, "gate")

func build() -> void: prompts([["move", "Choose"], ["ui_accept", "OK"], ["ui_cancel", "Back"]])

func refocus() -> void: menu_.list.grab()

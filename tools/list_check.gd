extends Node
## Is this test list good? For tools/tests.py: list_check.tscn -- FILE
func _ready() -> void:
	var j := JSON.new()
	var args := OS.get_cmdline_user_args()
	var l = j.data if not args.is_empty() and j.parse(FileAccess.get_file_as_string(args[0])) == OK else null
	var s := ListCheck.wrong(l)
	print("LIST ", "GOOD" if s == "" else s)
	get_tree().quit(0 if s == "" else 1)

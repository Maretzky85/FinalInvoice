class_name UiPage
extends Control
## One tab of the station screen. base = the station (ui/base.gd).
var base
func open() -> void: pass          ## build children; size is set
func refresh() -> void: pass       ## profile changed
func grab() -> void: pass          ## focus something sensible
func back() -> bool: return false  ## cancel pressed; true = handled inside the page
func alt() -> void: pass

class_name UiPage
extends Control
## One page of the station screen. base = the station (ui/base.gd).
var base
var id := ""                       ## see UiPort.PAGES
func open() -> void: pass          ## build children; size is set
func refresh() -> void: pass       ## profile changed
func grab() -> void: pass          ## focus something sensible
func back() -> bool: return false  ## cancel pressed; true = handled inside the page
func alt() -> void: pass
func sell() -> void: pass          ## the sell key, see page_outfitter.gd

class_name UiPort
## The plan of a station: four sections, each with its own screens. A page is known by its id everywhere (Game.args.tab, UiCoach, the buildings on the dock).
## Q / E walk through all pages in this order. A new page is one line here.
const SECTIONS := ["PORT", "MISSIONS", "SHIP", "TOWN"]
const PAGES := {                 ## id: [section, title, script]
	"dock": [0, "DOCK", "res://ui/page_dock.gd"],
	"story": [1, "STORY", "res://ui/page_jobs.gd"], "jobs": [1, "SIDE JOBS", "res://ui/page_jobs.gd"],
	"outfit": [2, "UPGRADES", "res://ui/page_outfitter.gd"], "buy": [2, "BUY", "res://ui/page_outfitter.gd"], "sell": [2, "SELL", "res://ui/page_outfitter.gd"],
	"hangar": [2, "SHIPS", "res://ui/page_hangar.gd"], "extras": [2, "EXTRAS", "res://ui/page_extras.gd"], "paint": [2, "PAINT", "res://ui/page_paint.gd"],
	"market": [3, "MARKET", "res://ui/page_market.gd"], "bar": [3, "BAR", "res://ui/page_bar.gd"], "news": [3, "NEWS", "res://ui/page_news.gd"]}

static func section(id: String) -> int: return PAGES[id][0]
static func title(id: String) -> String: return PAGES[id][1]
static func in_section(s: int) -> Array: return PAGES.keys().filter(func(k): return PAGES[k][0] == s)
static func open_in(s: int) -> Array: return in_section(s).filter(UiCoach.open_now)

## The next open page in that direction, round and round.
static func step(id: String, d: int) -> String:
	var a := PAGES.keys().filter(func(k): return k == id or UiCoach.open_now(k))
	return a[posmod(a.find(id) + d, a.size())]

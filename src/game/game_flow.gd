class_name GameFlow
extends RefCounted
## M003: the connected game, in static state (no Autoload): Main Menu ->
## New Game -> HQ -> (the regional model) -> the Town -> (deploy) -> the
## farmhouse mission -> HQ. Every heavy transition opens the LoadingScreen
## first and lets it draw before the next scene starts building.
## `campaign` is false when a scene was opened from the Prototypes menu (the
## diagnostic viewers), so those keep their old behaviour.

const MENU := "res://src/menu/main_menu.tscn"
const HQ := "res://src/hq/hq_scene.tscn"
const TOWN := "res://src/town/town_scene.tscn"
const MISSION := "res://src/game/tactical_game.tscn"

static var campaign := false
static var hq_focus := "command"          ## where the HQ camera starts: "command"
static var returning := false              ## true when coming home from the field


static func go(tree: SceneTree, path: String, title: String, first := "Initializing receiver ...") -> void:
	LoadingScreen.open(tree, title)
	LoadingScreen.status(first)
	# let the loading screen draw before the old scene goes and the new one builds
	await tree.process_frame
	await tree.process_frame
	tree.change_scene_to_file(path)


static func new_game(tree: SceneTree) -> void:
	campaign = true
	returning = false
	await go(tree, HQ, "THE OLD STATION", "Preparing the station ...")


static func open_map(tree: SceneTree) -> void:
	await go(tree, TOWN, "THE REGION", "Scanning the region ...")


static func deploy(tree: SceneTree) -> void:
	await go(tree, MISSION, "THE FARMHOUSE", "Establishing contact ...")


static func return_home(tree: SceneTree) -> void:
	returning = true
	await go(tree, HQ, "THE OLD STATION", "Returning to the station ...")


static func main_menu(tree: SceneTree) -> void:
	campaign = false
	tree.change_scene_to_file(MENU)


## Opens a prototype scene directly (Prototypes menu).
static func prototype(tree: SceneTree, path: String, title: String) -> void:
	campaign = false
	await go(tree, path, title)


## Diagnostic: `TheArchitects.exe -- --smoke` plays the connected loop
## unattended (station, map, farmhouse, home), prints the timings and quits
## with code 0, or 1 if a stage does not come up within its time.
static func smoke(tree: SceneTree) -> void:
	var t0 := Time.get_ticks_msec()
	var stages := [[HQ, "new_game"], [TOWN, "open_map"], [MISSION, "deploy"], [HQ, "return_home"]]
	for st in stages:
		var ts := Time.get_ticks_msec()
		match st[1]:
			"new_game":
				new_game(tree)
			"open_map":
				open_map(tree)
			"deploy":
				deploy(tree)
			_:
				return_home(tree)
		var ok := false
		while Time.get_ticks_msec() - ts < 300000:
			await tree.process_frame
			var s := tree.current_scene
			if s != null and s.scene_file_path == st[0]:
				if (s is TacticalGame and (s as TacticalGame).phase == TacticalGame.Phase.PLAYER) or (not (s is TacticalGame) and bool(s.get("ready_done"))):
					ok = true
					break
		print("SMOKE %s: %s in %d ms" % [st[1], "ok" if ok else "TIMEOUT", Time.get_ticks_msec() - ts])
		if not ok:
			tree.quit(1)
			return
		for i in 30:
			await tree.process_frame
	print("SMOKE OK: the connected loop in %d ms" % (Time.get_ticks_msec() - t0))
	tree.quit(0)

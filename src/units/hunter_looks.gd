class_name HunterLooks
extends RefCounted
## M001: the four hunters' appearances (provisional names and outfits).
## Each look is a HumanoidSculpt look dictionary (see src/character/
## humanoid_sculpt.gd for every field): realistic proportions, muted field
## clothing, distinct silhouettes (a long coat, a heavy work jacket, a hooded
## parka, a padded vest) so they read apart at tactical distance.

const HUNTERS := [
	{
		"name": "Ruth Calder", "weapon": "rifle",
		"body": {"height": 1.72, "sex": 1.0, "age": 0.55, "weight": 0.28, "muscle": 0.45, "head_w": 0.97, "chin": 0.45, "nose": 1.06},
		"outfit": {"top": {"type": "sweater", "col": 0x4a4c44, "col2": 0x3c3e38},
			"outer": {"type": "coat", "col": 0x4e4636, "col2": 0x3e3729, "shut": -0.05},
			"legs": {"type": "trousers", "col": 0x2e2e2c, "belt": 0x1e1a16},
			"feet": [{"type": "boots", "col": 0x2c241e}, {"type": "boots", "col": 0x2c241e}],
			"acc": ["glove_l", "glove_r", "watch_l"], "glove_col": 0x2a221c, "dirt": 0.25, "tears": 0.0},
		"face": {"skin": 0xd8b49c, "iris": 0x4a5a64, "eyes": "narrow", "brows": "knit", "mouth": "thin", "lines": 0.6, "grime": 0.1, "circles": 0.4},
		"hair": {"style": "bun", "col": 0x5a4a3c, "grey": 0.45},
		"style": {"hunch": 0.12, "head_up": 0.9, "swing": 0.45, "twitch": 0.0, "sway": 0.15, "tempo": 0.8, "irregular": 0.1},
	},
	{
		"name": "Tomas Varga", "weapon": "shotgun",
		"body": {"height": 1.86, "age": 0.42, "weight": 0.55, "muscle": 0.75, "shoulders": 1.08, "neck": 1.1, "jaw": 1.08, "brow": 1.2, "nose": 1.1},
		"outfit": {"top": {"type": "shirt", "col": 0x4a3a34, "col2": 0x3a2c28},
			"outer": {"type": "work_jacket", "col": 0x5a4a30, "col2": 0x463a26},
			"legs": {"type": "jeans", "col": 0x2a3242, "belt": 0x1e1a16},
			"feet": [{"type": "boots", "col": 0x3a2c22}, {"type": "boots", "col": 0x3a2c22}],
			"hat": {"type": "cap", "col": 0x2e3428, "col2": 0x262a22},
			"acc": ["glove_l", "glove_r"], "dirt": 0.35, "tears": 0.05},
		"face": {"skin": 0xc89a80, "iris": 0x4a3626, "eyes": "narrow", "brows": "flat", "mouth": "set", "lines": 0.4, "grime": 0.2},
		"hair": {"style": "short", "col": 0x2a201a, "beard": "full", "beard_col": 0x2e241c},
		"style": {"hunch": 0.16, "head_up": 0.85, "swing": 0.5, "twitch": 0.0, "sway": 0.25, "tempo": 0.75, "stride": 1.05, "spread": 0.05},
	},
	{
		"name": "Ade Okafor", "weapon": "rifle",
		"body": {"height": 1.81, "age": 0.22, "weight": 0.18, "muscle": 0.5, "head_w": 0.96, "jaw": 1.0, "nose": 1.04, "nose_w": 1.12},
		"outfit": {"top": {"type": "tshirt", "col": 0x6a6a62},
			"mid": {"type": "hoodie", "col": 0x3a3e3a, "col2": 0x2e322e, "hood": "down"},
			"outer": {"type": "parka", "col": 0x3e4636, "col2": 0x323a2c, "open": true},
			"legs": {"type": "cargo", "col": 0x3a3a30, "belt": 0x1e1a16},
			"feet": [{"type": "boots", "col": 0x2a2622}, {"type": "boots", "col": 0x2a2622}],
			"acc": ["glasses"], "dirt": 0.15, "tears": 0.0},
		"face": {"skin": 0x6a4630, "iris": 0x2a2018, "eyes": "wide", "brows": "worried", "mouth": "thin", "lines": 0.1, "grime": 0.05},
		"hair": {"style": "curly", "col": 0x141210, "beard": "stubble", "beard_col": 0x141210},
		"style": {"hunch": 0.1, "head_up": 0.8, "swing": 0.55, "twitch": 0.05, "sway": 0.2, "tempo": 0.95},
	},
	{
		"name": "Harald Nyberg", "weapon": "revolver",
		"body": {"height": 1.76, "age": 0.82, "weight": 0.35, "muscle": 0.35, "head_h": 1.03, "nose": 1.16, "ears": 1.08, "jaw": 0.98},
		"outfit": {"top": {"type": "shirt", "col": 0x6a6250, "col2": 0x585040},
			"mid": {"type": "fleece", "col": 0x46482e, "col2": 0x383a24},
			"legs": {"type": "trousers", "col": 0x3a3428, "belt": 0x241c16},
			"feet": [{"type": "boots", "col": 0x2a2018}, {"type": "boots", "col": 0x2a2018}],
			"hat": {"type": "beanie", "col": 0x2a2a2c},
			"acc": ["watch_r"], "dirt": 0.3, "tears": 0.1},
		"face": {"skin": 0xd8b8a4, "iris": 0x5a6a74, "eyes": "narrow", "brows": "knit", "mouth": "thin", "lines": 0.9, "grime": 0.1, "circles": 0.6},
		"hair": {"style": "balding", "col": 0x8a847c, "grey": 0.9, "beard": "goatee", "beard_col": 0x9a948a},
		"style": {"hunch": 0.22, "head_up": 0.8, "swing": 0.4, "twitch": 0.0, "sway": 0.2, "tempo": 0.7, "stride": 0.92},
	},
]


static func count() -> int:
	return HUNTERS.size()


## Look dictionary of hunter `i` (with the HumanoidSculpt cache key).
static func look(i: int) -> Dictionary:
	var l: Dictionary = (HUNTERS[i] as Dictionary).duplicate(true)
	l["key"] = "hunter/%d" % i
	l["kind"] = "hunter"
	l["index"] = i
	return l

extends Node
## Shop catalog: the Foozle hero ship plus the 99 kit hull variants (33 designs x 3 colours).

const FOOZLE := "foozle"
const SHIPS_JSON := "res://assets/sprites/ships.json"
const SHIPS_PNG := "res://assets/sprites/ships.png"

const COLOUR_MULT := {"azure": 1.0, "crimson": 1.2, "verdant": 1.5}

# design -> base coin price
const DESIGN_TIER := {
	"delta_wing": 0,
	# T1
	"needle": 40, "wasp": 40, "swift": 40, "comet": 40, "sickle": 40, "crescent": 40,
	# T2
	"kestrel": 80, "talon": 80, "harrier": 80, "lancer": 80, "scimitar": 80, "saucer": 80, "corsair": 80,
	# T3
	"phantom": 140, "specter": 140, "nightjar": 140, "raven": 140, "gemini": 140,
	"pollux": 140, "castor": 140, "twin_boom": 140, "halo": 140, "manta": 140, "falchion": 140,
	# T4
	"aegis": 220, "anvil": 220, "broadside": 220, "bulwark": 220,
	"gunship": 220, "mammoth": 220, "titan": 220, "vesper": 220,
}

var _preview_key := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_preview_keys()


func _build_preview_keys() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHIPS_JSON))
	var anims: Dictionary = data.get("animations", {})
	for design in DESIGN_TIER:
		for colour in COLOUR_MULT:
			var a: Dictionary = anims.get("%s_%s_idle" % [design, colour], {})
			var frames: Array = a.get("frames", [])
			if not frames.is_empty():
				_preview_key["%s_%s" % [design, colour]] = frames[0]


func all_kit_ids() -> Array[String]:
	var ids: Array[String] = []
	for design in DESIGN_TIER:
		for colour in COLOUR_MULT:
			ids.append("%s_%s" % [design, colour])
	return ids


func price(id: String) -> int:
	if id == FOOZLE:
		return 0
	var parts := id.split("_")
	var colour := parts[parts.size() - 1]
	parts.remove_at(parts.size() - 1)
	var design := "_".join(parts)
	var base: int = DESIGN_TIER.get(design, 40)
	var mult: float = COLOUR_MULT.get(colour, 1.0)
	return int(round(base * mult / 10.0)) * 10


func design_of(id: String) -> String:
	if id == FOOZLE:
		return FOOZLE
	var parts := id.split("_")
	parts.remove_at(parts.size() - 1)
	return "_".join(parts)


func colour_of(id: String) -> String:
	if id == FOOZLE:
		return "azure"
	var parts := id.split("_")
	return parts[parts.size() - 1]


func preview_key(id: String) -> String:
	if id == FOOZLE:
		return ""
	return _preview_key.get(id, "")
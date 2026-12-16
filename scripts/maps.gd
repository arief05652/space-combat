class_name Maps
## Shared stage map definitions. The main menu and the in-game stages both build
## their background from MAPS, so every map shown in the menu also appears in the
## game at a specific level (map_at(level)). Each map combines a kit background
## zone with EnvironmentPack planet + asteroid decor for variety.

const ZONE_ORDER := ["nebula_rim", "gas_giant", "asteroid_belt", "dead_station"]

# Each zone: ordered kit background layers (filenames inside res://assets/backgrounds/<zone>/).
const ZONE_LAYERS := {
	"nebula_rim": ["stars_far", "nebula", "stars_near", "dust"],
	"gas_giant": ["stars_far", "nebula", "stars_near", "dust"],
	"asteroid_belt": ["stars_far", "nebula", "stars_near", "asteroid_silhouettes"],
	"dead_station": ["stars_far", "nebula", "stars_near", "structure"],
}

# Vertical scroll speed (px/s) of each background layer in-game.
const LAYER_SPEEDS := [12.0, 26.0, 48.0, 110.0]

const PLANET_GLOW := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Planets/PNGs/Earth-Like planet.png"
const PLANET_GLOWLESS := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Planets/PNGs/Earth-Like planet - Without back glow.png"
const ASTEROID := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Asteroids/PNGs/Asteroid 01 - Base.png"
const ASTEROID_FLAME := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Effects/PNGs/Asteroid - Flame.png"
const PLANET_FRAMES := 77

# 8 distinct maps: kit zone + planet decor ("") + asteroid-decor count.
# Cycles by level, so the menu previews the exact map you meet in-game.
const MAPS := [
	{"zone": "nebula_rim", "planet": PLANET_GLOW, "asteroids": 2},
	{"zone": "gas_giant", "planet": PLANET_GLOWLESS, "asteroids": 3},
	{"zone": "asteroid_belt", "planet": "", "asteroids": 7},
	{"zone": "dead_station", "planet": PLANET_GLOW, "asteroids": 2},
	{"zone": "nebula_rim", "planet": PLANET_GLOWLESS, "asteroids": 5},
	{"zone": "gas_giant", "planet": PLANET_GLOW, "asteroids": 2},
	{"zone": "asteroid_belt", "planet": PLANET_GLOW, "asteroids": 8},
	{"zone": "dead_station", "planet": PLANET_GLOWLESS, "asteroids": 4},
]


static func map_at(level: int) -> Dictionary:
	return MAPS[(level - 1) % MAPS.size()]
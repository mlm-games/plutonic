class_name C extends Node # Constants

enum BusNames {
	Master,
	Music,
	Sfx,
}

const SCREENS = {
	CREDITS = "uid://bq0gelfcjnqvg",
	SETTINGS = "uid://dp42fom7cc3n0",
	MENU = "uid://ddl5roo03rvdl",
	END = "uid://o7bist5hmyv6",
	GAME = "res://game/scenes/game/game_world.tscn",
}

const RESOURCES = {
	SHADERS = {},
	SPAWNS = {}
}

const PATHS = {}

const GAME_VERSION := "1.0.0"

# Planet merge order (index = tier, 0-10)
enum PlanetType {
	PLUTO = 0,
	MOON = 1,
	MERCURY = 2,
	MARS = 3,
	VENUS = 4,
	EARTH = 5,
	NEPTUNE = 6,
	URANUS = 7,
	SATURN = 8,
	JUPITER = 9,
	SUN = 10,
}

# Planet radii (collision/visual size in pixels)
const PLANET_RADII: Array[float] = [
	20.0, # Pluto
	32.0, # Moon
	44.0, # Mercury
	58.0, # Mars
	74.0, # Venus
	92.0, # Earth
	112.0, # Neptune
	134.0, # Uranus
	158.0, # Saturn
	184.0, # Jupiter
	220.0, # Sun
]

const PLANET_TEXTURES: Array[String] = [
	"res://game/assets/svg/planets/pluto.svg",
	"res://game/assets/svg/planets/moon.svg",
	"res://game/assets/svg/planets/mercury.svg",
	"res://game/assets/svg/planets/mars.svg",
	"res://game/assets/svg/planets/venus.svg",
	"res://game/assets/svg/planets/earth.svg",
	"res://game/assets/svg/planets/neptune.svg",
	"res://game/assets/svg/planets/uranus.svg",
	"res://game/assets/svg/planets/saturn.svg",
	"res://game/assets/svg/planets/jupiter.svg",
	"res://game/assets/svg/planets/sun.svg",
]

const PLANET_NAMES: Array[String] = [
	"Pluto", "Moon", "Mercury", "Mars", "Venus",
	"Earth", "Neptune", "Uranus", "Saturn", "Jupiter", "Sun"
]

# for merging to this tier
const PLANET_SCORES: Array[int] = [
	0, # Pluto (spawn, so no score)
	10, # Moon
	20, # Mercury
	40, # Mars
	80, # Venus
	160, # Earth
	320, # Neptune
	640, # Uranus
	1280, # Saturn
	2560, # Jupiter
	5120, # Sun
]

const GRAVITY_STRENGTH := 1000.0
const GRAVITY_Y_DIVISOR := 1.2
const SHOOT_FORCE := 600.0
const SHOOT_ROT_MULT = 600.0
const MAX_SHOOT_FORCE := 1200.0
const PLANET_DENSITY := 1.0
const PLANET_FRICTION := 0.3
const PLANET_BOUNCE := 0.2

const BUBBLE_RADIUS := 400.0
const BUBBLE_CENTER := Vector2(540, 712)
# The ring grows when the big tiers appear, but stays inside the 1080px-wide viewport.
const BUBBLE_JUPITER_RADIUS := 500.0
const BUBBLE_SUN_RADIUS := 520.0
const BUBBLE_EXPAND_TIME := 0.35


static func bubble_radius_for_tier(tier: int) -> float:
	match tier:
		PlanetType.JUPITER:
			return BUBBLE_JUPITER_RADIUS
		PlanetType.SUN:
			return BUBBLE_SUN_RADIUS
		_:
			return BUBBLE_RADIUS


static func gravity_acceleration(pos: Vector2) -> Vector2:
	var to_center := BUBBLE_CENTER - pos
	var distance := to_center.length()
	if distance < 1.0:
		return Vector2.ZERO
	var force := to_center.normalized() * GRAVITY_STRENGTH
	return Vector2(force.x, force.y / GRAVITY_Y_DIVISOR)

const GRACE_PERIOD := 1.5 # Seconds before the last chance triggers
const BOUNDARY_CHECK_MARGIN := 10.0 # Pixels outside bubble before warning

const LAST_CHANCE_REST_SPEED := 30.0 # Pixels/second
const LAST_CHANCE_MAX_SHOTS := 3
const LAST_CHANCE_MIN_WAIT := 0.5 # Seconds after a shot before deciding
const LAST_CHANCE_SETTLE_TIME := 2.0 # Seconds the board must stay still before deciding
const LAST_CHANCE_MAX_WAIT := 6.0 # Seconds a shot may take before deciding anyway

const MAX_SPAWN_TIER := 4

const EYE_LOOK_SPEED := 3.0
const EYE_BLINK_INTERVAL_MIN := 2.0
const EYE_BLINK_INTERVAL_MAX := 5.0
const EYE_BLINK_DURATION := 0.15

const SAVE_FILE := "user://plutonic_save.json"
const GAME_SAVE_FILE := "user://plutonic_game_save.json"
const SAVE_VERSION := 1

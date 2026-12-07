"""Where everything is on the Onion Street map (pixels; tiles are 16 px)."""
TS = 16
W_TILES, H_TILES = 100, 48
MAP_W, MAP_H = W_TILES * TS, H_TILES * TS

NORTH_BOTTOM = 13 * TS          # foot of the north facades
NWALK_Y0, NWALK_Y1 = 13 * TS, 15 * TS
ROAD_Y0, ROAD_Y1 = 15 * TS, 21 * TS
SWALK_Y0, SWALK_Y1 = 21 * TS, 23 * TS
SBLOCK_Y0, SBLOCK_Y1 = 23 * TS, 38 * TS
SROOF_Y1 = 31 * TS              # south roofs end, back facades begin
LANE_Y0, LANE_Y1 = 38 * TS, 44 * TS
BOTTOM_Y0 = 44 * TS

SQ_X0, SQ_X1 = 42 * TS, 64 * TS  # the crossroads square
ARCH_X0, ARCH_X1 = 50 * TS, 56 * TS  # passage south to the Argiletum
TAVERN_DOOR_X = 5 * TS + 112         # left edge of Asellina's door
LAMP_DOOR_X = 20 * TS + 128          # left edge of Crispus's door
STAIRS_DOOR_X = 17 * TS + 14         # left edge of the stairs up to the garret
BAKERY_DOOR_X = 30 * TS + 120        # left edge of Modestus's bakery door

FOUNTAIN_POS = (SQ_X0 + 104, SWALK_Y1 + 54)   # feet of the fountain
SHRINE_POS = (SQ_X1 - 64, SWALK_Y1 + 56)
STEPPING_X = (24 * TS + 8, 74 * TS, 90 * TS)

# North side, west to east: (first tile, width in tiles, kind, wall scheme, roof height px)
NORTH_BUILDINGS = [
	(0, 5, "shut", "brick", 40),
	(5, 12, "tavern", "cream", 24),
	(17, 3, "stairs", "ochre", 44),
	(20, 10, "lamps", "white", 32),
	(30, 12, "bakery", "ochre", 20),
	(42, 22, "portico", "cream", 16),
	(64, 11, "fuller", "terra", 36),
	(75, 14, "hermeros", "white", 20),
	(89, 11, "shut", "cream", 40),
]

# South blocks, back facades on the lane: (first tile, width, kind, scheme)
SOUTH_BUILDINGS = [
	(0, 9, "barber", "cream"),
	(9, 8, "stairs", "terra"),
	(17, 14, "garden", "white"),
	(31, 11, "cobbler", "ochre"),
	(64, 10, "stairs", "cream"),
	(74, 13, "dyer", "white"),
	(87, 13, "shut", "ochre"),
]

FIELD = (SQ_X0 + 40, SWALK_Y1 + 72, SQ_X1 - 40, LANE_Y0 - 16)  # brick field in the square

# Props: (sprite name, feet x, feet y). Feet y decides draw order.
PLACEMENTS = [
	("fountain", FOUNTAIN_POS[0], FOUNTAIN_POS[1]),
	("shrine", SHRINE_POS[0], SHRINE_POS[1]),
	("cypress", SHRINE_POS[0] - 34, SHRINE_POS[1] - 2),
	("cypress", SHRINE_POS[0] + 34, SHRINE_POS[1] - 2),
	("umbrella_pine", SQ_X0 + 52, LANE_Y0 - 4),
	("umbrella_pine", SQ_X1 - 60, LANE_Y0 + 70),
	("statue", (SQ_X0 + SQ_X1) // 2, 536),
	("bench", (SQ_X0 + SQ_X1) // 2 - 40, 540),
	("bench", (SQ_X0 + SQ_X1) // 2 + 40, 540),
	("onion_stall", SQ_X0 + 110, 500),
	("fish_stall", SQ_X1 - 110, 520),
	("crates", SQ_X1 - 70, 520),
	("sacks", SQ_X0 + 74, 498),
	("pigeons", (SQ_X0 + SQ_X1) // 2 + 6, 580),
	("pigeons", SQ_X0 + 170, 430),
	("cat", SQ_X0 + 20, SWALK_Y1 + 20),
	# Onion Street
	("lamp_stall", 22 * TS + 8, NWALK_Y1 - 2),
	("amphora_stack", 15 * TS + 10, NWALK_Y1 - 4),
	("bench", 8 * TS + 4, NWALK_Y1 - 6),
	("sacks", 39 * TS, NWALK_Y1 - 4),
	("potted_bay", 82 * TS - 4, NWALK_Y1 - 6),
	("potted_bay", 82 * TS + 52, NWALK_Y1 - 6),
	("crates", 70 * TS, NWALK_Y1 - 4),
	("dog", 93 * TS, NWALK_Y1 - 6),
	("cat", 2 * TS + 4, SWALK_Y1 - 6),
	("amphora_stack", 30 * TS, SWALK_Y1 - 2),
	("pigeons", 60 * TS, NWALK_Y1 - 10),
	# street and lane ends
	("crates", 10, NWALK_Y0 + 30), ("amphora_stack", 14, ROAD_Y0 + 28),
	("sacks", 11, ROAD_Y0 + 60), ("crates", 10, ROAD_Y1 + 8),
	("amphora_stack", 15, SWALK_Y1 - 2),
	("crates", MAP_W - 10, NWALK_Y0 + 30), ("crates", MAP_W - 10, ROAD_Y1 + 8),
	("sacks", MAP_W - 11, SWALK_Y1 - 2),
	("crates", 10, LANE_Y0 + 24), ("amphora_stack", 14, LANE_Y0 + 56),
	("crates", 10, LANE_Y1 - 4),
	("crates", MAP_W - 10, LANE_Y0 + 24), ("sacks", MAP_W - 11, LANE_Y0 + 56),
	("crates", MAP_W - 10, LANE_Y1 - 4),
	# back lane
	("pergola_post", 13 * TS, LANE_Y0 + 6), ("pergola_post", 21 * TS, LANE_Y0 + 6),
	("pergola_post", 13 * TS, LANE_Y1 - 6), ("pergola_post", 21 * TS, LANE_Y1 - 6),
	("dung_heap", 34 * TS, LANE_Y1 - 8),
	("cat", 36 * TS, LANE_Y1 - 10),
	("amphora_stack", 80 * TS, LANE_Y0 + 8),
	("dog", 69 * TS, LANE_Y0 + 14),
	("sacks", 6 * TS, LANE_Y0 + 8),
]
PERGOLA = (13 * TS - 6, LANE_Y0 - 30, 8 * TS + 12, LANE_Y1 - LANE_Y0 + 18)
LANE_LINES = [(70 * TS, 74 * TS), (88 * TS, 93 * TS), (27 * TS, 31 * TS)]

# Named spots for people (feet positions).
SPOTS = {
	"CrispusSpot": (21 * TS, NWALK_Y1 + 10),
	"AsellinaSpot": (12 * TS, NWALK_Y1 - 4),
	"ScaurusSpot": (SHRINE_POS[0] - 6, SHRINE_POS[1] + 22),
	"HermerosSpot": (82 * TS + 24, NWALK_Y1 - 2),
	"StrangerSpot": (50 * TS, NWALK_Y1 - 6),
	"FanniusSpot": (6 * TS, NWALK_Y1 - 4),
	"LolliaSpot": (18 * TS + 8, NWALK_Y1 - 4),
	"UrsusSpot": (FOUNTAIN_POS[0] + 44, FOUNTAIN_POS[1] + 12),
	"FullerSpot": (67 * TS, NWALK_Y1 - 4),
	"DoctorSpot": (SQ_X1 - 124, SHRINE_POS[1] + 40),
	"ExtraPath1": (10 * TS, ROAD_Y0 + 48),
	"ExtraPath2": (80 * TS, ROAD_Y0 + 40),
	"ExtraPath3": (26 * TS, LANE_Y0 + 48),
}
SPAWN = (24 * TS, ROAD_Y0 + 24)
SPOTS["FromTavern"] = (TAVERN_DOOR_X + 10, NORTH_BOTTOM + 18)
SPOTS["FromLampShop"] = (LAMP_DOOR_X + 10, NORTH_BOTTOM + 18)
SPOTS["FromArgiletum"] = ((ARCH_X0 + ARCH_X1) // 2, MAP_H - 40)
SPOTS["FromGarret"] = (STAIRS_DOOR_X + 10, NORTH_BOTTOM + 18)
SPOTS["FromBakery"] = (BAKERY_DOOR_X + 10, NORTH_BOTTOM + 18)
SPOTS["FromNomentana"] = (MAP_W - 32, (ROAD_Y0 + ROAD_Y1) // 2)

# Doors and edges: (node, (x, y, w, h), map id, arrival spot, walk direction)
EXITS = [
	("ToTavern", (TAVERN_DOOR_X - 2, NORTH_BOTTOM - 4, 24, 8), "tavern", "FromStreet", (0, -1)),
	("ToLampShop", (LAMP_DOOR_X - 2, NORTH_BOTTOM - 4, 24, 8), "lamp_shop", "FromStreet", (0, -1)),
	("ToArgiletum", (ARCH_X0, MAP_H - 16, ARCH_X1 - ARCH_X0, 16), "argiletum", "FromOnionStreet", (0, 1)),
	# the stairs up to your garret: locked until Hermeros gives you the key
	("ToGarret", (STAIRS_DOOR_X - 2, NORTH_BOTTOM - 4, 24, 8), "garret", "FromStreet", (0, -1), "house_key"),
	# Modestus's bakery, the door beside the oven counter
	("ToBakery", (BAKERY_DOOR_X - 2, NORTH_BOTTOM - 4, 24, 8), "bakery", "FromStreet", (0, -1)),
	# the east end of the street: out of the city to the Via Nomentana
	("ToNomentana", (MAP_W - 14, ROAD_Y0, 14, ROAD_Y1 - ROAD_Y0), "via_nomentana", "FromCity", (1, 0)),
]

extends RefCounted
class_name WeaponCatalog

# Fictionalized game catalogue: 22 broad classes x 5 variants = 110 entries.
# Values are game-balance attributes, not real-world weapon specifications.
const CLASS_DATA := [
	{"class":"Assault Rifle","prefix":"AR","damage":25,"interval":0.35,"mag":30,"reserve":120,"range":85.0},
	{"class":"Battle Rifle","prefix":"BR","damage":34,"interval":0.48,"mag":20,"reserve":100,"range":100.0},
	{"class":"Sniper Rifle","prefix":"SR","damage":90,"interval":1.25,"mag":5,"reserve":30,"range":180.0},
	{"class":"Designated Marksman Rifle","prefix":"DMR","damage":55,"interval":0.72,"mag":10,"reserve":60,"range":145.0},
	{"class":"Bolt-Action Rifle","prefix":"BA","damage":100,"interval":1.65,"mag":5,"reserve":25,"range":190.0},
	{"class":"Lever-Action Rifle","prefix":"LA","damage":68,"interval":0.95,"mag":7,"reserve":42,"range":110.0},
	{"class":"Semi-Automatic Rifle","prefix":"SAR","damage":38,"interval":0.52,"mag":18,"reserve":90,"range":105.0},
	{"class":"Submachine Gun","prefix":"SMG","damage":19,"interval":0.12,"mag":32,"reserve":160,"range":48.0},
	{"class":"Machine Gun","prefix":"MG","damage":23,"interval":0.16,"mag":60,"reserve":180,"range":90.0},
	{"class":"Light Machine Gun","prefix":"LMG","damage":24,"interval":0.18,"mag":75,"reserve":225,"range":95.0},
	{"class":"Heavy Machine Gun","prefix":"HMG","damage":38,"interval":0.30,"mag":50,"reserve":150,"range":125.0},
	{"class":"Shotgun","prefix":"SG","damage":12,"interval":0.85,"mag":8,"reserve":48,"range":24.0},
	{"class":"Pump-Action Shotgun","prefix":"PA","damage":15,"interval":1.0,"mag":6,"reserve":36,"range":22.0},
	{"class":"Semi-Automatic Shotgun","prefix":"SA","damage":10,"interval":0.55,"mag":8,"reserve":48,"range":25.0},
	{"class":"Pistol","prefix":"P","damage":22,"interval":0.28,"mag":15,"reserve":90,"range":38.0},
	{"class":"Revolver","prefix":"RV","damage":48,"interval":0.62,"mag":6,"reserve":36,"range":55.0},
	{"class":"Machine Pistol","prefix":"MP","damage":16,"interval":0.14,"mag":20,"reserve":100,"range":32.0},
	{"class":"Carbine","prefix":"CB","damage":27,"interval":0.30,"mag":25,"reserve":125,"range":72.0},
	{"class":"Anti-Materiel Rifle","prefix":"AM","damage":120,"interval":2.0,"mag":4,"reserve":20,"range":220.0},
	{"class":"Grenade Launcher","prefix":"GL","damage":75,"interval":1.4,"mag":1,"reserve":8,"range":65.0},
	{"class":"Rocket Launcher","prefix":"RL","damage":150,"interval":2.2,"mag":1,"reserve":5,"range":100.0},
	{"class":"Special-Purpose Weapon","prefix":"SP","damage":35,"interval":0.5,"mag":12,"reserve":60,"range":80.0}
]

static func get_weapons() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for class_data in CLASS_DATA:
		for variant in range(1, 6):
			result.append({
				"name": "%s Model %02d" % [class_data["prefix"], variant],
				"class": class_data["class"],
				"damage": class_data["damage"] + ((variant - 1) * 2),
				"fire_interval": maxf(0.08, class_data["interval"] - ((variant - 1) * 0.01)),
				"magazine": class_data["mag"],
				"reserve": class_data["reserve"],
				"range": class_data["range"],
				"rarity": ["Common", "Uncommon", "Rare", "Epic", "Legendary"][variant - 1]
			})
	return result

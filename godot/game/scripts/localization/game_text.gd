class_name GameText
extends RefCounted

## English source catalog for Mythbounds gameplay UI. Stable keys keep the
## runtime independent from CubeForge's Polish authoring interface and allow
## Godot Translation resources to replace this catalog later.

const EN := {
	"ui.brand": "MYTHBOUNDS",
	"ui.journal.title": "ADVENTURER JOURNAL",
	"ui.tab.character": "CHARACTER",
	"ui.tab.equipment": "EQUIPMENT",
	"ui.tab.professions": "PROFESSIONS",
	"ui.close": "CLOSE  [P / ESC]",
	"ui.character.overview": "CHARACTER OVERVIEW",
	"ui.professions.all": "ALL PROFESSIONS",
	"ui.professions.shared_note": "Every profession is available to every class. Progress is saved with your character.",
	"ui.professions.available": "AVAILABLE TO ALL CLASSES",
	"ui.professions.known_actions": "KNOWN ACTIONS",
	"ui.professions.known_recipes": "KNOWN RECIPES",
	"ui.professions.next_unlocks": "NEXT UNLOCKS",
	"ui.professions.none_actions": "No actions learned yet.",
	"ui.professions.none_recipes": "No verified recipes learned yet.",
	"ui.professions.none_future": "All available entries have been learned.",
	"ui.professions.station_note": "Recipes are crafted at their matching station in the world.",
	"profession.category.gathering": "Gathering",
	"profession.category.crafting": "Crafting",
	"profession.category.secondary": "Secondary",
	"profession.rank.apprentice": "Apprentice",
	"profession.rank.journeyman": "Journeyman",
	"profession.rank.expert": "Expert",
	"profession.rank.artisan": "Artisan",
	"profession.rank.master": "Master",
	"profession.mining.name": "Mining",
	"profession.mining.description": "Find ore and stone deposits. Higher skill unlocks rarer veins in more dangerous regions.",
	"profession.herbalism.name": "Herbalism",
	"profession.herbalism.description": "Collect regional plants for potions, field dressings and future trade recipes.",
	"profession.fishing.name": "Fishing",
	"profession.fishing.description": "Fish at rivers, ponds and magical waters. Better waters require more experience.",
	"profession.first_aid.name": "First Aid",
	"profession.first_aid.description": "Turn cloth and herbs into bandages. Every class can learn and improve First Aid.",
	"profession.alchemy.name": "Alchemy",
	"profession.alchemy.description": "Brew healing and utility potions from herbs, water and magical reagents.",
	"profession.blacksmithing.name": "Blacksmithing",
	"profession.blacksmithing.description": "Forge weapons and armor at a workbench, forge or village anvil.",
	"action.wydobadz_miedz.name": "Copper Deposit",
	"action.wydobadz_zelazo.name": "Iron Deposit",
	"action.wydobadz_zloto.name": "Gold Vein",
	"action.wydobadz_krysztal.name": "Mana Crystal",
	"action.zbierz_srebrnik.name": "Meadow Silverleaf",
	"action.zbierz_ognisty_kwiat.name": "Firebloom",
	"action.zbierz_nocny_lisc.name": "Nightleaf",
	"action.zbierz_serce_puszczy.name": "Heart of the Wild",
	"action.low_lakowy.name": "Meadow Fishing Spot",
	"action.low_rzeczny.name": "River Fishing Spot",
	"action.low_gleboki.name": "Deep Fishing Spot",
	"action.low_magiczny.name": "Arcane Fishing Spot",
	"action.opatrz_rany.name": "Dress Wounds",
	"recipe.bandaz_z_lnu.name": "Linen Bandage",
	"recipe.prosty_bandaz.name": "Simple Bandage",
	"recipe.mocny_bandaz.name": "Heavy Bandage",
	"recipe.opatrunek_polowy.name": "Field Dressing",
	"recipe.mikstura_z_srebrnika.name": "Silverleaf Potion",
	"recipe.mala_mikstura_leczenia.name": "Minor Healing Potion",
	"recipe.eliksir_pospiechu.name": "Haste Elixir",
	"recipe.eliksir_many.name": "Mana Elixir",
	"recipe.miecz_z_galezi.name": "Branch Sword",
	"recipe.kostur_z_galezi.name": "Branch Staff",
	"recipe.miedziany_sztylet.name": "Copper Dagger",
	"recipe.zelazny_miecz.name": "Iron Sword",
	"recipe.zloty_mlot.name": "Golden Hammer",
	"recipe.amulet_zloto_i_len.name": "Golden Linen Amulet",
	"recipe.amulet_straznika_gaju_kowalstwo.name": "Grove Guardian Amulet",
	"recipe.totem_srebrnego_laka_kowalstwo.name": "Silver Meadow Totem",
	"recipe.karwasze_runicznego_szlaku_kowalstwo.name": "Runic Trail Bracers",
	"recipe.pierscien_kamiennego_szlaku_kowalstwo.name": "Stone Trail Ring",
	"item.galaz.name": "Branch",
	"item.srebrnik_lakowy.name": "Meadow Silverleaf",
	"item.material_lniany.name": "Linen Cloth",
	"item.fiolka_wody.name": "Water Flask",
	"item.ruda_miedzi.name": "Copper Ore",
	"item.ruda_zelaza.name": "Iron Ore",
	"item.ruda_zlota.name": "Gold Ore",
	"item.rdzen_straznika.name": "Guardian Core",
	"item.drewniany_miecz.name": "Wooden Sword",
	"item.kostur_poczatkujacego.name": "Initiate Staff",
	"item.bandaz_lniany.name": "Linen Bandage",
	"item.mala_ryba.name": "Small Fish",
	"item.mikstura_leczenia.name": "Healing Potion",
	"item.eliksir_pospiechu.name": "Hourlong Haste Elixir",
	"item.amulet_zloty_lniany.name": "Golden Linen Amulet",
	"item.amulet_straznika_gaju.name": "Grove Guardian Amulet",
	"item.totem_srebrnego_laka.name": "Silver Meadow Totem",
	"item.karwasze_runicznego_szlaku.name": "Runic Trail Bracers",
	"item.pierscien_kamiennego_szlaku.name": "Stone Trail Ring",
	"item.kaptur_zwiadowcy_miry.name": "Mira's Scout Hood",
	"item.pancerz_kamiennego_zuka.name": "Stone Beetle Carapace",
	"item.buty_purrianskiego_tropiciela.name": "Purrian Tracker Boots",
	"item.nogawice_zielonego_szlaku.name": "Green Trail Leggings",
	"creature.lesny_slime.name": "Forest Slime",
	"creature.kamienny_zuk.name": "Stone Beetle",
	"creature.pradawny_straznik.name": "Ancient Guardian",
}


static func get_text(key: String, fallback: String = "") -> String:
	if EN.has(key):
		return str(EN[key])
	if not fallback.is_empty():
		return fallback
	return humanize_key(key)


static func humanize_key(key: String) -> String:
	var value := key.get_slice(".", maxi(0, key.get_slice_count(".") - 2))
	if value in ["name", "description"] and key.get_slice_count(".") >= 2:
		value = key.get_slice(".", key.get_slice_count(".") - 2)
	return value.replace("_", " ").capitalize()


static func profession_name(profession_id: String) -> String:
	return get_text("profession.%s.name" % profession_id, humanize_key(profession_id))


static func unlock_name(unlock: Dictionary) -> String:
	return get_text(str(unlock.get("name_key", "")), humanize_key(str(unlock.get("id", ""))))


static func creature_name(creature_id: String) -> String:
	return get_text("creature.%s.name" % creature_id, humanize_key(creature_id))

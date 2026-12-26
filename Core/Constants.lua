CraftWarn = {}
local CW = CraftWarn

--- What new players start with. These are also the names in the saved settings, so they have to stay the same.
CW.DEFAULTS = {
	enableSpecStatWarning = true,
	enableSpecStatMatch = false,
	enableNoPrimaryStatInfo = false, -- also for items without an armor type
	enableArmorTypeWarning = true,
	enableArmorTypeMatch = false,
	enableWeaponTypeWarning = true,
	enableEmbellishmentInfo = true,
	autoOpenLastRecipe = true,
	forgetOnBack = false,
	forgetOnPlace = false,
	showLoadedMessage = false,
}

--- The same for the options window.
CW.WINDOW_DEFAULTS = {
	size = 100, -- percent
	rememberPosition = false,
	lockPosition = false,
}

--- How the rows on the order form look.
CW.ROW_STYLES = {
	warning = { icon = "Interface\\RaidFrame\\ReadyCheck-NotReady", color = { 1, 0.23, 0.19 }, tint = { 1, 1, 1 } },
	match = { icon = "Interface\\RaidFrame\\ReadyCheck-Ready", color = { 0.26, 0.84, 0.26 }, tint = { 1, 1, 1 } },
	info = {
		icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
		color = { 1, 0.95, 0.8 },
		tint = { 0.86, 0.84, 0.72 },
	},
}

--- Primary stats by the number that the game uses for them. `key` is their name in C_Item.GetItemStats.
CW.PRIMARY_STATS = {
	[LE_UNIT_STAT_STRENGTH] = { key = "ITEM_MOD_STRENGTH_SHORT", name = SPELL_STAT1_NAME },
	[LE_UNIT_STAT_AGILITY] = { key = "ITEM_MOD_AGILITY_SHORT", name = SPELL_STAT2_NAME },
	[LE_UNIT_STAT_INTELLECT] = { key = "ITEM_MOD_INTELLECT_SHORT", name = SPELL_STAT4_NAME },
}
CW.PRIMARY_STAT_ORDER = { LE_UNIT_STAT_STRENGTH, LE_UNIT_STAT_AGILITY, LE_UNIT_STAT_INTELLECT }

local Armor = Enum.ItemArmorSubclass
CW.ARMOR_BY_CLASS = {
	WARRIOR = Armor.Plate,
	PALADIN = Armor.Plate,
	DEATHKNIGHT = Armor.Plate,
	HUNTER = Armor.Mail,
	SHAMAN = Armor.Mail,
	EVOKER = Armor.Mail,
	ROGUE = Armor.Leather,
	MONK = Armor.Leather,
	DRUID = Armor.Leather,
	DEMONHUNTER = Armor.Leather,
	PRIEST = Armor.Cloth,
	MAGE = Armor.Cloth,
	WARLOCK = Armor.Cloth,
}

--- Armor that every class can wear.
CW.UNIVERSAL_SLOTS = {
	INVTYPE_NECK = true,
	INVTYPE_FINGER = true,
	INVTYPE_TRINKET = true,
	INVTYPE_CLOAK = true,
	INVTYPE_HOLDABLE = true,
}

--- Slots that can have an embellished item: all but the shirt and the tabard.
CW.EQUIPMENT_SLOTS = {
	INVSLOT_HEAD,
	INVSLOT_NECK,
	INVSLOT_SHOULDER,
	INVSLOT_CHEST,
	INVSLOT_WAIST,
	INVSLOT_LEGS,
	INVSLOT_FEET,
	INVSLOT_WRIST,
	INVSLOT_HAND,
	INVSLOT_FINGER1,
	INVSLOT_FINGER2,
	INVSLOT_TRINKET1,
	INVSLOT_TRINKET2,
	INVSLOT_BACK,
	INVSLOT_MAINHAND,
	INVSLOT_OFFHAND,
}

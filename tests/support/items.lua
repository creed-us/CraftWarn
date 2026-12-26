--- Items and recipes for the specs. A recipe has the same ID as the item it makes.

local Items = {}

local WEAPON, ARMOR, PROFESSION = 2, 4, 19
local CLOTH, PLATE, SHIELD = 1, 4, 6

Items.ROBE = 11 -- cloth, Intellect
Items.BREASTPLATE = 12 -- plate, Strength
Items.POTION = 13
Items.RING = 14
Items.STAFF = 15 -- Agility or Intellect
Items.CLOAK = 16 -- Strength
Items.TRINKET = 17 -- Strength from an effect
Items.SHIELD = 18
Items.BELT = 19 -- plate, no primary stat
Items.EMBELLISHED_BOOTS = 21 -- always embellished
Items.TOOL = 23 -- for a profession
-- Always embellished, but the order form's link doesn't say so.
Items.UNIQUE_RING = 251513 -- Loa Worshiper's Band, also unique by itself
Items.EMBELLISHED_BRACERS = 239657 -- Sunfire Bracers
Items.ORE = 31 -- a reagent
Items.EMBELLISHMENT = 32 -- a reagent that embellishes

Items.EMBELLISHED_BONUS, Items.OUTDOOR_BONUS = 8960, 13555

function Items.Add(client)
	local intellect, strength = { ITEM_MOD_INTELLECT_SHORT = 10 }, { ITEM_MOD_STRENGTH_SHORT = 10 }
	client.items = {
		[Items.ROBE] = { slot = "INVTYPE_ROBE", class = ARMOR, subclass = CLOTH, stats = intellect },
		[Items.BREASTPLATE] = { slot = "INVTYPE_CHEST", class = ARMOR, subclass = PLATE, stats = strength },
		[Items.POTION] = {},
		[Items.RING] = { slot = "INVTYPE_FINGER", class = ARMOR, subclass = 0 },
		[Items.STAFF] = {
			slot = "INVTYPE_2HWEAPON",
			class = WEAPON,
			subclass = 10,
			stats = { ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_AGILITY_SHORT = 10, ITEM_MOD_STRENGTH_SHORT = 0 },
		},
		[Items.CLOAK] = { slot = "INVTYPE_CLOAK", class = ARMOR, subclass = CLOTH, stats = strength },
		[Items.TRINKET] = {
			slot = "INVTYPE_TRINKET",
			class = ARMOR,
			subclass = 0,
			tooltip = { "Trinket", "Use: Increases " .. client.words.Strength .. " by 500 for 15 sec." },
		},
		[Items.SHIELD] = { slot = "INVTYPE_SHIELD", class = ARMOR, subclass = SHIELD, stats = strength },
		[Items.BELT] = { slot = "INVTYPE_WAIST", class = ARMOR, subclass = PLATE },
		[Items.EMBELLISHED_BOOTS] = {
			slot = "INVTYPE_FEET",
			class = ARMOR,
			subclass = PLATE,
			stats = strength,
			limit = 512,
		},
		[Items.UNIQUE_RING] = { slot = "INVTYPE_FINGER", class = ARMOR, subclass = 0, isUnique = true },
		[Items.EMBELLISHED_BRACERS] = {
			slot = "INVTYPE_WRIST",
			class = ARMOR,
			subclass = CLOTH,
			stats = intellect,
		},
		[Items.TOOL] = { slot = "INVTYPE_PROFESSION_TOOL", class = PROFESSION, subclass = 0 },
		[Items.EMBELLISHMENT] = { addsBonus = Items.EMBELLISHED_BONUS },
	}
	for itemID, item in pairs(client.items) do
		if item.slot or itemID == Items.POTION then
			client.recipes[itemID] = { item = itemID }
		end
	end
	client.recipes[Items.BREASTPLATE].reagents = {
		{ itemID = Items.ORE, quantity = 5 },
		{ itemID = Items.EMBELLISHMENT, quantity = 1, isOptional = true },
	}
	client.counts[Items.ORE] = 20
end

return Items

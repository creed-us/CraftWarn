local CW = CraftWarn

--- Finds embellished items. A character can have two of them equipped.

local EMBELLISHED_LIMIT = 512 -- the ID of "Unique-Equipped: Embellished (2)" in every language
local EMBELLISHED_BONUS = 8960 -- the item bonus that sets this limit
local FIRST_BONUS = 14 -- the place of the first bonus in an item link, after their number

local counts -- { equipped, inBags }, or nil if they have to be counted again

--- Returns whether an item link has the bonus of embellished items.
local function HasEmbellishedBonus(itemLink)
	local values = { strsplit(":", itemLink:match("item:([%-%d:]+)") or "") }
	local number = tonumber(values[FIRST_BONUS - 1]) or 0
	for index = FIRST_BONUS, FIRST_BONUS + number - 1 do
		if tonumber(values[index]) == EMBELLISHED_BONUS then
			return true
		end
	end
	return false
end

function CW.IsEmbellished(itemLink)
	local itemID = C_Item.GetItemInfoInstant(itemLink)
	if CW.ALWAYS_EMBELLISHED[itemID] or HasEmbellishedBonus(itemLink) then
		return true
	end
	local _, _, _, limit = C_Item.GetItemUniquenessByID(itemLink)
	return limit == EMBELLISHED_LIMIT
end

local function Count()
	local equipped, inBags = 0, 0
	for _, slot in ipairs(CW.EQUIPMENT_SLOTS) do
		local itemLink = GetInventoryItemLink("player", slot)
		if itemLink and CW.IsEmbellished(itemLink) then
			equipped = equipped + 1
		end
	end
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local itemLink = C_Container.GetContainerItemLink(bag, slot)
			if itemLink and CW.IsEmbellished(itemLink) then
				inBags = inBags + 1
			end
		end
	end
	return { equipped = equipped, inBags = inBags }
end

--- Returns how many embellished items the player has equipped and in the bags.
function CW.CountEmbellished()
	counts = counts or Count()
	return counts.equipped, counts.inBags
end

--- Has to be called when the player's items have changed.
function CW.ForgetEmbellished()
	counts = nil
end

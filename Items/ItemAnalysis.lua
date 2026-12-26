local CW = CraftWarn

--- Compares the stat and armor type of an item with what the player uses.

local TEXT, PRIMARY_STATS, PRIMARY_STAT_ORDER = CW.TEXT, CW.PRIMARY_STATS, CW.PRIMARY_STAT_ORDER

--- Returns the primary stat of the player's specialization, or nil without one.
function CW.GetPlayerStat()
	local index = C_SpecializationInfo.GetSpecialization()
	local stat = index and select(6, C_SpecializationInfo.GetSpecializationInfo(index))
	return PRIMARY_STATS[stat] and stat or nil
end

--- Returns the armor type of the player's class.
function CW.GetPlayerArmor()
	local _, class = UnitClass("player")
	return CW.ARMOR_BY_CLASS[class]
end

function CW.GetArmorName(armor)
	return armor and C_Item.GetItemSubClassInfo(Enum.ItemClass.Armor, armor) or TEXT.unknown
end

--- Returns the primary stats that an item always gives, as an array.
local function GetPrimaryStats(itemLink)
	local stats, found = C_Item.GetItemStats(itemLink) or {}, {}
	for _, stat in ipairs(PRIMARY_STAT_ORDER) do
		if (stats[PRIMARY_STATS[stat].key] or 0) > 0 then
			found[#found + 1] = stat
		end
	end
	return found
end

--- Some trinkets give a primary stat only through an effect, which their tooltip describes. Returns whether that is so,
-- and the number that the game uses to announce changes of the tooltip.
local function HasStatProc(itemLink)
	local tooltip = C_TooltipInfo.GetHyperlink(itemLink)
	if not tooltip then
		return false
	end
	for _, line in ipairs(tooltip.lines) do
		if line.leftText and line.type ~= Enum.TooltipDataLineType.FlavorText then
			for _, stat in ipairs(PRIMARY_STAT_ORDER) do
				if line.leftText:find(PRIMARY_STATS[stat].name, 1, true) then
					return true, tooltip.dataInstanceID
				end
			end
		end
	end
	return false, tooltip.dataInstanceID
end

--- Returns what matters about an item, or nil if it can't be worn:
--   stats            its primary stats, or nil while the game is still loading them
--   hasStatProc      whether an effect gives a primary stat
--   armor            its armor type
--   universalSlot    the name of its slot, if every class can wear it
--   tooltipID        see HasStatProc
function CW.AnalyzeItem(itemLink)
	if not C_Item.IsEquippableItem(itemLink) then
		return nil
	end
	local _, _, _, slot, _, class, subclass = C_Item.GetItemInfoInstant(itemLink)
	local item = {
		armor = class == Enum.ItemClass.Armor and subclass or nil,
		universalSlot = CW.UNIVERSAL_SLOTS[slot] and (_G[slot] or TEXT.unknown) or nil,
	}
	if C_Item.IsItemDataCachedByID(itemLink) then
		item.stats = GetPrimaryStats(itemLink)
		if #item.stats == 0 and CW.db.enableNoPrimaryStatInfo then
			item.hasStatProc, item.tooltipID = HasStatProc(itemLink)
		end
	end
	return item
end

-------------------------------------------------------------------------------
-- Rows. Each is a table with the state ("warning", "match" or "info"), text and tooltip, or nil to show nothing.
-------------------------------------------------------------------------------

function CW.BuildStatRow(item)
	local expected, db = CW.GetPlayerStat(), CW.db
	if not expected or not item.stats then
		return nil
	end

	if #item.stats == 0 then
		if not db.enableNoPrimaryStatInfo then
			return nil
		elseif item.hasStatProc then
			return { state = "info", text = TEXT.statProc, tooltip = TEXT.statProcTooltip }
		elseif item.universalSlot then
			return { state = "info", text = TEXT.universal, tooltip = TEXT.universalTooltip }
		end
		return { state = "info", text = TEXT.noStat, tooltip = TEXT.noStatTooltip }
	end

	local names = {}
	for index, stat in ipairs(item.stats) do
		if stat == expected then
			return db.enableSpecStatMatch
					and { state = "match", text = PRIMARY_STATS[stat].name, tooltip = TEXT.statMatchTooltip }
				or nil
		end
		names[index] = PRIMARY_STATS[stat].name
	end
	return db.enableSpecStatWarning
			and {
				state = "warning",
				text = table.concat(names, "/"),
				tooltip = TEXT.statMismatchTooltip:format(PRIMARY_STATS[expected].name),
			}
		or nil
end

function CW.BuildArmorRow(item)
	local expected, db = CW.GetPlayerArmor(), CW.db
	if item.universalSlot then
		-- Without a stat, one row says it all: "Universal".
		local saysMore = item.stats and (#item.stats > 0 or item.hasStatProc)
		return db.enableNoPrimaryStatInfo
				and saysMore
				and { state = "info", text = item.universalSlot, tooltip = TEXT.universalTooltip }
			or nil
	end

	-- Weapons, shields and the like have no type to compare.
	local armor, types = item.armor, Enum.ItemArmorSubclass
	if not expected or not armor or armor < types.Cloth or armor > types.Plate then
		return nil
	elseif armor == expected then
		return db.enableArmorTypeMatch
				and { state = "match", text = CW.GetArmorName(armor), tooltip = TEXT.armorMatchTooltip }
			or nil
	end
	return db.enableArmorTypeWarning
			and {
				state = "warning",
				text = CW.GetArmorName(armor),
				tooltip = TEXT.armorMismatchTooltip:format(CW.GetArmorName(expected)),
			}
		or nil
end

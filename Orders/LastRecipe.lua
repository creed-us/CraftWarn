local CW = CraftWarn

--- Reopens the recipe that the player looked at last.
--
-- The order form keeps the whole order while it is hidden: recipe, reagents, commission, note and recipient. So it only
-- has to be shown again. Never fill it in from here, not even with Blizzard's own functions: whatever they create while
-- an addon calls them counts as made by the addon, and the game may then block the order or raise errors.

local TEXT = CW.TEXT
local BUTTON_SIZE = 32

local frame -- ProfessionsCustomerOrdersFrame
local button
local leftBy -- how the player left the form, if by going "back" or because the order was "placed"
local recraftItem -- the item to recraft, as it was when the player chose it, see DescribeItem

--- Returns whether the player still has all reagents that were chosen.
local function HasReagents(transaction)
	local onlyCharacter = transaction:ShouldUseCharacterInventoryOnly()
	for slot, allocations in transaction:EnumerateAllAllocations() do
		for _, allocation in allocations:Enumerate() do
			local reagent = allocation:GetReagent()
			-- What is already part of the item to recraft isn't in the bags.
			if
				not transaction:IsAllocatedAsModification(reagent, slot)
				and ProfessionsUtil.GetReagentQuantityInPossession(reagent, onlyCharacter)
					< allocation:GetQuantity()
			then
				return false
			end
		end
	end
	return true
end

--- Returns the link of an item without the player's level and specialization, which are also in it.
local function DescribeItem(itemGUID)
	local itemLink = C_Item.GetItemLinkByGUID(itemGUID)
	return itemLink and (itemLink:gsub("(item:" .. ("[^:]*:"):rep(8) .. ")%d*:%d*", "%1"))
end

--- Returns whether the item to recraft is still there and unchanged.
local function HasRecraftItem(itemGUID)
	return itemGUID ~= nil and C_Item.IsItemGUIDInInventory(itemGUID) and DescribeItem(itemGUID) == recraftItem
end

--- Returns why the player can't go on with the order in the form, or nil if nothing is in the way.
local function FindObstacle()
	local form = frame.Form
	local order = form.order
	-- Orders that were already placed have an ID.
	if order and (order.orderID or form.pendingOrderPlacement) then
		return TEXT.orderSent
	elseif not order or not order.spellID or not form.transaction then
		return TEXT.noRecipe
	elseif order.isRecraft and leftBy == "placed" then
		return TEXT.orderSent
	elseif order.isRecraft and not HasRecraftItem(form.recraftGUID) then
		return TEXT.recraftItemGone
	elseif not HasReagents(form.transaction) then
		return TEXT.reagentsGone
	end
	return nil
end

--- Returns the item to recraft or the name of the recipe.
local function GetName(form)
	return form.recraftGUID and C_Item.GetItemLinkByGUID(form.recraftGUID) or C_Spell.GetSpellName(form.order.spellID)
end

local function Reopen()
	frame.Form:Show()
	frame.BrowseOrders:Hide()
end

local function ReopenByItself()
	local db = CW.db
	if
		db.autoOpenLastRecipe
		and not (db.forgetOnBack and leftBy == "back")
		and not (db.forgetOnPlace and leftBy == "placed")
		and not FindObstacle()
	then
		Reopen()
	end
end

local function UpdateButton()
	local canReopen = not FindObstacle()
	button:SetEnabled(canReopen)
	button.Icon:SetDesaturated(not canReopen)
end

local function AddButton()
	local favorites = frame.BrowseOrders.SearchBar.FavoritesSearchButton
	button = CreateFrame("Button", nil, frame.BrowseOrders.SearchBar, "SquareIconButtonTemplate")
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	button:SetPoint("RIGHT", favorites, "LEFT", -4, 0)
	button.Icon:SetAtlas("common-dropdown-icon-back")

	button:SetScript("OnClick", function()
		if FindObstacle() then
			UpdateButton()
		else
			Reopen()
		end
	end)
	button:SetMotionScriptsWhileDisabled(true) -- so that the tooltip can say why the button is off
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip_AddHighlightLine(GameTooltip, TEXT.lastRecipe)
		GameTooltip_AddNormalLine(GameTooltip, FindObstacle() or GetName(frame.Form))
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)

	-- The player's items can change while the list is open.
	button:SetScript("OnEvent", UpdateButton)
	button:HookScript("OnShow", function(self)
		self:RegisterEvent("BAG_UPDATE_DELAYED")
		UpdateButton()
	end)
	button:HookScript("OnHide", function(self)
		self:UnregisterEvent("BAG_UPDATE_DELAYED")
	end)
	UpdateButton()
end

function CW:AddLastRecipe(ordersFrame)
	frame = ordersFrame
	local form = frame.Form
	AddButton()

	frame:HookScript("OnShow", ReopenByItself)
	form:HookScript("OnShow", function()
		leftBy = nil
	end)
	hooksecurefunc(form, "SetRecraftItemGUID", function(_, itemGUID)
		recraftItem = DescribeItem(itemGUID)
	end)
	form.BackButton:HookScript("OnClick", function()
		leftBy = "back"
	end)

	-- The answer can arrive after the window was closed, so this doesn't depend on the form.
	local events = CreateFrame("Frame")
	events:RegisterEvent("CRAFTINGORDERS_ORDER_PLACEMENT_RESPONSE")
	events:SetScript("OnEvent", function(_, _, result)
		if result == Enum.CraftingOrderResult.Ok then
			leftBy = "placed"
		end
	end)
end

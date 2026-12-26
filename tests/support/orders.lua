--- Blizzard's window for crafting orders, as far as the addon is concerned. It follows the game's addon
-- Blizzard_ProfessionsCustomerOrders of version 12.1.7: the form keeps an order after it is hidden, and is filled in before it is shown.

local Widgets = require("widgets")

local M = {}

local function Enumerate(list)
	return ipairs(list)
end

--- The chosen reagents. A recipe has reagents = { { itemID, quantity, isOptional } }.
local function NewTransaction(client, recipe, kept)
	local transaction = { madeBy = Widgets.actor, slots = {} }

	local function Allocate(slot, itemID, quantity)
		transaction.slots[slot] = {
			Enumerate = function(self)
				return Enumerate(self)
			end,
			{
				GetReagent = function()
					return { itemID = itemID }
				end,
				GetQuantity = function()
					return quantity
				end,
			},
		}
	end
	transaction.Allocate = Allocate

	for slot, reagent in ipairs(recipe.reagents or {}) do
		transaction.slots[slot] = {
			Enumerate = function(self)
				return Enumerate(self)
			end,
		}
		if kept and kept[slot] then
			Allocate(slot, kept[slot], reagent.quantity)
		elseif not reagent.isOptional and (client.counts[reagent.itemID] or 0) >= reagent.quantity then
			Allocate(slot, reagent.itemID, reagent.quantity)
		end
	end

	function transaction:EnumerateAllAllocations()
		return Enumerate(self.slots)
	end
	function transaction:ShouldUseCharacterInventoryOnly()
		return nil
	end
	function transaction:IsAllocatedAsModification(reagent, slot)
		return kept ~= nil and kept[slot] == reagent.itemID
	end
	function transaction:CreateCraftingReagentInfoTbl()
		local list = {}
		for slot, allocations in ipairs(self.slots) do
			for _, allocation in ipairs(allocations) do
				list[#list + 1] =
					{ reagent = allocation.GetReagent(), dataSlotIndex = slot, quantity = allocation.GetQuantity() }
			end
		end
		return list
	end
	return transaction
end

local function AddForm(client, frame)
	local form = Widgets.Create("Frame", nil, frame)
	form:Hide()
	form:SetPoint("TOPLEFT", 10, -60)
	form:SetSize(815, 480)
	table.insert(client.frames, form)
	form.BackButton = Widgets.Create("Button", nil, form)
	form.FavoriteButton = Widgets.Create("CheckButton", nil, form)
	form.FavoriteButton:SetSize(20, 18)
	form.FavoriteButton:SetPoint("TOPRIGHT", -300, -15)

	function form:Init(order)
		order.madeBy = Widgets.actor
		self.order, self.transaction, self.recraftGUID, self.pendingOrderPlacement = order, nil, nil, false
		self.commission = 0
		if order.spellID then
			self:InitSchematic()
		end
	end

	function form:InitSchematic()
		local recipe = assert(client.recipes[self.order.spellID])
		local owned = self.recraftGUID and client.owned[self.recraftGUID]
		self.transaction = NewTransaction(client, recipe, owned and owned.reagents)
		self:UpdateListOrderButton()
		self:UpdateListOrderButton()
	end

	function form:SetRecraftItemGUID(guid)
		self.order.spellID, self.recraftGUID = client.owned[guid].recipe, guid
		self:InitSchematic()
	end

	function form:UpdateListOrderButton() end

	function form:ListOrder()
		self.pendingOrderPlacement = true
		self:UpdateListOrderButton()
	end

	form:SetScript("OnShow", function(self)
		self:RegisterEvent("CRAFTINGORDERS_ORDER_PLACEMENT_RESPONSE")
	end)
	form:SetScript("OnHide", function(self)
		self:UnregisterEvent("CRAFTINGORDERS_ORDER_PLACEMENT_RESPONSE")
	end)
	form:SetScript("OnEvent", function(self, _, result)
		self.pendingOrderPlacement = false
		self:UpdateListOrderButton()
		if result == Enum.CraftingOrderResult.Ok then
			self:Hide()
			frame:SelectMode(frame.MyOrders)
		end
	end)
	return form
end

function M.Add(client, Link)
	local frame = Widgets.Create("Frame", "ProfessionsCustomerOrdersFrame", UIParent)
	frame:Hide()
	frame:SetPoint("TOPLEFT", 100, -100)
	frame:SetSize(825, 568)
	frame.BrowseOrders, frame.MyOrders = Widgets.Create("Frame", nil, frame), Widgets.Create("Frame", nil, frame)
	frame.MyOrders:Hide()
	local searchBar = Widgets.Create("Frame", nil, frame.BrowseOrders)
	frame.BrowseOrders.SearchBar = searchBar
	searchBar.FavoritesSearchButton = Widgets.Create("Button", nil, searchBar)
	searchBar.FavoritesSearchButton:SetSize(32, 32)
	searchBar.FavoritesSearchButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 200, -40)
	frame.Form = AddForm(client, frame)
	local form = frame.Form

	function frame:ShowCurrentPage()
		form:Hide()
		self.currentPage:Show()
	end
	function frame:SelectMode(selected)
		form:Hide()
		for _, page in ipairs({ self.BrowseOrders, self.MyOrders }) do
			page:SetShown(page == selected)
		end
		self.currentPage = selected
	end
	frame:SetScript("OnShow", function(self)
		self:SelectMode(self.BrowseOrders)
		self:ShowCurrentPage()
	end)
	form.BackButton:SetScript("OnClick", function()
		frame:ShowCurrentPage()
	end)

	ProfessionsUtil = {
		GetReagentQuantityInPossession = function(reagent)
			return client.counts[reagent.itemID] or 0
		end,
	}
	-- The item is a link with the bonuses of the chosen reagents. Bonuses that an item always has are missing in it.
	C_TradeSkillUI = {
		GetRecipeOutputItemData = function(spellID, reagents)
			client.outputs = (client.outputs or 0) + 1
			local recipe = client.recipes[spellID]
			local bonuses = {}
			for _, info in ipairs(reagents or {}) do
				local bonus = client.items[info.reagent.itemID] and client.items[info.reagent.itemID].addsBonus
				bonuses[#bonuses + 1] = bonus
			end
			return { hyperlink = Link(recipe.item, unpack(bonuses)) }
		end,
	}

	local function OpenForm(order)
		if form:IsShown() then
			client.GoBack() -- all orders are opened from a list
		end
		form:Init(order)
		form:Show()
		frame.currentPage:Hide()
	end

	-- What the player does. ----------------------------------------------------

	function client.Open()
		frame:Show()
		client.RunTimers()
	end
	function client.Close()
		frame:Hide()
		client.RunTimers()
	end
	function client.PickRecipe(spellID, unusableBOP)
		OpenForm({
			spellID = spellID,
			itemID = client.recipes[spellID].item,
			isRecraft = false,
			unusableBOP = unusableBOP,
		})
		client.RunTimers()
	end
	--- Starts a recraft. Without an item, the player leaves its slot empty.
	function client.PickRecraft(guid)
		OpenForm({ isRecraft = true })
		if guid then
			form:SetRecraftItemGUID(guid)
		end
		client.RunTimers()
	end
	--- Chooses the reagent of a slot, or removes it without an item.
	function client.PickReagent(slot, itemID)
		if itemID then
			form.transaction.Allocate(slot, itemID, 1)
		else
			table.remove(form.transaction.slots[slot], 1)
		end
		form:UpdateListOrderButton()
		client.RunTimers()
	end
	--- Places the order. The server answers with `result`, or with nothing yet if it is nil.
	function client.PlaceOrder(result)
		form:ListOrder()
		if result then
			client.Fire("CRAFTINGORDERS_ORDER_PLACEMENT_RESPONSE", result)
		end
		client.RunTimers()
	end
	--- Looks at an order that was already placed.
	function client.ViewOrder(orderID, spellID)
		OpenForm({ orderID = orderID, spellID = spellID, isRecraft = false })
		client.RunTimers()
	end
	function client.GoBack()
		form.BackButton:PlayerClicks()
		client.RunTimers()
	end

	--- Returns the texts of the rows on the form, separated by " | ".
	function client.Rows()
		local rows = {}
		local function Collect(parent)
			for _, child in ipairs(parent.children or {}) do
				if child.icon and child.text and child:IsVisible() then
					rows[#rows + 1] = child.text:GetText()
				end
				Collect(child)
			end
		end
		Collect(form)
		return table.concat(rows, " | ")
	end
end

return M

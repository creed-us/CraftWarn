local CW = CraftWarn

--- Craftable items that are always embellished. The link of an item that hasn't been crafted yet doesn't say so, and the
-- game has no function for it.

local ITEMS = {
	-- Dragonflight
	190519, -- Allied Chestplate of Generosity
	190522, -- Infurious Helm of Vengeance
	190523, -- Frostfire Legguards of Preparation
	190526, -- Allied Wristguard of Companionship
	191623, -- Unstable Frostfire Belt
	191985, -- Infurious Warboots of Impunity
	192081, -- Shield of the Hearth
	193001, -- Elemental Lariat
	193002, -- Choker of Shielding
	193451, -- Slimy Expulsion Boots
	193452, -- Toxic Thorn Footwraps
	193453, -- Allied Heartwarming Fur Coat
	193454, -- Old Spirit's Wristwraps
	193455, -- Infurious Footwraps of Indemnity
	193456, -- Infurious Spirit's Hood
	193457, -- String of Spiritual Knick-Knacks
	193458, -- Snowball Makers
	193459, -- Ancestor's Dew Drippers
	193460, -- Venom-Steeped Stompers
	193461, -- Infurious Boots of Reprieve
	193462, -- Infurious Chainhelm Protector
	193463, -- Wind Spirit's Lasso
	193464, -- Allied Legguards of Sansok Khan
	193465, -- Scale Rein Grips
	193466, -- Acidic Hailstone Treads
	193494, -- Flaring Cowl
	193495, -- Savage Bow
	193496, -- Witherrot Tome
	193512, -- Chronocloth Sash
	193513, -- Infurious Binding of Gesticulation
	193520, -- Azureweave Mantle
	193521, -- Hood of Surging Time
	193524, -- Infurious Legwraps of Possibility
	193525, -- Azureweave Slippers
	193526, -- Amice of the Blue
	193527, -- Chronocloth Gloves
	193530, -- Allied Wristguards of Time Dilation
	193531, -- Blue Dragon Rider's Robe
	193532, -- Blue Dragon Soles
	193535, -- Bronze Dragon Rider's Wraps
	193536, -- Azureweave Robe
	193537, -- Chronocloth Leggings
	194894, -- Weathered Explorer's Stave
	204401, -- Spore Keeper's Baton
	204704, -- Adaptive Dracothyst Armguards
	204706, -- Spore Colony Shoulderguards
	205025, -- Undulating Sporecloak
	205046, -- Shadowed Razing Annihilator
	205168, -- Shadowed Impact Buckler
	210646, -- Flourishing Dream Helm
	-- The War Within
	215133, -- Binding of Binding
	215134, -- Fractured Gemstone Locket
	219489, -- Waders of the Unifying Flame
	219492, -- Sanctified Torchbearer's Grips
	219501, -- Vambraces of Deepening Darkness
	219502, -- Adrenal Surge Clasp
	219507, -- Smoldering Pollen Hauberk
	219508, -- Reinforced Setae Flyers
	219509, -- Busy Bee's Buckle
	219511, -- Rook Feather Wristwraps
	219512, -- Weathered Stormfront Vest
	219513, -- Roiling Thunderstrike Talons
	222807, -- Grips of the Woven Dawn
	222808, -- Treads of the Woven Dawn
	222809, -- Gloves of the Woven Dusk
	222810, -- Slippers of the Woven Dusk
	-- Midnight
	239657, -- Sunfire Bracers
	239658, -- Sunfire Cloak
	239659, -- Sunfire Treads
	239660, -- Arcanoweave Bracers
	239661, -- Arcanoweave Cloak
	239662, -- Arcanoweave Treads
	239663, -- Sunfire Sash
	239664, -- Arcanoweave Cord
	241139, -- Thalassian Phoenix Torque
	241140, -- Signet of Azerothian Blessings
	241340, -- Magister's Alchemist Stone
	244463, -- Murder Row Fleet Feet
	244472, -- Knight-Commander's Palisade
	244601, -- World Tree Rootwraps
	244602, -- Ranger-General's Grips
	244605, -- Axe-Flingin' Bands
	244606, -- Hexwoven Strand
	244609, -- World Tender's Trunkplate
	244610, -- World Tender's Rootslippers
	244611, -- World Tender's Barkclasp
	244612, -- Row Walker's Deflectors
	244613, -- Row Walker's Insurance
	244614, -- Row Walker's Swiftgrips
	244679, -- Murder Row Fishhook
	246304, -- Darkmoon Dominion: Hunt
	246305, -- Darkmoon Dominion: Blood
	246306, -- Darkmoon Dominion: Rot
	246307, -- Darkmoon Dominion: Void
	251073, -- Voidstone Shielding Array
	251513, -- Loa Worshiper's Band
}

CW.ALWAYS_EMBELLISHED = {} -- [itemID] = true
for _, itemID in ipairs(ITEMS) do
	CW.ALWAYS_EMBELLISHED[itemID] = true
end

local addonName, addon = ...
---@type MiniFramework
local mini = addon.Framework
---@class Db
local dbDefaults = {
	Version = 10,

	---@type table<string, {SpecId: number?, LastSeen: number?, LastAttempt: number?}>
	SpecCache = {},

	GroupEnabled = true,
	AlliesEnabled = true,
	EnemiesEnabled = true,
	GuildEnabled = true,
	NpcsEnabled = false,
	PetsEnabled = false,
	OwnPetEnabled = false,
	FriendsEnabled = true,
	RecentAlliesEnabled = true,
	PvPEnabled = true,
	ArenaOnlyEnabled = false,

	FriendlyTankEnabled = true,
	FriendlyHealerEnabled = true,
	FriendlyDpsEnabled = true,

	EnemyTankEnabled = true,
	EnemyHealerEnabled = true,
	EnemyDpsEnabled = true,

	FriendlyClassIcons = false,
	FriendlySpecIcons = true,
	FriendlyTextureIcons = false,
	FriendlyRoleIcons = false,

	EnemyClassIcons = false,
	EnemySpecIcons = true,
	EnemyTextureIcons = false,
	EnemyRoleIcons = false,

	EnemyRedEnabled = true,

	EnableDistanceFading = false,

	FriendlyIconWidth = 50,
	FriendlyIconHeight = 50,

	EnemyIconWidth = 50,
	EnemyIconHeight = 50,

	FriendlyOffsetX = 0,
	FriendlyOffsetY = 20,

	EnemyOffsetX = 0,
	EnemyOffsetY = 20,

	IconTexture = "plunderstorm-glues-logoarrow",
	IconRotation = 0,

	IconClassColors = true,
	IconDesaturated = true,

	FriendlyBackgroundEnabled = true,
	EnemyBackgroundEnabled = true,
	FriendlyBackgroundPadding = 1,
	EnemyBackgroundPadding = 1,

	FriendlyIconShape = "square",
	EnemyIconShape = "square",
	FriendlyBorderEnabled = true,
	EnemyBorderEnabled = true,

	TargetGlowEnabled = false,
	-- White leaves the glow art its own colour.
	TargetGlowColor = { R = 1, G = 1, B = 1, A = 1 },

	PetIconScale = 0.5,
}

local M = {
	DbDefaults = dbDefaults,
	Panels = {},
}
addon.Config = M

-- The chain below only steps whole versions up to ours, so anything else would never end.
local function CanMigrate(version)
	if version == nil then
		return true
	end

	return type(version) == "number" and version % 1 == 0 and version >= 1 and version <= dbDefaults.Version
end

local function GetAndUpgradeDb()
	-- Read before any fetch, because a bare GetSavedVars publishes an empty table to the global.
	local isFirstLogin = _G[addonName .. "DB"] == nil

	if isFirstLogin then
		return mini:GetSavedVars(dbDefaults)
	end

	-- Unmerged, so each step branches on the version the profile was actually saved at.
	local vars = mini:GetSavedVars()

	if not CanMigrate(vars.Version) then
		return mini:GetSavedVars(dbDefaults)
	end

	while vars.Version ~= dbDefaults.Version do
		if not vars.Version or vars.Version == 1 then
			-- sorry folks, you'll have to reconfigure
			-- made some breaking changes from v1 to 2
			vars = mini:ResetSavedVars(dbDefaults)
			vars.Version = 2
		elseif vars.Version == 2 then
			vars.BackgroundPadding = nil

			vars.Version = 3
		elseif vars.Version == 3 then
			vars.FriendsEnabled = vars.FriendIconsEnabled
			vars.FriendIconsEnabled = nil

			vars.Version = 4
		elseif vars.Version == 4 then
			vars.FriendIconTexture = nil
			vars.GuildIconTexture = nil
			vars.PetIconTexture = nil

			vars.Version = 5
		elseif vars.Version == 5 then
			vars.FriendlyClassIcons = vars.ClassIcons
			vars.FriendlySpecIcons = vars.SpecIcons
			vars.FriendlyTextureIcons = vars.TextureIcons
			vars.FriendlyRoleIcons = vars.RoleIcons

			vars.EnemyClassIcons = vars.ClassIcons
			vars.EnemySpecIcons = vars.SpecIcons
			vars.EnemyTextureIcons = vars.TextureIcons
			vars.EnemyRoleIcons = vars.RoleIcons

			vars.ClassIcons = nil
			vars.SpecIcons = nil
			vars.TextureIcons = nil
			vars.RoleIcons = nil

			vars.Version = 6
		elseif vars.Version == 6 then
			vars.FriendlBackgroundEnabled = vars.BackgroundEnabled
			vars.EnemyBackgroundEnabled = vars.BackgroundEnabled
			vars.BackgroundEnabled = nil
			vars.EveryoneEnabled = nil

			vars.Version = 7
		elseif vars.Version == 7 then
			vars.FriendlyIconWidth = vars.IconWidth
			vars.FriendlyIconHeight = vars.IconHeight
			vars.FriendlyOffsetX = vars.OffsetX
			vars.FriendlyOffsetY = vars.OffsetY
			vars.FriendlyBackgroundPadding = vars.BackgroundPadding

			vars.EnemyIconWidth = vars.IconWidth
			vars.EnemyIconHeight = vars.IconHeight
			vars.EnemyOffsetX = vars.OffsetX
			vars.EnemyOffsetY = vars.OffsetY
			vars.EnemyBackgroundPadding = vars.BackgroundPadding

			vars.IconWidth = nil
			vars.IconHeight = nil
			vars.OffsetX = nil
			vars.OffsetY = nil
			vars.BackgroundPadding = nil

			vars.Version = 8
		elseif vars.Version == 8 then
			vars.FriendlyIconShape = dbDefaults.FriendlyIconShape
			vars.EnemyIconShape = dbDefaults.EnemyIconShape
			vars.FriendlyBorderEnabled = dbDefaults.FriendlyBorderEnabled
			vars.EnemyBorderEnabled = dbDefaults.EnemyBorderEnabled

			vars.Version = 9
		elseif vars.Version == 9 then
			-- Players who turned off both friend and guild markers likely want this one off too.
			local guild = vars.GuildEnabled
			local friends = vars.FriendsEnabled

			if guild == nil then
				guild = dbDefaults.GuildEnabled
			end

			if friends == nil then
				friends = dbDefaults.FriendsEnabled
			end

			vars.RecentAlliesEnabled = guild or friends

			vars.Version = 10
		end
	end

	-- Fill anything the chain left unset, so a step that read a key its profile never had lands on
	-- the default instead of nil.
	return mini:GetSavedVars(dbDefaults)
end

function M:Init()
	-- A styled button clashes with the stock Blizzard art around it in the settings screen.
	mini:SetCustomStyling(true, { Button = false })

	addon.DB = GetAndUpgradeDb()

	local mainPanel = M.Panels.Main:Build()
	local category = mini:AddCategory(mainPanel)

	if not category then
		return
	end

	local rolesPanel = M.Panels.Roles:Build()
	mini:AddSubCategory(category, rolesPanel)

	local texturePanel = M.Panels.CustomTexture:Build()
	mini:AddSubCategory(category, texturePanel)

	local specialPanel = M.Panels.SpecialIcons:Build()
	mini:AddSubCategory(category, specialPanel)

	mini:RegisterSlashCommand(category, mainPanel, {
		"/minimarkers",
		"/minim",
		"/mm",
	})
end

-- UnitIsInMyGuild can match a player from another guild who shares a first name with a
-- guildmate, so the guild marker also needs the two guild names to agree.

local fw = require("TestFramework")
local Nameplates = require("Nameplates")

local UNIT = Nameplates.UNIT
local GUILD_TEXTURE = "Interface\\AddOns\\MiniMarkers\\Textures\\Guild.tga"

fw.describe("MiniMarkers - the guild marker", function()
	local env

	---@param unitGuild string?
	local function SetGuilds(unitGuild)
		_G.UnitIsInMyGuild = function()
			return true
		end

		_G.GetGuildInfo = function(unit)
			if unit == "player" then
				return "Home Guild"
			end

			return unitGuild
		end
	end

	local function Texture()
		local icon = env.Icon(UNIT)
		return icon and icon:GetTexture()
	end

	fw.before_each(function()
		env = Nameplates.Build()
		env.Db.FriendlySpecIcons = false
		env.Db.FriendlyTextureIcons = true
		env.Db.GuildEnabled = true
	end)

	fw.it("marks a guildmate whose guild name matches", function()
		SetGuilds("Home Guild")

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.eq(Texture(), GUILD_TEXTURE, "the guild marker")
	end)

	fw.it("leaves the guild marker off a unit whose guild name differs", function()
		SetGuilds("Other Guild")

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.truthy(Texture() ~= GUILD_TEXTURE, "UnitIsInMyGuild alone is not enough")
	end)

	fw.it("keeps the guild marker while the unit's guild name has not loaded", function()
		SetGuilds(nil)

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.eq(Texture(), GUILD_TEXTURE, "an unknown name does not strip a guildmate")
	end)

	fw.it("keeps the guild marker when the unit's guild name is secret", function()
		SetGuilds("Secret Guild")
		Nameplates.MarkSecret("Secret Guild")

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.eq(Texture(), GUILD_TEXTURE, "a name that cannot be compared does not strip a guildmate")
	end)
end)

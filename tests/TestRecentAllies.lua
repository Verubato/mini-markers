-- C_RecentAllies only exists on retail, so the marker has to stay quiet on every other client.

local fw = require("TestFramework")
local Nameplates = require("Nameplates")

local UNIT = Nameplates.UNIT
local RECENT_ALLY_TEXTURE = "Interface\\AddOns\\MiniMarkers\\Textures\\RecentAlly.tga"

fw.describe("MiniMarkers - the recent ally marker", function()
	local env

	---@param isAlly boolean
	local function SetRecentAlly(isAlly)
		_G.C_RecentAllies = {
			IsSystemEnabled = function()
				return true
			end,
			IsRecentAllyByGUID = function(guid)
				return isAlly and guid == _G.UnitGUID(UNIT)
			end,
		}
	end

	local function Texture()
		local icon = env.Icon(UNIT)
		return icon and icon:GetTexture()
	end

	fw.before_each(function()
		env = Nameplates.Build()
		env.Db.FriendlySpecIcons = false
		env.Db.FriendlyTextureIcons = true
		env.Db.RecentAlliesEnabled = true
	end)

	fw.it("marks a recent ally", function()
		SetRecentAlly(true)

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.eq(Texture(), RECENT_ALLY_TEXTURE, "the recent ally marker")
	end)

	fw.it("leaves the recent ally marker off a unit that is not one", function()
		SetRecentAlly(false)

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.truthy(Texture() ~= RECENT_ALLY_TEXTURE, "not a recent ally")
	end)

	fw.it("leaves the recent ally marker off while the option is disabled", function()
		SetRecentAlly(true)
		env.Db.RecentAlliesEnabled = false

		env.Plate(UNIT)
		env.Add(UNIT)

		fw.truthy(Texture() ~= RECENT_ALLY_TEXTURE, "the option is off")
	end)

	fw.it("does not ask about a guid the client will not hand over", function()
		SetRecentAlly(true)

		env.Plate(UNIT)
		Nameplates.MarkSecret(_G.UnitGUID(UNIT))

		_G.C_RecentAllies.IsRecentAllyByGUID = function()
			error("asked about a secret guid")
		end

		fw.no_error(function()
			env.Add(UNIT)
		end, "a unit whose guid is secret")

		fw.truthy(Texture() ~= RECENT_ALLY_TEXTURE, "a secret guid is not a recent ally")
	end)

	fw.it("lets the guild marker win over the recent ally marker", function()
		local unitIsInMyGuild, getGuildInfo = _G.UnitIsInMyGuild, _G.GetGuildInfo

		SetRecentAlly(true)
		env.Db.GuildEnabled = true
		_G.UnitIsInMyGuild = function()
			return true
		end
		_G.GetGuildInfo = function()
			return "Home Guild"
		end

		env.Plate(UNIT)
		env.Add(UNIT)

		_G.UnitIsInMyGuild, _G.GetGuildInfo = unitIsInMyGuild, getGuildInfo

		fw.eq(Texture(), "Interface\\AddOns\\MiniMarkers\\Textures\\Guild.tga", "a guildmate who is also a recent ally")
	end)

	fw.it("does nothing on a client without C_RecentAllies", function()
		_G.C_RecentAllies = nil

		env.Plate(UNIT)

		fw.no_error(function()
			env.Add(UNIT)
		end, "a client without the api")

		fw.truthy(Texture() ~= RECENT_ALLY_TEXTURE, "no api, no marker")
	end)
end)

_G.C_RecentAllies = nil

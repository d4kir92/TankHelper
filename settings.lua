local _, TankHelper = ...
local thset = nil
local DEFAULT_WIDTH = 700
local MIN_WIDTH = 580
local DEFAULT_HEIGHT = 580
function TankHelper:UpdateColors(frame)
	if THTAB["BGColor_R"] == nil then TankHelper:SetColor("BGColor", 0, 0, 0, 0.4) end
	if THTAB["BRColor_R"] == nil then TankHelper:SetColor("BRColor", 0, 0, 0, 0.2) end
	local r1, g1, b1, a1 = TankHelper:GetColor("BRColor", "UpdateColors")
	local r2, g2, b2, a2 = TankHelper:GetColor("BGColor", "UpdateColors")
	if frame then
		if frame.IsMouseOver == nil then
			TankHelper:ERR("TankHelper:UpdateColors(frame) => IsMouseOver missing")
			return
		end

		if frame:IsMouseOver() and a1 < 0.15 then a1 = 0.15 end
		if frame.tBRl and frame.tBRr and frame.tBRt and frame.tBRb then
			frame.tBRl:SetColorTexture(r1, g1, b1, a1)
			frame.tBRr:SetColorTexture(r1, g1, b1, a1)
			frame.tBRt:SetColorTexture(r1, g1, b1, a1)
			frame.tBRb:SetColorTexture(r1, g1, b1, a1)
		end

		if frame.tBG then frame.tBG:SetColorTexture(r2, g2, b2, a2) end
	end
end

function TankHelper:GetLang()
	return self:GetLanguage()
end

function TankHelper:ToggleSettings()
	if thset == nil then return end
	thset:Toggle()
end

local function UpdateAllColors()
	TankHelper:UpdateColors(THCockpit)
	TankHelper:UpdateColors(THWorldMarkers)
	TankHelper:UpdateColors(THTargetMarkers)
	TankHelper:UpdateColors(THExtras)
end

local function GetCollapsed(key)
	if key == nil then return nil end
	if type(THTAB) ~= "table" then return nil end
	if type(THTAB["COLLAPSED"]) ~= "table" then return nil end
	return THTAB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil then return end
	if type(THTAB) ~= "table" then return end
	if type(THTAB["COLLAPSED"]) ~= "table" then THTAB["COLLAPSED"] = {} end
	if collapsed then
		THTAB["COLLAPSED"][key] = true
	else
		THTAB["COLLAPSED"][key] = nil
	end
end

local function AddPage(key, label, navIcon, navSection)
	thset:AddCategory({
		["label"] = label or ("LID_" .. key),
		["key"] = key,
		["search"] = key,
		["level"] = 1,
		["navIcon"] = navIcon,
		["navSection"] = navSection
	})
end

local function AddCheckbox(key, default, func, added, tooltip)
	local value = THTAB[key]
	if value == nil then value = default end
	return thset:AddCheckbox({
		["label"] = "LID_" .. key,
		["tooltip"] = tooltip,
		["search"] = key,
		["value"] = value,
		["added"] = added,
		["func"] = function(newValue)
			THTAB[key] = newValue
			if func then func() end
		end
	})
end

local function AddSlider(key, default, min, max, step, decimals, func, added)
	return thset:AddSlider({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = TankHelper:GetConfig(key, default),
		["added"] = added,
		["min"] = min,
		["max"] = max,
		["step"] = step,
		["decimals"] = decimals,
		["func"] = function(value)
			THTAB[key] = value
			if func then func() end
		end
	})
end

local function AddColorPicker(key, default, func, added, hasOpacity, tooltip)
	if THTAB[key .. "_R"] == nil then TankHelper:SetColor(key, default.R, default.G, default.B, default.A) end
	local r, g, b, a = TankHelper:GetColor(key, "AddColorPicker")
	return thset:AddColorPicker({
		["label"] = "LID_" .. key,
		["tooltip"] = tooltip,
		["search"] = key,
		["added"] = added,
		["hasOpacity"] = hasOpacity,
		["value"] = {
			["r"] = r,
			["g"] = g,
			["b"] = b,
			["a"] = a
		},
		["func"] = function(newR, newG, newB, newA)
			TankHelper:SetColor(key, newR, newG, newB, newA)
			if func then func() end
		end
	})
end

local function AddMarkerIconDropdown(key, default)
	local choices = {}
	for index = 1, 8 do
		tinsert(choices, {
			["value"] = index,
			["label"] = TankHelper:GetRaidIconText(index) .. " " .. (_G["RAID_TARGET_" .. index] or index)
		})
	end

	return thset:AddDropdown({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = TankHelper:GetConfig(key, default),
		["choices"] = choices,
		["func"] = function(value)
			THTAB[key] = value
			TankHelper:UpdateTankHealerMarkerButton()
		end
	})
end

local function IsTransparentBlack(key)
	return THTAB[key .. "_R"] == 0 and THTAB[key .. "_G"] == 0 and THTAB[key .. "_B"] == 0 and THTAB[key .. "_A"] == 0
end

local function ShowWhatsNewSafe()
	if InCombatLockdown() then
		TankHelper:After(3, ShowWhatsNewSafe, "WhatsNewCombat")
		return
	end

	if TankHelper.WhatsNew then TankHelper.WhatsNew:ShowIfNew() end
end

function TankHelper:InitSettings()
	THTAB["MMBTNTAB"] = THTAB["MMBTNTAB"] or {}
	if THTAB["MMBTN"] == nil then THTAB["MMBTN"] = TankHelper:GetWoWBuild() ~= "RETAIL" end
	if THTAB["LANGUAGE"] == nil and THTAB["showtranslation"] == false then THTAB["LANGUAGE"] = "enUS" end
	TankHelper:InitLanguage({
		["getDB"] = function() return THTAB end,
		["key"] = "LANGUAGE",
		["onChange"] = function()
			if TankHelper.UpdateTankHealerMarkerButton then TankHelper:UpdateTankHealerMarkerButton() end
		end
	})

	TankHelper:InitAddonDesign({
		["getDB"] = function() return THTAB end,
		["key"] = "DESIGN",
		["default"] = "modern"
	})

	TankHelper:CreateMinimapButton({
		["name"] = "TankHelper",
		["icon"] = TankHelper:GetAddonIcon(),
		["dbtab"] = THTAB,
		["vTT"] = {{format("|T%s:16:16:0:0|t TankHelper", TankHelper:GetAddonIcon()),"v" .. TankHelper:GetVersion()}, {TankHelper:Trans("LID_LEFTCLICK"), TankHelper:Trans("LID_OPENSETTINGS")}, {TankHelper:Trans("LID_RIGHTCLICK"), TankHelper:Trans("LID_OPENSETTINGS")}, {TankHelper:Trans("LID_SHIFTRIGHTCLICK"), TankHelper:Trans("LID_HIDEMINIMAPBUTTON")}},
		["funcL"] = function() TankHelper:ToggleSettings() end,
		["funcR"] = function() TankHelper:ToggleSettings() end,
		["funcSR"] = function()
			THTAB["MMBTN"] = not THTAB["MMBTN"]
			if THTAB["MMBTN"] then
				TankHelper:ShowMMBtn("TankHelper")
			else
				TankHelper:HideMMBtn("TankHelper")
			end
		end,
		["dbkey"] = "MMBTN",
		["addoncompEnabled"] = THTAB["ADDONCOMPARTMENT"] ~= false
	})

	TankHelper:AddSlash("th", TankHelper.ToggleSettings)
	TankHelper:AddSlash("tankhelper", TankHelper.ToggleSettings)
	TankHelper:SetAppendTab(THTAB)
	if THTAB["COLORDEFAULTS_FIXED"] == nil then
		if IsTransparentBlack("BRColor") then TankHelper:SetColor("BRColor", 0, 0, 0, 0.2) end
		if IsTransparentBlack("BGColor") then TankHelper:SetColor("BGColor", 0, 0, 0, 0.4) end
		THTAB["COLORDEFAULTS_FIXED"] = true
	end

	thset = TankHelper:CreateUIWindow({
		["name"] = "TankHelperSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, TankHelper:GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = TankHelper:GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT),
		["minWidth"] = MIN_WIDTH,
		["minHeight"] = 300,
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = TankHelper:GetDesign(),
		["onResize"] = function(width, height)
			THTAB["WINDOWWIDTH"] = width
			THTAB["WINDOWHEIGHT"] = height
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = format("|T%s:16:16:0:0|t TankHelper v%s", TankHelper:GetAddonIcon(), TankHelper:GetVersion())
	})

	THTAB["WHATSNEW"] = THTAB["WHATSNEW"] or {}
	TankHelper.WhatsNew = TankHelper:CreateUIWhatsNew({
		["name"] = "TankHelperWhatsNew",
		["title"] = format("|T%s:16:16:0:0|t TankHelper v%s", TankHelper:GetAddonIcon(), TankHelper:GetVersion()),
		["db"] = THTAB["WHATSNEW"],
		["since"] = "2026-10-07",
		["getSettings"] = function() return thset end
	})

	thset:SuspendLayout()
	thset:AddSearch()
	AddPage("design", "LID_design", "Interface\\Icons\\INV_Misc_Gear_01", "LID_NAV_APPEARANCE")
	AddCheckbox("showalways", false, function() if TankHelper.DesignThink then TankHelper:DesignThink() end end)
	AddCheckbox("combineall", false, TankHelper.UpdateDesign)
	AddCheckbox("fixposition", false)
	AddSlider("obr", 6.0, 3.0, 12.0, 1, 0, TankHelper.UpdateDesign)
	AddSlider("ibr", 1.0, 0.0, 12.0, 1, 0, TankHelper.UpdateDesign)
	AddSlider("cbr", 3.0, 0.0, 12.0, 1, 0, TankHelper.UpdateDesign)
	AddSlider("iconsize", 16.0, 8.0, 64.0, 2, 0, TankHelper.UpdateDesign)
	AddSlider("scalestatus", 1.0, 0.1, 2.0, 0.1, 1, TankHelper.UpdateDesign)
	AddSlider("scalecockpit", 1.0, 0.1, 2.0, 0.1, 1, TankHelper.UpdateDesign)
	AddColorPicker("BRColor", {
		["R"] = 0,
		["G"] = 0,
		["B"] = 0,
		["A"] = 0.2
	}, UpdateAllColors)

	AddColorPicker("BGColor", {
		["R"] = 0,
		["G"] = 0,
		["B"] = 0,
		["A"] = 0.4
	}, UpdateAllColors)

	AddPage("targetmarks", "LID_targetmarks", "Interface\\Icons\\Ability_Hunter_MarkedForDeath", "LID_NAV_FEATURES")
	AddCheckbox("hidetargetmarks", false, TankHelper.UpdateDesign)
	AddCheckbox("onlytank", false, function() TankHelper:UpdateTabMarker() end)
	AddCheckbox("disableautomarkincombat", false, function() TankHelper:UpdateTabMarker() end, "2026-10-22")
	local markTankHealer = AddCheckbox("marktankhealer", true, function()
		TankHelper:ResetRoleMarkSkip()
		TankHelper:UpdateTankHealerMarkerButton()
		thset:UpdateDependencies()
	end)

	local function IsMarkTankHealerEnabled()
		return THTAB["marktankhealer"] ~= false
	end

	for _, widget in ipairs({AddMarkerIconDropdown("marktankicon", 6), AddMarkerIconDropdown("markhealericon", 5), AddCheckbox("marktankhealerwrong", false, function() TankHelper:UpdateTankHealerMarkerButton() end, "2026-10-10")}) do
		thset:AddRequirement(widget, markTankHealer)
		thset:AddDependency(widget, IsMarkTankHealerEnabled)
	end

	if IsRaidMarkerActive then
		AddPage("worldmarks", "LID_worldmarks", "Interface\\Icons\\INV_Banner_03", "LID_NAV_FEATURES")
		AddCheckbox("hideworldmarks", false, TankHelper.UpdateDesign)
	end

	AddPage("specialbar", "LID_specialbar", "Interface\\Icons\\INV_Misc_PocketWatch_01", "LID_NAV_FEATURES")
	AddCheckbox("hidespecialbar", false, TankHelper.UpdateDesign)
	AddSlider("targettingdelay", 0.0, 0.0, 5.0, 0.1, 1, TankHelper.UpdateDesign)
	thset:AddDropdown({
		["label"] = "LID_PULLTIMERMODE",
		["search"] = "PULLTIMERMODE",
		["value"] = TankHelper:GetConfig("PULLTIMERMODE", "AUTO"),
		["choices"] = {
			{
				["value"] = "AUTO",
				["label"] = "LID_AUTO"
			},
			{
				["value"] = "ONLYTHIRDPARTY",
				["label"] = "LID_ONLYTHIRDPARTY"
			},
			{
				["value"] = "ONLYTH",
				["label"] = "LID_ONLYTH"
			},
			{
				["value"] = "BOTH",
				["label"] = "LID_BOTH"
			},
		},
		["func"] = function(value) THTAB["PULLTIMERMODE"] = value end
	})

	AddPage("nameplate", "LID_nameplate", "Interface\\Icons\\Ability_Warrior_Defensivestance", "LID_NAV_COMBAT")
	local nameplateThreat = AddCheckbox("nameplatethreat", false, function()
		TankHelper:UpdateThreatDisplays()
		thset:UpdateDependencies()
	end)

	local function IsNameplateThreatEnabled()
		return THTAB["nameplatethreat"] == true
	end

	local function IsOtherTankThreatEnabled()
		return IsNameplateThreatEnabled() and THTAB["nameplatethreatothertank"] ~= false
	end

	local nameplateThreatIcon = AddCheckbox("nameplatethreaticon", true, TankHelper.UpdateThreatDisplays, "2026-10-08")
	local nameplateThreatHealthColor = AddCheckbox("nameplatethreathealthcolor", false, TankHelper.UpdateThreatDisplays, "2026-10-08")
	local otherTankThreat = AddCheckbox("nameplatethreatothertank", true, function()
		TankHelper:UpdateThreatDisplays()
		thset:UpdateDependencies()
	end, "2026-12-28", "LID_nameplatethreatothertankdesc")

	local otherTankThreatColor = AddColorPicker("nameplatethreatothertankcolor", {
		["R"] = 0.2,
		["G"] = 0.6,
		["B"] = 1,
		["A"] = 1
	}, TankHelper.UpdateThreatDisplays, "2026-12-28", false)

	local nameplateThreatX = AddSlider("nameplatethreatx", 0, -200, 200, 1, 0, TankHelper.UpdateThreatPositions, "2026-10-08")
	local nameplateThreatY = AddSlider("nameplatethreaty", 70, -150, 150, 1, 0, TankHelper.UpdateThreatPositions, "2026-10-08")
	for _, widget in ipairs({nameplateThreatIcon, nameplateThreatHealthColor, otherTankThreat, nameplateThreatX, nameplateThreatY}) do
		thset:AddRequirement(widget, nameplateThreat)
		thset:AddDependency(widget, IsNameplateThreatEnabled)
	end

	thset:AddRequirement(otherTankThreatColor, nameplateThreat)
	thset:AddRequirement(otherTankThreatColor, otherTankThreat)
	thset:AddDependency(otherTankThreatColor, IsOtherTankThreatEnabled, 2)

	AddPage("status", "LID_status", "Interface\\Icons\\Spell_Holy_FlashHeal", "LID_NAV_COMBAT")
	AddCheckbox("hidestatus", true)
	if UnitGroupRolesAssigned and TankHelper:GetWoWBuildNr() > 19999 then AddCheckbox("statusonlyhealers", true) end
	AddSlider("healthmax", 0.9, 0.1, 1.0, 0.1, 1)
	AddSlider("powermax", 0.9, 0.1, 1.0, 0.1, 1)
	AddPage("GENERAL", "LID_GENERAL", "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
	thset:AddAddonGeneralSettings({
		["getDB"] = function() return THTAB end,
		["designAdded"] = "2026-12-28",
		["mmBtnName"] = "TankHelper",
		["mmBtnKey"] = "MMBTN",
		["mmBtnDefault"] = TankHelper:GetWoWBuild() ~= "RETAIL",
		["compKey"] = "ADDONCOMPARTMENT",
		["compAdded"] = "2026-12-28",
		["whatsNew"] = TankHelper.WhatsNew,
		["whatsNewAdded"] = "2026-12-28"
	})

	AddCheckbox("hideraidmanager", true, function() TankHelper:UpdateRaidManager() end, "2026-10-07")
	AddCheckbox("showonlyastank", false, function() TankHelper:RefreshRoleVisibility() end, "2026-12-13", "LID_showonlyastankdesc")
	thset:UpdateDependencies()
	thset:ResumeLayout()
	TankHelper:After(2, ShowWhatsNewSafe, "WhatsNew")
end

local THloaded = false
local frame = CreateFrame("FRAME")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
function frame:OnEvent(event)
	if event == "PLAYER_ENTERING_WORLD" and not THloaded then
		THloaded = true
		THTAB = THTAB or {}
		THTAB["MMBTNTAB"] = THTAB["MMBTNTAB"] or {}
		if THTAB["MMBTN"] == nil then THTAB["MMBTN"] = TankHelper:GetWoWBuild() ~= "RETAIL" end
		TankHelper:SetVersion()
		TankHelper:InitSettings()
		TankHelper:InitSetup()
	end
end

frame:SetScript("OnEvent", frame.OnEvent)

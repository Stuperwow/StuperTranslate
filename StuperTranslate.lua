-- StuperTranslate
-- Shows a rough English translation under Spanish chat messages, keeps the recent ones in a window
-- where you can copy the original (to paste into a full translator), and lets you reply in Spanish:
--   /es <english>   posts a Spanish version to your group (or /say when solo)
--   /tr             opens the Translator window      /tr <text>   translates either way, privately
-- WoW addons can't reach the internet, so this uses its own dictionary: good for group chat, not perfect.

local ADDON_NAME, ns = ...
local db
local IsSecret = issecretvalue or function() return false end

local function Print(msg) print("|cff7fd0ffTR|r: " .. msg) end

local recent = {}       -- newest last: { time, author, channel, original, english }
local MAX_RECENT = 40
local RefreshWindow

local function MyName()
	local first, surname = UnitName("player")
	if type(surname) == "string" and surname ~= "" then return first .. " " .. surname end
	return first
end

------------------------------------------------------------------------
-- Chat: add a translation line under Spanish messages
------------------------------------------------------------------------

local EVENTS = {
	CHAT_MSG_PARTY = "party", CHAT_MSG_PARTY_LEADER = "party", CHAT_MSG_RAID = "raid", CHAT_MSG_RAID_LEADER = "raid",
	CHAT_MSG_RAID_WARNING = "raid", CHAT_MSG_INSTANCE_CHAT = "instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "instance",
	CHAT_MSG_WHISPER = "whisper", CHAT_MSG_GUILD = "guild", CHAT_MSG_OFFICER = "guild",
	CHAT_MSG_SAY = "say", CHAT_MSG_YELL = "say", CHAT_MSG_CHANNEL = "channel",
}
local CHANNEL_LABEL = { party = "Party", raid = "Raid", instance = "Instance", whisper = "Whisper", guild = "Guild", say = "Say", channel = "Channel" }

local cache = {}      -- [lineID or text] = english or false
local cacheN = 0

local function Translate(msg)
	local ok, english, coverage = pcall(ns.ToEnglish, msg)
	if not ok or not english or english == "" then return nil end
	if coverage < 0.5 then return nil end -- mostly words we don't know: a bad guess helps no one
	return english
end

local function Remember(author, channel, original, english)
	recent[#recent + 1] = { time = time(), author = author, channel = channel, original = original, english = english }
	while #recent > MAX_RECENT do table.remove(recent, 1) end
	if RefreshWindow then RefreshWindow() end
end

local function ChannelOn(kind)
	if kind == "channel" then return db.publicChannels end
	return true
end

local function Filter(frame, event, msg, author, ...)
	if not db or not db.enabled then return false end
	if type(msg) ~= "string" or IsSecret(msg) or msg == "" then return false end
	local kind = EVENTS[event]
	if not kind or not ChannelOn(kind) then return false end
	if type(author) == "string" and not IsSecret(author) and not db.translateOwn then
		local a = author:gsub("%-.*$", "")
		local first = UnitName("player")
		if a == MyName() or a == first then return false end
	end
	if msg:find("^%[SC%]") or msg:find("^%[StuperCheck%]") then return false end
	local lineID = select(9, ...) -- arg11
	local key = (type(lineID) == "number" and not IsSecret(lineID)) and lineID or msg
	local english = cache[key]
	if english == nil then
		english = (ns.IsSpanish(msg) and Translate(msg)) or false
		cache[key] = english
		cacheN = cacheN + 1
		if cacheN > 500 then wipe(cache); cacheN = 0 end
		if english then
			local who = (type(author) == "string" and not IsSecret(author)) and author:gsub("%-.*$", "") or "?"
			Remember(who, CHANNEL_LABEL[kind] or kind, msg, english)
		end
	end
	if english and frame and frame.AddMessage then
		-- Add the translation right after the message in the same chat window.
		local r, g, b = 0.55, 0.8, 1
		C_Timer.After(0, function() frame:AddMessage("   |cff7fb8ff\194\187|r " .. english, r, g, b) end)
	end
	return false
end

local filterAdded = false
local function AddFilters()
	if filterAdded then return end
	local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if not add then return end
	for event in pairs(EVENTS) do pcall(add, event, Filter) end
	filterAdded = true
end

------------------------------------------------------------------------
-- Sending Spanish: /es
------------------------------------------------------------------------

local function GroupChannel()
	if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid and IsInRaid() then return "RAID" end
	if IsInGroup and IsInGroup() then return "PARTY" end
	return "SAY"
end

local function SafeChat(text)
	-- protect real links, turn any other "|" into "/", put links back (a stray "|" makes chat refuse the message)
	local links = {}
	text = text:gsub("|c[^|]*|H.-|h%[.-%]|h|r", function(l) links[#links + 1] = l; return "\0" .. #links .. "\0" end)
	text = text:gsub("|", "/"):gsub("%z(%d+)%z", function(i) return links[tonumber(i)] end)
	if #text > 255 then text = text:sub(1, 255) end
	return text
end

local function SendSpanish(english, chatType, target)
	local spanish = ns.ToSpanish(english)
	if not spanish or spanish == "" then Print("nothing to send.") return end
	chatType = chatType or GroupChannel()
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	local ok, err = pcall(send, SafeChat(spanish), chatType, nil, target)
	if ok then
		Print(("sent to %s: |cffffffff%s|r"):format(chatType:lower():gsub("_chat", ""), spanish))
	else
		Print(("couldn't send (%s). Spanish: |cffffffff%s|r"):format(tostring(err):gsub("^.-:%d+: ", ""), spanish))
	end
end

------------------------------------------------------------------------
-- Copy box and Translator window
------------------------------------------------------------------------

local copyBox
local function ShowCopy(text, title)
	if not copyBox then
		local f = CreateFrame("Frame", "StuperTranslateCopy", UIParent, "BasicFrameTemplateWithInset")
		f:SetSize(460, 120)
		f:SetPoint("CENTER", 0, 120)
		f:SetFrameStrata("DIALOG")
		f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		tinsert(UISpecialFrames, "StuperTranslateCopy")
		f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		f.label:SetPoint("TOPLEFT", 14, -30)
		f.label:SetText("Press |cffffd200Ctrl+C|r to copy, then paste it into Google Translate.")
		local eb = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
		eb:SetPoint("TOPLEFT", 20, -52); eb:SetPoint("RIGHT", -16, 0); eb:SetHeight(24)
		eb:SetAutoFocus(true)
		eb:SetScript("OnEscapePressed", function() f:Hide() end)
		eb:SetScript("OnEnterPressed", function() f:Hide() end)
		eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(f.text or ""); self:HighlightText() end end)
		eb:SetScript("OnKeyUp", function(_, key) if key == "C" and IsControlKeyDown() then C_Timer.After(0.1, function() f:Hide() end) end end)
		f.eb = eb
		local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		close:SetSize(80, 22); close:SetPoint("BOTTOMRIGHT", -12, 10); close:SetText("Done")
		close:SetScript("OnClick", function() f:Hide() end)
		copyBox = f
	end
	if copyBox.TitleText then copyBox.TitleText:SetText(title or "Copy") end
	copyBox.text = text
	copyBox:Show()
	copyBox.eb:SetText(text)
	copyBox.eb:SetFocus()
	copyBox.eb:HighlightText()
end

local win, rows = nil, {}
local ROW_H = 46

local function TimeText(t) return date("%I:%M", t):gsub("^0", "") end

RefreshWindow = function()
	if not win or not win:IsShown() then return end
	local n = #recent
	for i = 1, n do
		local item = recent[n - i + 1] -- newest first
		local r = rows[i]
		if not r then
			r = CreateFrame("Frame", nil, win.child)
			r:SetHeight(ROW_H)
			r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
			r.who = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			r.who:SetPoint("TOPLEFT", 6, -4)
			r.orig = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.orig:SetPoint("TOPLEFT", r.who, "TOPRIGHT", 6, 0); r.orig:SetPoint("RIGHT", -70, 0)
			r.orig:SetJustifyH("LEFT"); r.orig:SetWordWrap(false)
			r.en = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.en:SetPoint("TOPLEFT", 6, -22); r.en:SetPoint("RIGHT", -70, 0)
			r.en:SetJustifyH("LEFT"); r.en:SetTextColor(0.55, 0.8, 1); r.en:SetWordWrap(true); r.en:SetMaxLines(2)
			r.copy = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
			r.copy:SetSize(58, 20); r.copy:SetPoint("RIGHT", -6, 0); r.copy:SetText("Copy")
			r.copy:SetScript("OnClick", function(self) ShowCopy(self.text, "Copy Spanish message") end)
			r.copy:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetText("Copy the original Spanish")
				GameTooltip:AddLine("Paste it into Google Translate for a full translation.", 1, 1, 1, true); GameTooltip:Show()
			end)
			r.copy:SetScript("OnLeave", GameTooltip_Hide)
			rows[i] = r
		end
		r:SetPoint("TOPLEFT", 0, -(i - 1) * (ROW_H + 2))
		r:SetPoint("RIGHT", win.child, "RIGHT", 0, 0)
		r.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.03 or 0.07)
		r.who:SetText(("|cff888888%s|r [%s] %s:"):format(TimeText(item.time), item.channel, item.author))
		r.orig:SetText(item.original)
		r.en:SetText("\194\187 " .. item.english)
		r.copy.text = item.original:gsub("|c%x%x%x%x%x%x%x%x|H.-|h(%[.-%])|h|r", "%1")
		r:Show()
	end
	for i = n + 1, #rows do rows[i]:Hide() end
	win.child:SetHeight(math.max(1, n * (ROW_H + 2)))
	win.empty:SetShown(n == 0)
end

local function DoTranslateBox()
	local text = win.input:GetText()
	if not text or text:match("^%s*$") then return end
	if ns.IsSpanish(text) then
		local en = ns.ToEnglish(text)
		win.result:SetText("|cff7fb8ffEnglish:|r " .. (en or "?"))
		win.result.spanish = nil
		win.send:Disable()
	else
		local es = ns.ToSpanish(text)
		win.result:SetText("|cffffd200Spanish:|r " .. es)
		win.result.spanish = text
		win.send:Enable()
	end
end

local function CreateWindow()
	win = CreateFrame("Frame", "StuperTranslateFrame", UIParent, "BasicFrameTemplateWithInset")
	win:SetSize(560, 440)
	win:SetPoint("CENTER")
	win:SetFrameStrata("HIGH")
	win:SetClampedToScreen(true)
	win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
	if win.TitleText then win.TitleText:SetText("StuperTranslate - Spanish chat") end
	tinsert(UISpecialFrames, "StuperTranslateFrame")

	local sf = CreateFrame("ScrollFrame", "StuperTranslateScroll", win, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 12, -30)
	sf:SetPoint("BOTTOMRIGHT", -32, 96)
	win.child = CreateFrame("Frame", nil, sf)
	win.child:SetSize(510, 1)
	sf:SetScrollChild(win.child)
	win.empty = win.child:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	win.empty:SetPoint("TOPLEFT", 8, -10); win.empty:SetWidth(480); win.empty:SetJustifyH("LEFT")
	win.empty:SetText("Spanish messages from your party, raid, guild, whispers and /say will show up here with a rough translation.\n\nUse Copy to paste one into Google Translate when the rough version isn't clear.")

	-- Translate-anything box: Spanish -> English, or English -> Spanish with a Send button
	local lab = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	lab:SetPoint("BOTTOMLEFT", 16, 74)
	lab:SetText("Translate (type Spanish or English, press Enter):")
	win.input = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
	win.input:SetPoint("BOTTOMLEFT", 22, 48); win.input:SetPoint("RIGHT", -110, 0); win.input:SetHeight(22)
	win.input:SetAutoFocus(false)
	win.input:SetScript("OnEnterPressed", function(self) DoTranslateBox(); self:ClearFocus() end)
	win.input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	win.send = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	win.send:SetSize(90, 22); win.send:SetPoint("LEFT", win.input, "RIGHT", 8, 0); win.send:SetText("Send")
	win.send:Disable()
	win.send:SetScript("OnClick", function()
		if win.result.spanish then SendSpanish(win.result.spanish); win.input:SetText(""); win.result:SetText(""); win.send:Disable() end
	end)
	win.send:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Send the Spanish version")
		GameTooltip:AddLine("Posts it to your instance, raid or party chat (or /say when you're solo).", 1, 1, 1, true); GameTooltip:Show()
	end)
	win.send:SetScript("OnLeave", GameTooltip_Hide)
	win.result = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	win.result:SetPoint("BOTTOMLEFT", 18, 20); win.result:SetPoint("RIGHT", -16, 0)
	win.result:SetJustifyH("LEFT"); win.result:SetWordWrap(true)

	win:SetScript("OnShow", RefreshWindow)
	win:Hide()
end

------------------------------------------------------------------------
-- Events and slash commands
------------------------------------------------------------------------

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, a1)
	if event == "ADDON_LOADED" and a1 == ADDON_NAME then
		StuperTranslateDB = StuperTranslateDB or {}
		db = StuperTranslateDB
		if db.enabled == nil then db.enabled = true end
		if db.publicChannels == nil then db.publicChannels = false end
	elseif event == "PLAYER_LOGIN" then
		AddFilters()
		C_Timer.After(8, function() if ns.PrepareFuzzy then ns.PrepareFuzzy() end end) -- misspelling index, built once
	end
end)

local function OnOff(v) return v and "|cff60ff60on|r" or "|cffff6060off|r" end

local function Help()
	Print("|cffffd200/tr|r - open the Translator window (recent Spanish messages, Copy buttons, translate box).")
	Print("|cffffd200/tr <text>|r - translate Spanish to English (or English to Spanish), just for you.")
	Print("|cffffd200/es <english>|r - post a Spanish version to your group (/say when solo).   |cffffd200/esg|r - to guild.   |cffffd200/esp|r - preview only.")
	Print(("|cffffd200/tr on/off|r - translations under chat messages (%s).   |cffffd200/tr channels|r - also General/Trade/LFG (%s).   |cffffd200/tr mine|r - your own messages too (%s).")
		:format(OnOff(db.enabled), OnOff(db.publicChannels), OnOff(db.translateOwn)))
end

SLASH_STUPERTRANSLATE1 = "/tr"
SLASH_STUPERTRANSLATE2 = "/translate"
SLASH_STUPERTRANSLATE3 = "/stupertranslate"
SlashCmdList.STUPERTRANSLATE = function(msg)
	msg = strtrim(msg or "")
	local cmd = msg:lower()
	if not db then return end
	if cmd == "" or cmd == "window" then
		if not win then CreateWindow() end
		win:SetShown(not win:IsShown())
	elseif cmd == "help" or cmd == "?" then Help()
	elseif cmd == "on" or cmd == "off" then
		db.enabled = cmd == "on"; Print("translations under chat messages: " .. OnOff(db.enabled))
	elseif cmd == "channels" then
		db.publicChannels = not db.publicChannels; Print("General/Trade/LFG channels: " .. OnOff(db.publicChannels))
	elseif cmd == "mine" then
		db.translateOwn = not db.translateOwn; Print("translate your own messages: " .. OnOff(db.translateOwn))
	elseif cmd == "copy" then
		local last = recent[#recent]
		if last then ShowCopy(last.original:gsub("|c%x%x%x%x%x%x%x%x|H.-|h(%[.-%])|h|r", "%1"), "Copy Spanish message") else Print("no Spanish messages yet.") end
	else
		if ns.IsSpanish(msg) then
			Print("|cff7fb8ffEnglish:|r " .. (ns.ToEnglish(msg) or "?"))
		else
			Print("|cffffd200Spanish:|r " .. ns.ToSpanish(msg) .. "   |cff888888(/es to post it)|r")
		end
	end
end

SLASH_STUPERTRANSLATEES1 = "/es"
SlashCmdList.STUPERTRANSLATEES = function(msg)
	msg = strtrim(msg or "")
	if msg == "" then Print("usage: |cffffd200/es <english>|r posts a Spanish version to your group. |cffffd200/esp <english>|r previews it.") return end
	SendSpanish(msg)
end
SLASH_STUPERTRANSLATEESG1 = "/esg"
SlashCmdList.STUPERTRANSLATEESG = function(msg)
	msg = strtrim(msg or "")
	if msg ~= "" then SendSpanish(msg, "GUILD") end
end
SLASH_STUPERTRANSLATEESP1 = "/esp"
SlashCmdList.STUPERTRANSLATEESP = function(msg)
	msg = strtrim(msg or "")
	if msg ~= "" then Print("|cffffd200Spanish:|r " .. ns.ToSpanish(msg) .. "   |cff888888(/es to post it)|r") end
end

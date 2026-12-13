--[[
  MILK CONTROL PANEL  |  lace · lock · piano edition
  made by nexus  |  .gg/znwCgvzBgu
  Updated: Mobile Silent Aim support, refined emojis/symbols, and bug fixes.
]]

--=========================================================== CONFIG
local CONFIG = {
	Title        = "milk control panel",
	Subtitle     = "♡ lace · lock · piano edition ♡",
	Credit       = "made by nexus  ·  .gg/znwCgvzBgu",
	ToggleKey    = Enum.KeyCode.RightShift,
	MouseRemotes = { "UpdateMousePos", "MousePos", "MOUSE", "Aim" },
	PianoSound   = "rbxasset://sounds/electronicpingshort.wav",
	MascotA      = "",
	MascotB      = "",
}

--=========================================================== BOOT
if getgenv().MilkPanel then pcall(getgenv().MilkPanel.Unload) end
if not game:IsLoaded() then game.Loaded:Wait() end

local cloneref = cloneref or function(o) return o end
local function Svc(n) return cloneref(game:GetService(n)) end
local Players, RS, UIS, RunService, TweenService, Lighting, Workspace, HttpService, CoreGui, SoundService, Debris, TeleportService =
	Svc("Players"), Svc("ReplicatedStorage"), Svc("UserInputService"), Svc("RunService"), Svc("TweenService"),
	Svc("Lighting"), Svc("Workspace"), Svc("HttpService"), Svc("CoreGui"), Svc("SoundService"), Svc("Debris"), Svc("TeleportService")
local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()
local function cam() return Workspace.CurrentCamera end

local Panel = { Conns = {}, Objs = {}, Running = true }
getgenv().MilkPanel = Panel
local F = {}
local Setters = {}
local themeHooks = {}
local Cleanups = {}

local function bind(sig, fn)
	local c = sig:Connect(fn)
	Panel.Conns[#Panel.Conns + 1] = c
	return c
end
local function hum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end

--=========================================================== THEMES
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local Themes = {
	["Dolly Purple"] = { bg1 = C(255,205,232), bg2 = C(205,180,255), panel = C(251,244,255), item = C(240,228,255), line = C(40,28,60),
		accent = C(150,110,225), text = C(55,38,85), sub = C(150,125,190), keyW1 = C(255,255,255), keyW2 = C(240,210,245),
		keyB1 = C(18,8,28), keyB2 = C(75,48,105), strip = C(24,12,36), deco = "🎀" },
	["Christmas"] = { bg1 = C(252,208,214), bg2 = C(236,160,172), panel = C(255,246,247), item = C(255,232,235), line = C(70,20,28),
		accent = C(205,40,62), text = C(85,22,32), sub = C(200,90,105), keyW1 = C(255,255,255), keyW2 = C(250,205,210),
		keyB1 = C(70,10,20), keyB2 = C(135,32,42), strip = C(60,12,18), deco = "🎀" },
	["Aqua"] = { bg1 = C(70,150,225), bg2 = C(30,95,185), panel = C(22,72,140), item = C(32,92,168), line = C(10,40,90),
		accent = C(120,200,255), text = C(225,243,255), sub = C(140,195,240), keyW1 = C(205,234,255), keyW2 = C(120,190,255),
		keyB1 = C(70,160,240), keyB2 = C(40,110,200), strip = C(30,90,170), deco = "🫧" },
	["Gothic Black"] = { bg1 = C(90,66,78), bg2 = C(45,34,42), panel = C(38,30,36), item = C(54,44,52), line = C(14,10,14),
		accent = C(255,130,175), text = C(244,230,238), sub = C(190,150,170), keyW1 = C(250,245,248), keyW2 = C(190,170,180),
		keyB1 = C(12,8,12), keyB2 = C(58,42,52), strip = C(20,14,18), deco = "🎀" },
	["Mint Lace"] = { bg1 = C(200,240,222), bg2 = C(140,214,188), panel = C(243,255,250), item = C(222,246,236), line = C(25,60,50),
		accent = C(52,160,130), text = C(28,78,64), sub = C(90,160,140), keyW1 = C(255,255,255), keyW2 = C(205,240,225),
		keyB1 = C(14,30,26), keyB2 = C(42,92,78), strip = C(20,45,38), deco = "🎀" },
	["Cherry"] = { bg1 = C(255,208,216), bg2 = C(238,112,134), panel = C(255,241,244), item = C(255,226,232), line = C(80,10,28),
		accent = C(222,38,82), text = C(92,12,32), sub = C(205,85,110), keyW1 = C(255,255,255), keyW2 = C(250,200,210),
		keyB1 = C(80,8,26), keyB2 = C(142,32,58), strip = C(70,10,24), deco = "🍒" },
}
local ThemeOrder = { "Dolly Purple", "Christmas", "Aqua", "Gothic Black", "Mint Lace", "Cherry" }
local Cur = Themes["Dolly Purple"]
F.Theme = "Dolly Purple"

--=========================================================== UI HELPERS
local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local reg, gradReg = {}, {}
local function T(inst, prop, key)
	reg[#reg + 1] = { inst, prop, key }
	inst[prop] = Cur[key]
	return inst
end
local function TG(grad, k1, k2)
	gradReg[#gradReg + 1] = { grad, k1, k2 }
	grad.Color = ColorSequence.new(Cur[k1], Cur[k2])
	return grad
end
local function corner(o, r) return mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function stroke(o, key, th)
	local s = mk("UIStroke", { Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	T(s, "Color", key or "line")
	return s
end
local function lab(parent, txt, size, font, key, xa)
	local l = mk("TextLabel", { BackgroundTransparency = 1, Text = txt, TextSize = size or 13,
		Font = font or Enum.Font.GothamMedium, TextXAlignment = xa or Enum.TextXAlignment.Left }, parent)
	T(l, "TextColor3", key or "text")
	return l
end
local function seg(parent, x1, y1, x2, y2, th, key)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local f = mk("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
		Size = UDim2.fromOffset(len + 1, th), Rotation = math.deg(math.atan2(dy, dx)), BorderSizePixel = 0 }, parent)
	return T(f, "BackgroundColor3", key or "accent")
end
local function makeDraggable(handle, target)
	local st, dragging, startPos, startIn = { moved = false }, false, nil, nil
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, st.moved, startIn, startPos = true, false, i.Position, target.Position
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
					if c then c:Disconnect() end
				end
			end)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startIn
			if d.Magnitude > 6 then st.moved = true end
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	return st
end

--=========================================================== MOBILE TOUCH & AIM POINT
local lastTouchPos = nil
bind(UIS.TouchStarted, function(touch)
	if touch and touch.Position then
		lastTouchPos = Vector2.new(touch.Position.X, touch.Position.Y)
	end
end)
bind(UIS.TouchMoved, function(touch)
	if touch and touch.Position then
		lastTouchPos = Vector2.new(touch.Position.X, touch.Position.Y)
	end
end)

local function getAimScreenPoint()
	local vp = cam().ViewportSize
	local mode = F.MobileAimMode or "Auto"
	if mode == "Screen Center" then
		return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	elseif mode == "Last Touch" then
		if lastTouchPos then return lastTouchPos end
		return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	else
		-- Auto: if on mobile/touch device, prefer last touch if recent, otherwise screen center
		if UIS.TouchEnabled then
			return lastTouchPos or Vector2.new(vp.X * 0.5, vp.Y * 0.5)
		end
		local ml = UIS:GetMouseLocation()
		return Vector2.new(ml.X, ml.Y)
	end
end

--=========================================================== GUI ROOT + SPLASH
local Gui = mk("ScreenGui", { Name = "MilkPanel", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999 })
pcall(function() if syn and syn.protect_gui then syn.protect_gui(Gui) end end)
Gui.Parent = (gethui and gethui()) or CoreGui
Panel.Objs[#Panel.Objs + 1] = Gui

local Splash = mk("Frame", { Size = UDim2.fromOffset(330, 170), AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
	BorderSizePixel = 0, ZIndex = 500 }, Gui)
T(Splash, "BackgroundColor3", "panel"); corner(Splash, 14); stroke(Splash, "line", 2.5)
local spE = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 8), Text = "🐰🧸",
	TextSize = 36, ZIndex = 501 }, Splash)
local spT = lab(Splash, CONFIG.Title, 22, Enum.Font.Merriweather, "text", Enum.TextXAlignment.Center)
spT.Size = UDim2.new(1, 0, 0, 28); spT.Position = UDim2.fromOffset(0, 60); spT.ZIndex = 501
local spS = lab(Splash, "tuning the piano... ♪", 12, nil, "sub", Enum.TextXAlignment.Center)
spS.Size = UDim2.new(1, 0, 0, 16); spS.Position = UDim2.fromOffset(0, 92); spS.ZIndex = 501
local spBar = mk("Frame", { Size = UDim2.new(1, -50, 0, 10), Position = UDim2.fromOffset(25, 118), BorderSizePixel = 0, ZIndex = 501 }, Splash)
T(spBar, "BackgroundColor3", "item"); corner(spBar, 5); stroke(spBar, "line", 1.5)
local spFill = mk("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, ZIndex = 502 }, spBar)
T(spFill, "BackgroundColor3", "accent"); corner(spFill, 5)
local spC = lab(Splash, CONFIG.Credit, 10, nil, "sub", Enum.TextXAlignment.Center)
spC.Size = UDim2.new(1, 0, 0, 14); spC.Position = UDim2.fromOffset(0, 140); spC.ZIndex = 501
TweenService:Create(spFill, TweenInfo.new(1.6, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()

--=========================================================== MAIN WINDOW
local WIN_W, WIN_H = 760, 548
local Root = mk("Frame", { Name = "Root", Size = UDim2.fromOffset(WIN_W, WIN_H), AnchorPoint = Vector2.new(.5, .5),
	Position = UDim2.fromScale(.5, .5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false }, Gui)
local uiScale = mk("UIScale", {}, Root)
local function fit()
	local vp = cam().ViewportSize
	uiScale.Scale = math.min(1, (vp.X - 16) / WIN_W, (vp.Y - 16) / WIN_H)
end
fit()
bind(cam():GetPropertyChangedSignal("ViewportSize"), fit)
corner(Root, 16); stroke(Root, "line", 3)
local bgG = mk("UIGradient", { Rotation = 35 }, Root); TG(bgG, "bg1", "bg2")

-- quilted diamond pattern
local Pattern = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1 }, Root)
corner(Pattern, 16)
for x = -WIN_H // 2, WIN_W + WIN_H // 2, 58 do
	for _, rot in ipairs({ 45, -45 }) do
		local l = mk("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromOffset(x, WIN_H / 2), Size = UDim2.fromOffset(1, WIN_H * 1.6),
			Rotation = rot, BorderSizePixel = 0, BackgroundTransparency = .85 }, Pattern)
		T(l, "BackgroundColor3", "accent")
	end
end

-- lace (scalloped top + eyelet bottom)
local LaceTop = mk("Frame", { Size = UDim2.new(1, -16, 0, 10), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, ZIndex = 3 }, Root)
for i = 0, 50 do
	local c = mk("Frame", { Size = UDim2.fromOffset(15, 15), Position = UDim2.fromOffset(i * 14.4, -4), BorderSizePixel = 0, ZIndex = 3 }, LaceTop)
	T(c, "BackgroundColor3", "panel"); corner(c, 8); stroke(c, "accent", 1)
end
local LaceBot = mk("Frame", { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 1, -22), BorderSizePixel = 0, ZIndex = 3 }, Root)
T(LaceBot, "BackgroundColor3", "panel"); corner(LaceBot, 9); stroke(LaceBot, "accent", 1)
for i = 0, 56 do
	local c = mk("Frame", { Size = UDim2.fromOffset(7, 7), Position = UDim2.fromOffset(6 + i * 12.6, 5), BorderSizePixel = 0, ZIndex = 4 }, LaceBot)
	T(c, "BackgroundColor3", "accent"); corner(c, 4)
end

-- corner bows (theme deco)
local decoLabels = {}
for _, d in ipairs({ { 4, 2, -20 }, { WIN_W - 34, 2, 20 }, { 4, WIN_H - 70, 15 }, { WIN_W - 38, WIN_H - 66, -15 } }) do
	local l = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(d[1], d[2]),
		Rotation = d[3], Text = Cur.deco, TextSize = 30, ZIndex = 20 }, Root)
	decoLabels[#decoLabels + 1] = l
end
themeHooks[#themeHooks + 1] = function() for _, l in ipairs(decoLabels) do l.Text = Cur.deco end end

-- header
local Top = mk("Frame", { Size = UDim2.new(1, 0, 0, 98), BackgroundTransparency = 1, ZIndex = 5 }, Root)
makeDraggable(Top, Root)
local Av = mk("Frame", { Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(22, 16), BorderSizePixel = 0, ZIndex = 6 }, Top)
T(Av, "BackgroundColor3", "panel"); corner(Av, 33); stroke(Av, "line", 3)
if CONFIG.MascotA ~= "" then
	local im = mk("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = CONFIG.MascotA, ZIndex = 7 }, Av); corner(im, 33)
else
	mk("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "🐰", TextSize = 38, ZIndex = 7 }, Av)
end
local title = lab(Top, CONFIG.Title, 33, Enum.Font.Merriweather, "text")
title.Position = UDim2.fromOffset(100, 10); title.Size = UDim2.fromOffset(330, 42); title.ZIndex = 6
local sub = lab(Top, CONFIG.Subtitle, 14, nil, "text")
sub.Position = UDim2.fromOffset(100, 54); sub.Size = UDim2.fromOffset(300, 18); sub.ZIndex = 6
local cred = lab(Top, CONFIG.Credit, 10, nil, "sub")
cred.Position = UDim2.fromOffset(100, 74); cred.Size = UDim2.fromOffset(300, 14); cred.ZIndex = 6; cred.TextTransparency = .35

local ribbon = lab(Top, "🎀━━━━━━━━━━━━━━🎀", 16, nil, "accent", Enum.TextXAlignment.Center)
ribbon.Position = UDim2.fromOffset(290, 74); ribbon.Size = UDim2.fromOffset(300, 20); ribbon.ZIndex = 6

-- ECG heartbeat line (scrolling)
local ecgClip = mk("Frame", { Size = UDim2.fromOffset(170, 40), Position = UDim2.fromOffset(330, 18), BackgroundTransparency = 1,
	ClipsDescendants = true, ZIndex = 6 }, Top)
local ecgStrip = mk("Frame", { Size = UDim2.fromOffset(340, 40), BackgroundTransparency = 1, ZIndex = 6 }, ecgClip)
local ecgPts = { {0,.5},{.18,.5},{.23,.38},{.28,.5},{.34,.5},{.37,.62},{.42,.04},{.47,.96},{.52,.5},{.64,.5},{.69,.36},{.77,.5},{1,.5} }
for tile = 0, 1 do
	for i = 1, #ecgPts - 1 do
		local a, b = ecgPts[i], ecgPts[i + 1]
		seg(ecgStrip, tile * 170 + a[1] * 170, a[2] * 36 + 2, tile * 170 + b[1] * 170, b[2] * 36 + 2, 2)
	end
end
local bpm = lab(Top, "♥ 76 BPM", 12, nil, "accent"); bpm.Position = UDim2.fromOffset(506, 28); bpm.Size = UDim2.fromOffset(80, 18); bpm.ZIndex = 6
local online = lab(Top, "♥ ONLINE", 13, Enum.Font.Merriweather, "accent", Enum.TextXAlignment.Right)
online.Position = UDim2.fromOffset(560, 14); online.Size = UDim2.fromOffset(120, 18); online.ZIndex = 6
local themeLbl = lab(Top, "theme: dolly purple", 12, nil, "text", Enum.TextXAlignment.Right)
themeLbl.Position = UDim2.fromOffset(540, 36); themeLbl.Size = UDim2.fromOffset(140, 16); themeLbl.ZIndex = 6

local function roundBtn(txt, x)
	local b = mk("TextButton", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(x, 16), Text = txt, TextSize = 18,
		Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 8 }, Top)
	T(b, "BackgroundColor3", "panel"); T(b, "TextColor3", "text"); corner(b, 15); stroke(b, "line", 2)
	return b
end
local btnMin, btnClose = roundBtn("–", 692), roundBtn("×", 726)

--=========================================================== BODY (piano + pages)
local Body = mk("Frame", { Size = UDim2.new(1, 0, 1, -98), Position = UDim2.fromOffset(0, 98), BackgroundTransparency = 1, ZIndex = 5 }, Root)
local PianoBar = mk("Frame", { Size = UDim2.fromOffset(712, 104), Position = UDim2.fromOffset(24, 2), BorderSizePixel = 0, ZIndex = 6 }, Body)
T(PianoBar, "BackgroundColor3", "strip"); corner(PianoBar, 12); stroke(PianoBar, "line", 2)
local KeysHolder = mk("Frame", { Size = UDim2.fromOffset(700, 72), Position = UDim2.fromOffset(6, 5), BackgroundTransparency = 1, ZIndex = 7 }, PianoBar)
local beadRow = mk("Frame", { Size = UDim2.fromOffset(700, 8), Position = UDim2.fromOffset(6, 84), BackgroundTransparency = 1, ZIndex = 7 }, PianoBar)
for i = 0, 54 do
	local d = mk("Frame", { Size = UDim2.fromOffset(5, 5), Position = UDim2.fromOffset(i * 12.8 + 2, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 8 }, beadRow)
end

local TABS = {
	{ "COMBAT", "◎" }, { "VISUAL", "👁" }, { "MOVE", "👟" }, { "CLIPBOT", "✕" },
	{ "LOCK", "🗝" }, { "CHAR", "🎀" }, { "ANIMS", "✦" }, { "SKINS", "🎀" },
	{ "TWEAKS", "♪" }, { "SYSTEM", "❋" }, { "DEVS", "♥" }
}
local WK = 700 / #TABS
local SEMI = { 0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17 }
local function pianoNote(semi)
	if not F.KeySounds then return end
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = CONFIG.PianoSound; s.Volume = (F.PianoVolume or 0.6); s.PlaybackSpeed = 0.75 * 2 ^ (semi / 12)
		s.Parent = SoundService; s:Play(); Debris:AddItem(s, 3)
	end)
end

local keyObjs, Pages = {}, {}
local currentTab = 1
local function refreshKeys()
	for i, k in ipairs(keyObjs) do
		local sel = (i == currentTab)
		k.grad.Color = sel and ColorSequence.new(Cur.accent:Lerp(Color3.new(1, 1, 1), .4), Cur.accent) or ColorSequence.new(Cur.keyW1, Cur.keyW2)
		k.btn.Position = UDim2.fromOffset(k.x, sel and 4 or 0)
		k.name.TextColor3 = sel and Color3.new(1, 1, 1) or Cur.text
		k.glyph.TextColor3 = sel and Color3.new(1, 1, 1) or Cur.text
	end
end
themeHooks[#themeHooks + 1] = refreshKeys
local function selectTab(i)
	currentTab = i
	for n, p in ipairs(Pages) do p.sf.Visible = (n == i) end
	refreshKeys()
end

for i, t in ipairs(TABS) do
	local x = (i - 1) * WK
	local btn = mk("TextButton", { Size = UDim2.fromOffset(WK - 3, 70), Position = UDim2.fromOffset(x, 0), Text = "", AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 7 }, KeysHolder)
	corner(btn, 7)
	local g = mk("UIGradient", { Rotation = 90 }, btn)
	local glyph = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 24), Text = t[2],
		TextSize = 22, Font = Enum.Font.GothamBold, ZIndex = 8 }, btn)
	local nm = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 52), Text = t[1],
		TextSize = 11, Font = Enum.Font.Merriweather, ZIndex = 8 }, btn)
	keyObjs[i] = { btn = btn, grad = g, glyph = glyph, name = nm, x = x }
	btn.MouseButton1Click:Connect(function() pianoNote(SEMI[i]); selectTab(i) end)
end
for i = 1, #TABS - 1 do
	local bk = mk("TextButton", { Size = UDim2.fromOffset(34, 38), Position = UDim2.fromOffset(i * WK - 19, 0), Text = "", AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 10 }, KeysHolder)
	corner(bk, 6)
	local g = mk("UIGradient", { Rotation = 90 }, bk); TG(g, "keyB2", "keyB1")
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "✦ ♪\n✦", TextSize = 9, TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = .45, ZIndex = 11 }, bk)
	bk.MouseButton1Click:Connect(function() pianoNote(SEMI[i] + 1) end)
end

local PagesHolder = mk("Frame", { Size = UDim2.fromOffset(712, 300), Position = UDim2.fromOffset(24, 114), BackgroundTransparency = 1,
	ClipsDescendants = true, ZIndex = 6 }, Body)

--=========================================================== CONTROLS (cards)
local Card = {}
Card.__index = Card
local Notify
local stickers = {}

local function item(card, h)
	card.k = (card.k or 2) + 1
	return mk("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = card.k, ClipsDescendants = false }, card.frame)
end

local function newPage(idx)
	local sf = mk("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, ZIndex = 6 }, PagesHolder)
	T(sf, "ScrollBarImageColor3", "accent")
	local cols = mk("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, sf)
	mk("UIPadding", { PaddingBottom = UDim.new(0, 30) }, cols)
	local c1 = mk("Frame", { Size = UDim2.new(.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, cols)
	mk("UIListLayout", { Padding = UDim.new(0, 10) }, c1)
	local c2 = mk("Frame", { Size = UDim2.new(.5, -6, 0, 0), Position = UDim2.new(.5, 6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, cols)
	mk("UIListLayout", { Padding = UDim.new(0, 10) }, c2)
	local page = { sf = sf, c1 = c1, c2 = c2, n = 0 }
	function page:Card(titleTxt, col)
		self.n = self.n + 1
		local frame = mk("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0 }, col == 2 and self.c2 or self.c1)
		T(frame, "BackgroundColor3", "panel"); corner(frame, 12); stroke(frame, "line", 2)
		mk("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, frame)
		mk("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
		local card = setmetatable({ frame = frame, k = 2 }, Card)
		local head = mk("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = 1 }, frame)
		local num = lab(head, string.format("%02d", self.n), 11, Enum.Font.Merriweather, "accent"); num.Position = UDim2.fromOffset(0, 8); num.Size = UDim2.fromOffset(20, 14)
		local tl = lab(head, titleTxt .. " ♡", 17, Enum.Font.Merriweather, "text"); tl.Position = UDim2.fromOffset(24, 2); tl.Size = UDim2.new(1, -60, 0, 24)
		local ul = mk("Frame", { Size = UDim2.new(1, 0, 0, 3), LayoutOrder = 2, BorderSizePixel = 0, BackgroundTransparency = .8 }, frame); T(ul, "BackgroundColor3", "line")
		local ulA = mk("Frame", { Size = UDim2.fromOffset(34, 3), BorderSizePixel = 0 }, ul); T(ulA, "BackgroundColor3", "accent")
		if self.n == 1 then
			local st = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -30, 0, -2), TextSize = 22, ZIndex = 9 }, head)
			stickers[#stickers + 1] = st
		end
		local beads = lab(frame, "•  •  •  •  •  •  •  •  •  •  •  •  •  •  •", 9, nil, "accent", Enum.TextXAlignment.Center)
		beads.Size = UDim2.new(1, 0, 0, 10); beads.LayoutOrder = 9999; beads.TextTransparency = .45
		return card
	end
	Pages[idx] = page
	return page
end

function Card:Label(txt)
	local r = item(self, 20)
	local l = lab(r, txt, 12, nil, "sub"); l.Size = UDim2.fromScale(1, 1); l.TextWrapped = true
	return l
end

function Card:Toggle(id, txt, def, cb)
	local r = item(self, 26)
	local lb = mk("TextLabel", { Size = UDim2.new(1, -56, 1, 0), BackgroundTransparency = 1, Text = txt .. " ♡", Font = Enum.Font.GothamMedium,
		TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, r)
	local pill = mk("Frame", { Size = UDim2.fromOffset(46, 22), Position = UDim2.new(1, -46, .5, -11), BorderSizePixel = 0 }, r)
	corner(pill, 11); stroke(pill, "line", 1.5)
	local knob = mk("TextLabel", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "♥", TextSize = 10, Font = Enum.Font.GothamBold, BorderSizePixel = 0 }, pill)
	corner(knob, 8)
	local btn = mk("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
	local state = false
	local function paint(anim)
		local ti = TweenInfo.new(anim and .15 or 0)
		TweenService:Create(pill, ti, { BackgroundColor3 = state and Cur.accent:Lerp(Color3.new(1, 1, 1), .5) or Cur.item }):Play()
		TweenService:Create(knob, ti, { Position = state and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3), TextColor3 = state and Cur.accent or Cur.sub }):Play()
		TweenService:Create(lb, ti, { TextColor3 = state and Cur.accent or Cur.text }):Play()
	end
	themeHooks[#themeHooks + 1] = function() paint(false) end
	local function set(v, silent)
		state = v and true or false
		F[id] = state
		paint(true)
		if not silent then
			if cb then task.spawn(pcall, cb, state) end
			if F.Notify and not Panel.Loading and Notify then Notify(txt .. ": " .. (state and "ON" or "OFF")) end
		end
	end
	btn.MouseButton1Click:Connect(function() set(not state) end)
	Setters[id] = set
	set(def or false, true)
	if def and cb then task.spawn(pcall, cb, true) end
	return { Set = set }
end

function Card:Slider(id, txt, min, max, def, cb, dec)
	local r = item(self, 40)
	local lb = lab(r, txt, 13, nil, "text"); lb.Size = UDim2.new(.7, 0, 0, 18)
	local vl = lab(r, "", 12, Enum.Font.Merriweather, "accent", Enum.TextXAlignment.Right); vl.Size = UDim2.new(.3, 0, 0, 18); vl.Position = UDim2.fromScale(.7, 0)
	local bar = mk("Frame", { Size = UDim2.new(1, -8, 0, 6), Position = UDim2.fromOffset(4, 27), BorderSizePixel = 0 }, r)
	T(bar, "BackgroundColor3", "item"); corner(bar, 3); stroke(bar, "accent", 1)
	local fill = mk("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar); T(fill, "BackgroundColor3", "accent"); corner(fill, 3)
	local knob = mk("TextLabel", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(0, .5),
		BackgroundColor3 = Color3.new(1, 1, 1), Text = "♥", TextSize = 9, Font = Enum.Font.GothamBold, BorderSizePixel = 0, ZIndex = 3 }, bar)
	corner(knob, 8); stroke(knob, "accent", 1.5); T(knob, "TextColor3", "accent")
	local hit = mk("TextButton", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 16), BackgroundTransparency = 1, Text = "" }, r)
	local drag = false
	local function set(v, silent)
		v = math.clamp(tonumber(v) or def, min, max)
		local m = 10 ^ (dec or 0)
		v = math.floor(v * m + .5) / m
		F[id] = v
		local span = math.max(max - min, 0.0001)
		local a = math.clamp((v - min) / span, 0, 1)
		fill.Size = UDim2.fromScale(a, 1); knob.Position = UDim2.fromScale(a, .5)
		vl.Text = (dec and dec > 0) and string.format("%." .. dec .. "f", v) or tostring(v)
		if not silent and cb then task.spawn(pcall, cb, v) end
	end
	local function fromX(x)
		local w = math.max(bar.AbsoluteSize.X, 1)
		set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1))
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true; fromX(i.Position.X) end
	end)
	bind(UIS.InputChanged, function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromX(i.Position.X) end
	end)
	bind(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)
	Setters[id] = set
	set(def, true)
	return { Set = set }
end

function Card:Dropdown(id, txt, values, def, cb)
	local r = item(self, 28); r.ClipsDescendants = true
	local lb = lab(r, txt, 13, nil, "text"); lb.Size = UDim2.new(.45, 0, 0, 28)
	local box = mk("TextButton", { Size = UDim2.new(.55, 0, 0, 24), Position = UDim2.new(.45, 0, 0, 2), Text = "", AutoButtonColor = false }, r)
	T(box, "BackgroundColor3", "panel"); corner(box, 8); stroke(box, "line", 1.5)
	local vl = lab(box, "", 12, Enum.Font.Merriweather, "accent", Enum.TextXAlignment.Center); vl.Size = UDim2.fromScale(1, 1)
	local list = mk("Frame", { Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 }, r)
	mk("UIListLayout", { Padding = UDim.new(0, 2) }, list)
	local open, vals = false, values
	local function resize() r.Size = UDim2.new(1, 0, 0, open and (36 + #vals * 26) or 28) end
	local function set(v, silent)
		F[id] = v; vl.Text = tostring(v) .. " ▾"
		if not silent and cb then task.spawn(pcall, cb, v) end
	end
	local function build()
		for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		for _, o in ipairs(vals) do
			local b = mk("TextButton", { Size = UDim2.new(1, 0, 0, 24), Text = o, TextSize = 12, Font = Enum.Font.Merriweather, AutoButtonColor = false }, list)
			T(b, "BackgroundColor3", "item"); T(b, "TextColor3", "text"); corner(b, 7)
			b.MouseButton1Click:Connect(function() set(o); open = false; resize() end)
		end
	end
	build()
	box.MouseButton1Click:Connect(function() open = not open; resize() end)
	Setters[id] = set
	set(def, true)
	return { Set = set, SetValues = function(v, keep) vals = v; build(); open = false; resize(); if not keep then set(v[1], true) end end }
end

function Card:Keybind(id, txt, def, onPress)
	local r = item(self, 28)
	local lb = lab(r, txt, 13, nil, "text"); lb.Size = UDim2.new(.55, 0, 0, 28)
	local box = mk("TextButton", { Size = UDim2.new(.45, 0, 0, 24), Position = UDim2.new(.55, 0, 0, 2), Text = "", AutoButtonColor = false }, r)
	T(box, "BackgroundColor3", "panel"); corner(box, 8); stroke(box, "line", 1.5)
	local vl = lab(box, "", 12, Enum.Font.Merriweather, "accent", Enum.TextXAlignment.Center); vl.Size = UDim2.fromScale(1, 1)
	local function set(kc, silent)
		if type(kc) == "string" then local ok, k = pcall(function() return Enum.KeyCode[kc] end); kc = ok and k or nil end
		if not kc then return end
		F[id] = kc.Name; vl.Text = kc.Name .. " ▾"
		Panel.Binds[id] = { key = kc, fn = onPress }
	end
	box.MouseButton1Click:Connect(function() Panel.Listening = id; vl.Text = "press key..." end)
	Setters[id] = set
	set(def, true)
end

function Card:Button(txt, cb)
	local r = item(self, 30)
	local b = mk("TextButton", { Size = UDim2.fromScale(1, 1), Text = "♡  " .. txt, TextSize = 13, Font = Enum.Font.Merriweather, AutoButtonColor = false }, r)
	T(b, "BackgroundColor3", "panel"); T(b, "TextColor3", "text"); corner(b, 9); stroke(b, "line", 1.5)
	b.MouseButton1Click:Connect(function()
		b.BackgroundColor3 = Cur.accent:Lerp(Color3.new(1, 1, 1), .5)
		TweenService:Create(b, TweenInfo.new(.3), { BackgroundColor3 = Cur.panel }):Play()
		if cb then task.spawn(pcall, cb) end
	end)
	return b
end

-- key dispatcher (keybinds + rebinding)
Panel.Binds = {}
bind(UIS.InputBegan, function(i, gp)
	if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if Panel.Listening then
		local id = Panel.Listening; Panel.Listening = nil
		if Setters[id] then Setters[id](i.KeyCode) end
		return
	end
	if gp then return end
	for _, b in pairs(Panel.Binds) do
		if b.key == i.KeyCode then task.spawn(pcall, b.fn) end
	end
end)

-- toast
local Toasts = mk("Frame", { Size = UDim2.fromOffset(240, 300), Position = UDim2.new(.5, -120, 1, -310), BackgroundTransparency = 1, ZIndex = 600 }, Gui)
mk("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center }, Toasts)
Notify = function(msg)
	local f = mk("Frame", { Size = UDim2.fromOffset(220, 28), BorderSizePixel = 0, ZIndex = 600 }, Toasts)
	T(f, "BackgroundColor3", "panel"); corner(f, 14); stroke(f, "accent", 1.5)
	local l = lab(f, "♥ " .. msg, 12, nil, "text", Enum.TextXAlignment.Center); l.Size = UDim2.fromScale(1, 1); l.ZIndex = 601
	task.delay(1.8, function() if f.Parent then f:Destroy() end end)
end

--=========================================================== THEME ENGINE
local function stickerText()
	local s = F.StickerStyle or "Theme Default"
	if s == "Off" then return "" end
	if F.CustomSticker then return ({ Bunny = "✿", Bear = "❀", Heart = "♥", Star = "★", Bow = "❖" })[s] or "♥" end
	return ({ Bunny = "🐰", Bear = "🧸", Heart = "💗", Star = "⭐", Bow = "🎀" })[s] or Cur.deco
end
local function refreshStickers()
	local t = stickerText()
	local col = Color3.fromHSV((F.StickerHue or 300) / 360, .55, 1)
	for _, l in ipairs(stickers) do l.Text = t; l.TextColor3 = F.CustomSticker and col or Color3.new(1, 1, 1) end
end
themeHooks[#themeHooks + 1] = refreshStickers

local function applyTheme(name)
	if not Themes[name] then return end
	Cur = Themes[name]; F.Theme = name
	for _, r in ipairs(reg) do
		local inst = r[1]
		if inst.Parent then pcall(function() TweenService:Create(inst, TweenInfo.new(.3), { [r[2]] = Cur[r[3]] }):Play() end) end
	end
	for _, g in ipairs(gradReg) do g[1].Color = ColorSequence.new(Cur[g[2]], Cur[g[3]]) end
	themeLbl.Text = "theme: " .. string.lower(name)
	for _, fn in ipairs(themeHooks) do pcall(fn) end
end

--=========================================================== CORE GAME HELPERS
local function aliveChar(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and c:FindFirstChild("HumanoidRootPart") then return c, h end
end
local function isKnocked(c)
	local be = c:FindFirstChild("BodyEffects")
	local ko = be and be:FindFirstChild("K.O")
	return ko and ko.Value == true
end
local function visible(part)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { LP.Character }
	local o = cam().CFrame.Position
	local r = Workspace:Raycast(o, part.Position - o, rp)
	return (not r) or r.Instance:IsDescendantOf(part.Parent)
end
local function pickTarget(partName, fov, wall, knock)
	local c = cam()
	local aimPt = getAimScreenPoint()
	local best, bd = nil, fov
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local ch = aliveChar(p)
			if ch then
				local part = ch:FindFirstChild(partName) or ch:FindFirstChild("HumanoidRootPart")
				local sp, on = c:WorldToViewportPoint(part.Position)
				if on then
					local d = (Vector2.new(sp.X, sp.Y) - aimPt).Magnitude
					if d < bd and not (knock and isKnocked(ch)) and not (wall and not visible(part)) then bd = d; best = part end
				end
			end
		end
	end
	return best
end

--=========================================================== SILENT AIM HOOKS
local SilentTarget = nil
local nc = newcclosure or function(f) return f end
local mouseNames = {}
for _, n in ipairs(CONFIG.MouseRemotes) do mouseNames[n] = true end
local hooksOk = pcall(function()
	local oldNC; oldNC = hookmetamethod(game, "__namecall", nc(function(self, ...)
		if Panel.Running and SilentTarget and (F.SilentAim or F.HCSilentAim) and not checkcaller() and getnamecallmethod() == "FireServer" then
			local a = { ... }
			if type(a[1]) == "string" and mouseNames[a[1]] then
				for i = 2, #a do if typeof(a[i]) == "Vector3" then a[i] = SilentTarget.pos end end
				return oldNC(self, unpack(a))
			end
		end
		return oldNC(self, ...)
	end))
	local oldIdx; oldIdx = hookmetamethod(game, "__index", nc(function(self, k)
		if Panel.Running and SilentTarget and F.SilentAim and F.RevolverBypass and self == Mouse and not checkcaller() then
			if k == "Hit" then return CFrame.new(SilentTarget.pos) elseif k == "Target" then return SilentTarget.part end
		end
		return oldIdx(self, k)
	end))
end)

--=========================================================== FEATURES
-- FOV circle
local fovCircle = mk("Frame", { AnchorPoint = Vector2.new(.5, .5), BackgroundTransparency = 1, Visible = false, ZIndex = 50 }, Gui)
corner(fovCircle, 1000); stroke(fovCircle, "accent", 2)

-- ESP (Drawing API, fallback to Highlight)
local hasDrawing = pcall(function() local d = Drawing.new("Line"); d:Remove() end)
local ESP = {}
local R15 = { {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
	{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},
	{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"} }
local R6 = { {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"} }
local function D(t, props) local d = Drawing.new(t); for k, v in pairs(props) do d[k] = v end return d end
local function espFor(p)
	if ESP[p] then return ESP[p] end
	local e = { box = D("Square", { Thickness = 1.5, Filled = false, Visible = false }), name = D("Text", { Size = 13, Center = true, Outline = true, Visible = false }),
		hp = D("Line", { Thickness = 3, Visible = false }), snap = D("Line", { Thickness = 1, Visible = false }), bones = {} }
	for i = 1, 14 do e.bones[i] = D("Line", { Thickness = 1, Visible = false }) end
	ESP[p] = e
	return e
end
local function hideE(e)
	e.box.Visible = false; e.name.Visible = false; e.hp.Visible = false; e.snap.Visible = false
	for _, b in ipairs(e.bones) do b.Visible = false end
end
local function killE(p)
	local e = ESP[p]; if not e then return end
	pcall(function() e.box:Remove(); e.name:Remove(); e.hp:Remove(); e.snap:Remove(); for _, b in ipairs(e.bones) do b:Remove() end end)
	ESP[p] = nil
end
bind(Players.PlayerRemoving, killE)
Cleanups[#Cleanups + 1] = function() for p in pairs(ESP) do killE(p) end end

local hlFallback = {}
local function updateESP()
	if not hasDrawing then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				local h = hlFallback[p]
				if F.ESP and p.Character then
					if not h then h = Instance.new("Highlight"); h.FillTransparency = .6; hlFallback[p] = h end
					h.Adornee = p.Character; h.FillColor = Cur.accent; h.OutlineColor = Color3.new(1, 1, 1); h.Parent = Workspace
				elseif h then h.Parent = nil end
			end
		end
		return
	end
	local c = cam()
	local vp = c.ViewportSize
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local e = espFor(p)
			local ch, h = aliveChar(p)
			local shown = false
			if F.ESP and ch then
				local root = ch.HumanoidRootPart
				local sp, on = c:WorldToViewportPoint(root.Position)
				if on then
					shown = true
					local top = c:WorldToViewportPoint(root.Position + Vector3.new(0, 3, 0))
					local bot = c:WorldToViewportPoint(root.Position - Vector3.new(0, 3.5, 0))
					local hh = math.abs(bot.Y - top.Y); local ww = hh * .55
					local col = Cur.accent
					e.box.Visible = F.ESPBox and true or false
					e.box.Color = col; e.box.Size = Vector2.new(ww, hh); e.box.Position = Vector2.new(sp.X - ww / 2, top.Y)
					e.name.Visible = true; e.name.Color = Color3.new(1, 1, 1); e.name.Text = p.DisplayName
					e.name.Position = Vector2.new(sp.X, top.Y - 16)
					local frac = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)
					e.hp.Visible = F.ESPHealth and true or false
					e.hp.From = Vector2.new(sp.X - ww / 2 - 5, top.Y + hh); e.hp.To = Vector2.new(sp.X - ww / 2 - 5, top.Y + hh - hh * frac)
					e.hp.Color = Color3.fromRGB(255, 70, 80):Lerp(Color3.fromRGB(80, 255, 140), frac)
					e.snap.Visible = F.ESPSnap and true or false
					e.snap.Color = col; e.snap.From = Vector2.new(vp.X / 2, vp.Y); e.snap.To = Vector2.new(sp.X, top.Y + hh)
					local bones = ch:FindFirstChild("UpperTorso") and R15 or R6
					for i, b in ipairs(e.bones) do
						local pa, pb = bones[i] and ch:FindFirstChild(bones[i][1]), bones[i] and ch:FindFirstChild(bones[i][2])
						if F.ESPSkeleton and pa and pb then
							local a1, o1 = c:WorldToViewportPoint(pa.Position); local a2, o2 = c:WorldToViewportPoint(pb.Position)
							if o1 and o2 then b.Visible = true; b.Color = Color3.new(1, 1, 1); b.From = Vector2.new(a1.X, a1.Y); b.To = Vector2.new(a2.X, a2.Y)
							else b.Visible = false end
						else b.Visible = false end
					end
				end
			end
			if not shown then hideE(e) end
		end
	end
end

-- Hitbox expander
local hbOrig = setmetatable({}, { __mode = "k" })
local function hitboxStep()
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then
			if F.Hitbox then
				if not hbOrig[r] then hbOrig[r] = { r.Size, r.Transparency, r.CanCollide } end
				local s = F.HitboxSize or 10
				r.Size = Vector3.new(s, s, s); r.Transparency = .75; r.CanCollide = false; r.Massless = true
			elseif hbOrig[r] then
				r.Size, r.Transparency, r.CanCollide = hbOrig[r][1], hbOrig[r][2], hbOrig[r][3]; hbOrig[r] = nil
			end
		end
	end
end
Cleanups[#Cleanups + 1] = function() F.Hitbox = false; pcall(hitboxStep) end

-- Trigger bot + Force Hit + no spread + delay changer (tool helpers)
local lastTrig, lastForce, lastTweak = 0, 0, 0
local function curTool() local c = LP.Character return c and c:FindFirstChildOfClass("Tool") end
local function eachTool(fn)
	local c = LP.Character
	if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then fn(t) end end end
	for _, t in ipairs(LP.Backpack:GetChildren()) do if t:IsA("Tool") then fn(t) end end
end
local function setNum(tool, names, v)
	for _, k in ipairs(names) do
		if tool:GetAttribute(k) ~= nil then tool:SetAttribute(k, v) end
		local o = tool:FindFirstChild(k)
		if o and o:IsA("ValueBase") and type(o.Value) == "number" then o.Value = v end
	end
end
local spreadNames = { "Spread", "BulletSpread", "SpreadAmount", "MaxSpread", "Recoil" }
local delayNames = { "ShootingCooldown", "Cooldown", "Delay", "FireRate", "FireDelay" }
local function toolStep(now)
	if F.TriggerBot and now - lastTrig >= (F.TriggerDelay or .08) then
		local tg = Mouse.Target
		local m = tg and tg:FindFirstAncestorOfClass("Model")
		local p = m and Players:GetPlayerFromCharacter(m)
		local tool = curTool()
		if p and p ~= LP and tool and aliveChar(p) and not isKnocked(m) then lastTrig = now; pcall(function() tool:Activate() end) end
	end
	if F.ForceHit and SilentTarget and now - lastForce >= .1 then
		local tool = curTool()
		if tool then
			lastForce = now
			if F.FHMode == "Click" and mouse1click then pcall(mouse1click)
			elseif F.FHMode == "Shoot" then pcall(function() local vu = Svc("VirtualUser"); vu:Button1Down(Vector2.new(0, 0)); vu:Button1Up(Vector2.new(0, 0)) end)
			else pcall(function() tool:Activate() end) end
		end
	end
	if now - lastTweak >= .25 then
		lastTweak = now
		if F.NoSpread then eachTool(function(t) setNum(t, spreadNames, 0) end) end
		if F.DelayChanger then
			eachTool(function(t)
				local n = t.Name:lower()
				if n:find("revolver") then setNum(t, delayNames, F.RevolverDelay or .03)
				elseif n:find("double") then setNum(t, delayNames, F.DoubleBarrelDelay or .3) end
			end)
		end
	end
	if F.Flamelock and SilentTarget then
		local t = curTool()
		if t and t.Name:lower():find("flame") then
			local ev = RS:FindFirstChild("MainEvent")
			if ev then pcall(function() ev:FireServer("UpdateMousePos", SilentTarget.pos) end) end
		end
	end
end

-- Camlock
local lockTarget = nil
local function toggleLock()
	if not F.Camlock then return end
	if lockTarget then lockTarget = nil; Notify("camlock released")
	else
		lockTarget = pickTarget(F.CamPart or "UpperTorso", 450, false, true)
		Notify(lockTarget and ("locked: " .. lockTarget.Parent.Name) or "no target")
	end
end

-- Movement
local lastTap, usedBoost, lastInf, jpApplied, wsApplied = 0, false, 0, false, false
bind(UIS.JumpRequest, function()
	local h, r = hum(), hrp()
	if not h or not r or not (F.SpiderJump or F.DTBoost) then return end
	local now = os.clock()
	if now - lastTap < .32 then
		lastTap = 0
		if F.DTStacking or not usedBoost then
			local v = r.AssemblyLinearVelocity
			local push = (F.DTStrength or 45) * 1.5
			r.AssemblyLinearVelocity = Vector3.new(v.X, (F.DTStacking and math.max(v.Y, 0) or 0) + push, v.Z)
			usedBoost = true
		end
	else lastTap = now end
end)
local function longJump()
	if not F.LongJump then return end
	local r = hrp(); if not r then return end
	local l = cam().CFrame.LookVector
	local flat = Vector3.new(l.X, 0, l.Z)
	if flat.Magnitude < .01 then return end
	r.AssemblyLinearVelocity = flat.Unit * (F.LongJumpPower or 90) + Vector3.new(0, 38, 0)
end
local function superJump()
	if not F.SuperJump then return end
	local r = hrp(); if not r then return end
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * Workspace.Gravity * (F.SuperJumpHeight or 100)), v.Z)
end
local function moveStep(dt, now)
	local h, r, ch = hum(), hrp(), LP.Character
	if not h or not r then return end
	local grounded = h.FloorMaterial ~= Enum.Material.Air
	if grounded then usedBoost = false end
	local held = UIS:IsKeyDown(Enum.KeyCode.Space) or h.Jump
	if F.BHop and held and grounded then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	if F.InfJump and held and not grounded and now - lastInf > .12 then
		lastInf = now
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(v.X, 52, v.Z)
	end
	if F.HighJump then h.UseJumpPower = true; h.JumpPower = F.JumpPower or 120; jpApplied = true
	elseif jpApplied then h.JumpPower = 50; jpApplied = false end
	if F.SpeedMaster then h.WalkSpeed = F.SpeedValue or 140; wsApplied = true
	elseif wsApplied then h.WalkSpeed = 16; wsApplied = false end
	if F.Noclip and ch then for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
	if F.SpinBot then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad((F.SpinSpeed or 30) * dt * 12), 0) end
	if F.HCGodmode and h.Health < h.MaxHealth then h.Health = h.MaxHealth end
end

-- Lighting
local function fx(class, name)
	local o = Lighting:FindFirstChild(name)
	if not o then o = Instance.new(class); o.Name = name; o.Parent = Lighting end
	return o
end
local function applyDHLighting()
	Lighting.Brightness = 2; Lighting.ClockTime = F.ClockTime or 14; Lighting.GlobalShadows = true
	Lighting.Ambient = C(70, 70, 70); Lighting.OutdoorAmbient = C(120, 120, 120)
	pcall(function() Lighting.EnvironmentDiffuseScale = .6; Lighting.EnvironmentSpecularScale = .6 end)
	local cc = fx("ColorCorrectionEffect", "MilkCC"); cc.Contrast = .08; cc.Saturation = .12
end
local function applyAllFX()
	local b = fx("BloomEffect", "MilkBloom"); b.Intensity = F.Bloom or .4; b.Size = 24; b.Threshold = .9
	local s = fx("SunRaysEffect", "MilkRays"); s.Intensity = .08; s.Spread = .6
	local cc = fx("ColorCorrectionEffect", "MilkCC"); cc.Contrast = .1; cc.Saturation = .2
	local dof = fx("DepthOfFieldEffect", "MilkDOF"); dof.FarIntensity = .1; dof.FocusDistance = 60; dof.InFocusRadius = 80
	local at = fx("Atmosphere", "MilkAtmos"); at.Density = .25; at.Haze = 1
end
Cleanups[#Cleanups + 1] = function() for _, n in ipairs({ "MilkBloom", "MilkRays", "MilkCC", "MilkDOF", "MilkAtmos" }) do local o = Lighting:FindFirstChild(n) if o then o:Destroy() end end end

-- Character cosmetics
local function headless(on)
	local ch = LP.Character; local head = ch and ch:FindFirstChild("Head"); if not head then return end
	head.Transparency = on and 1 or 0
	for _, c in ipairs(head:GetChildren()) do
		if c:IsA("Decal") then c.Transparency = on and 1 or 0 end
	end
end
local function korblox(on)
	local ch = LP.Character; local leg = ch and ch:FindFirstChild("Right Leg"); if not leg then return end
	if on then
		if not leg:FindFirstChild("KorbloxMesh") then
			for _, v in ipairs(leg:GetChildren()) do if v:IsA("SpecialMesh") then v:Destroy() end end
			mk("SpecialMesh", { Name = "KorbloxMesh", MeshId = "rbxassetid://902942096", TextureId = "rbxassetid://902843398", Offset = Vector3.new(0, .7, 0) }, leg)
		end
	else
		local m = leg:FindFirstChild("KorbloxMesh"); if m then m:Destroy() end
	end
end
local accOrig = setmetatable({}, { __mode = "k" })
local function hideAcc(on)
	local ch = LP.Character; if not ch then return end
	for _, a in ipairs(ch:GetChildren()) do
		if a:IsA("Accessory") then
			local h = a:FindFirstChild("Handle")
			if h then
				if on then accOrig[h] = accOrig[h] or h.Transparency; h.Transparency = 1
				elseif accOrig[h] then h.Transparency = accOrig[h] end
			end
		end
	end
end
bind(LP.CharacterAdded, function()
	task.wait(.6)
	if F.Headless then headless(true) end
	if F.Korblox then korblox(true) end
	if F.HideAcc then hideAcc(true) end
	lockTarget = nil
end)

-- Animation packs
local Packs = {
	Bubbly    = { idle = 910004836, walk = 910034870, run = 910025107, jump = 910016857, fall = 910001910, climb = 909997997 },
	Zombie    = { idle = 616158929, walk = 616168032, run = 616163682, jump = 616161997, fall = 616157476, climb = 616156119 },
	Stylish   = { idle = 616136790, walk = 616146177, run = 616140816, jump = 616139451, fall = 616134815, climb = 616133594 },
	Toy       = { idle = 782841498, walk = 782843345, run = 782842708, jump = 782847020, fall = 782846423, climb = 782843869 },
	Mage      = { idle = 707742142, walk = 707897309, run = 707861613, jump = 707853694, fall = 707829716, climb = 707826056 },
	Pirate    = { idle = 750781874, walk = 750785693, run = 750783738, jump = 750782230, fall = 750780242, climb = 750779899 },
	Astronaut = { idle = 891621366, walk = 891667138, run = 891636393, jump = 891627522, fall = 891617961, climb = 891609353 },
}
local PackOrder = { "Bubbly", "Zombie", "Stylish", "Toy", "Mage", "Pirate", "Astronaut" }
local origAnims = {}
local function captureAnims()
	local ch = LP.Character; local an = ch and ch:FindFirstChild("Animate"); if not an then return end
	origAnims = {}
	for _, kind in ipairs({ "idle", "walk", "run", "jump", "fall", "climb" }) do
		local f = an:FindFirstChild(kind)
		if f then
			origAnims[kind] = {}
			for _, a in ipairs(f:GetChildren()) do if a:IsA("Animation") then origAnims[kind][a] = a.AnimationId end end
		end
	end
end
local function setAnim(kind, id)
	local ch = LP.Character; local an = ch and ch:FindFirstChild("Animate"); local f = an and an:FindFirstChild(kind); if not f then return end
	for _, a in ipairs(f:GetChildren()) do
		if a:IsA("Animation") then
			if id then a.AnimationId = "rbxassetid://" .. id
			elseif origAnims[kind] and origAnims[kind][a] then a.AnimationId = origAnims[kind][a] end
		end
	end
end
local function reloadAnimate()
	local ch = LP.Character; local an = ch and ch:FindFirstChild("Animate"); local h = hum(); if not an or not h then return end
	an.Disabled = true
	local animator = h:FindFirstChildOfClass("Animator")
	if animator then for _, t in ipairs(animator:GetPlayingAnimationTracks()) do t:Stop() end end
	task.wait(.05); an.Disabled = false
end
local function applyPack(name)
	local p = Packs[name]; if not p then return end
	for kind, id in pairs(p) do setAnim(kind, id) end
	reloadAnimate(); Notify("pack: " .. name)
end
local function applyMix()
	for kind, key in pairs({ idle = "MixIdle", walk = "MixWalk", run = "MixRun", jump = "MixJump" }) do
		local pk = F[key]
		setAnim(kind, (pk and Packs[pk]) and Packs[pk][kind] or nil)
	end
	reloadAnimate(); Notify("mix applied")
end
bind(LP.CharacterAdded, function() task.wait(1); captureAnims() end)
captureAnims()

-- Skins (fixed MeshId & TextureID/TextureId handling)
local SkinWeapons = { "DoubleBarrel", "Revolver", "TacticalShotgun", "SMG", "Shotgun", "Knife" }
local skinDropdowns = {}
local skinOrig = setmetatable({}, { __mode = "k" })
local function skinRoot()
	for _, n in ipairs({ "Skins", "GunSkins", "WeaponSkins", "SkinList", "SkinsFolder" }) do
		local f = RS:FindFirstChild(n, true)
		if f then return f end
	end
end
local function refreshSkins()
	local root = skinRoot()
	for _, w in ipairs(SkinWeapons) do
		local list = { "Default" }
		local f = root and root:FindFirstChild(w, true)
		if f then for _, c in ipairs(f:GetChildren()) do list[#list + 1] = c.Name end end
		if skinDropdowns[w] then skinDropdowns[w].SetValues(list) end
	end
	Notify(root and "skin list refreshed" or "no skin folder found in this game")
end
local function getTexture(inst)
	if inst:IsA("MeshPart") then return inst.TextureID end
	if inst:IsA("SpecialMesh") then return inst.TextureId end
	return ""
end
local function setTexture(inst, val)
	if inst:IsA("MeshPart") then inst.TextureID = val
	elseif inst:IsA("SpecialMesh") then inst.TextureId = val end
end
local function applySkins()
	local root = skinRoot(); if not root then Notify("no skin folder found"); return end
	eachTool(function(tool)
		for _, w in ipairs(SkinWeapons) do
			if tool.Name:lower():find(w:lower(), 1, true) then
				local choice = F["Skin_" .. w]
				local f = root:FindFirstChild(w, true)
				local sk = f and choice and choice ~= "Default" and f:FindFirstChild(choice)
				local handle = tool:FindFirstChild("Handle")
				if sk and handle then
					local src = sk:FindFirstChildWhichIsA("MeshPart", true) or sk:FindFirstChildWhichIsA("SpecialMesh", true)
					local dst = handle:IsA("MeshPart") and handle or handle:FindFirstChildWhichIsA("SpecialMesh")
					if src and dst then
						skinOrig[dst] = skinOrig[dst] or { dst.MeshId, getTexture(dst) }
						dst.MeshId = src.MeshId
						setTexture(dst, getTexture(src))
					end
				end
			end
		end
	end)
end
local function removeSkins()
	for dst, o in pairs(skinOrig) do
		pcall(function()
			dst.MeshId = o[1]
			setTexture(dst, o[2])
		end)
	end
	skinOrig = setmetatable({}, { __mode = "k" })
	Notify("skins removed")
end

-- Cursor heart trail
local trail = {}
for i = 1, 22 do
	trail[i] = { l = mk("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(18, 18), Text = "♥",
		TextSize = 16, Visible = false, ZIndex = 700 }, Gui), t = 0, x = 0, y = 0 }
end
local trailI, trailAcc = 0, 0
local function trailStep(dt)
	if F.HeartTrail then
		trailAcc = trailAcc + dt
		if trailAcc > .035 then
			trailAcc = 0
			trailI = trailI % #trail + 1
			local pt = getAimScreenPoint()
			local p = trail[trailI]
			p.t, p.x, p.y = .7, pt.X + math.random(-4, 4), pt.Y + math.random(-4, 4)
			p.l.TextColor3 = Cur.accent; p.l.Visible = true
		end
	end
	for _, p in ipairs(trail) do
		if p.t > 0 then
			p.t = p.t - dt; p.y = p.y - dt * 28
			p.l.Position = UDim2.fromOffset(p.x, p.y); p.l.TextTransparency = 1 - math.max(p.t, 0) / .7
			if p.t <= 0 then p.l.Visible = false end
		end
	end
end

-- FPS
local function applyFPS() if setfpscap then pcall(setfpscap, F.FPSUnlock and (F.FPSTarget or 240) or 60) end end
Cleanups[#Cleanups + 1] = function() if setfpscap then pcall(setfpscap, 60) end end

--=========================================================== PAGES
-- 1 COMBAT
do
	local P = newPage(1)
	local c = P:Card("Silent Aim", 1)
	c:Toggle("SilentAim", "Silent Aim", false)
	c:Toggle("ShowFOV", "Show FOV", true)
	c:Dropdown("MobileAimMode", "Mobile Aim", { "Auto", "Screen Center", "Last Touch" }, "Auto")
	c:Toggle("RevolverBypass", "Revolver Bypass", false)
	c:Toggle("WallCheck", "Wall Check", true)
	c:Toggle("KnockCheck", "Knock Check", false)
	c:Slider("FOVRadius", "FOV Radius", 20, 600, 320)
	c:Dropdown("AimPart", "Aim Part", { "HumanoidRootPart", "Head", "UpperTorso", "LowerTorso" }, "HumanoidRootPart")
	c:Slider("Prediction", "Prediction", 0, .3, .12, nil, 2)
	c = P:Card("Trigger Bot", 2)
	c:Toggle("TriggerBot", "Trigger Bot", false)
	c:Slider("TriggerDelay", "Delay", 0, .5, .08, nil, 2)
	c = P:Card("Hitbox", 2)
	c:Toggle("Hitbox", "Hitbox Expander", false)
	c:Slider("HitboxSize", "Hitbox Size", 2, 30, 10)
	c = P:Card("Bullet Spread", 2)
	c:Toggle("NoSpread", "Bullet Spread", false)
end
-- 2 VISUAL
do
	local P = newPage(2)
	local c = P:Card("ESP", 1)
	c:Toggle("ESP", "ESP", false)
	c:Toggle("ESPBox", "Box", true)
	c:Toggle("ESPHealth", "Health", true)
	c:Toggle("ESPSnap", "Snapline", false)
	c:Toggle("ESPSkeleton", "Skeleton", false)
	c = P:Card("Lighting", 2)
	c:Button("Apply Da Hood Lighting", applyDHLighting)
	c:Button("Apply All Graphics FX", applyAllFX)
	c:Slider("Bloom", "Bloom", 0, 2, .4, function(v) fx("BloomEffect", "MilkBloom").Intensity = v end, 2)
	c:Slider("ClockTime", "Clock Time", 0, 24, 14, function(v) Lighting.ClockTime = v end, 1)
end
-- 3 MOVE
do
	local P = newPage(3)
	local c = P:Card("Spider Jump", 1)
	c:Toggle("SpiderJump", "Spider Jump (double-tap)", false)
	c:Slider("DTStrength", "DT Boost Strength", 10, 200, 45)
	c:Toggle("DTStacking", "DT Stacking", false)
	c = P:Card("Noclip", 1)
	c:Toggle("Noclip", "Noclip", false)
	c = P:Card("Speed Master", 2)
	c:Toggle("SpeedMaster", "Speed Master", false)
	c:Slider("SpeedValue", "Speed Value", 16, 300, 140)
end
-- 4 CLIPBOT
do
	local P = newPage(4)
	local c = P:Card("Clipbot", 1)
	c:Toggle("BHop", "Bunny Hop (hold jump)", false)
	c:Toggle("HighJump", "High Jump", false)
	c:Slider("JumpPower", "Jump Power", 50, 300, 120)
	c:Toggle("InfJump", "Infinite Jump (hold jump)", false)
	c:Toggle("DTBoost", "Double Tap Boost (tap space twice)", false)
	c = P:Card("Long & Super Jump", 2)
	c:Toggle("LongJump", "Long Jump", false)
	c:Keybind("KeyLong", "Long Jump Key", Enum.KeyCode.G, longJump)
	c:Slider("LongJumpPower", "Long Jump Power", 30, 250, 90)
	c:Toggle("SuperJump", "Super Jump", false)
	c:Keybind("KeySuper", "Super Jump Key", Enum.KeyCode.H, superJump)
	c:Slider("SuperJumpHeight", "Super Jump Height (studs)", 20, 400, 100)
end
-- 5 LOCK
do
	local P = newPage(5)
	local c = P:Card("Camlock", 1)
	c:Toggle("Camlock", "Enable Camlock", false, function(v) if not v then lockTarget = nil end end)
	c:Dropdown("CamPart", "Camlock Part", { "UpperTorso", "Head", "HumanoidRootPart", "LowerTorso" }, "UpperTorso")
	c:Slider("CamSmooth", "Camlock Smoothness %", 0, 95, 50)
	c:Keybind("KeyLock", "Lock / Unlock Key", Enum.KeyCode.Q, toggleLock)
	c = P:Card("Hood Customs Lock", 1)
	c:Toggle("HCSilentAim", "HC Silent Aim", false)
	c:Toggle("HCWallCheck", "HC Wall Check", false)
	c = P:Card("Flamelock", 2)
	c:Toggle("Flamelock", "Enable Flamelock", false)
	c = P:Card("Force Hit", 2)
	c:Toggle("ForceHit", "Force Hit", false)
	c:Dropdown("FHMode", "FH Mode", { "Fire", "Click", "Shoot" }, "Fire")
	c = P:Card("HC Godmode", 2)
	c:Toggle("HCGodmode", "HC Godmode", false, function(v) if v then Notify("client-side only, may not stop server damage") end end)
end
-- 6 CHAR
do
	local P = newPage(6)
	local c = P:Card("Character", 1)
	c:Toggle("Headless", "Headless", false, headless)
	c:Toggle("Korblox", "Korblox (R6)", false, korblox)
	c:Toggle("HideAcc", "Hide Accessories", false, hideAcc)
	c = P:Card("Spin & Camera", 2)
	c:Toggle("SpinBot", "Spin Bot", false)
	c:Slider("SpinSpeed", "Spin Speed", 5, 100, 30)
	c:Toggle("FOVOn", "Custom FOV", false, function(v) if not v then cam().FieldOfView = 70 end end)
	c:Slider("FOVValue", "FOV", 40, 120, 90)
	c = P:Card("Utility", 1)
	c:Toggle("AntiAFK", "Anti AFK", true)
	c:Button("Reset Character", function() local h = hum(); if h then h.Health = 0 end end)
	c:Button("Rejoin Server", function() TeleportService:Teleport(game.PlaceId, LP) end)
end
-- 7 ANIMS
do
	local P = newPage(7)
	local c = P:Card("Animation Packs", 1)
	for _, n in ipairs(PackOrder) do c:Button(n, function() applyPack(n) end) end
	c = P:Card("Mix & Match", 2)
	local opts = { "Default" }
	for _, n in ipairs(PackOrder) do opts[#opts + 1] = n end
	c:Dropdown("MixIdle", "Idle", opts, "Default")
	c:Dropdown("MixWalk", "Walk", opts, "Default")
	c:Dropdown("MixRun", "Run", opts, "Default")
	c:Dropdown("MixJump", "Jump", opts, "Default")
	c:Button("Apply Mix", applyMix)
end
-- 8 SKINS
do
	local P = newPage(8)
	local c = P:Card("Skin Changer", 1)
	c:Toggle("SkinChanger", "Skin Changer", false, function(v) if v then applySkins() end end)
	c:Button("Apply Now", applySkins)
	c:Button("Refresh Skin List", refreshSkins)
	c:Button("Remove All Skins", removeSkins)
	local c2 = P:Card("Hood Customs Skins", 2)
	for _, w in ipairs({ "DoubleBarrel", "Revolver", "TacticalShotgun", "SMG", "Shotgun" }) do
		skinDropdowns[w] = c2:Dropdown("Skin_" .. w, w, { "Default" }, "Default")
	end
	local c3 = P:Card("Knife Skin", 1)
	skinDropdowns.Knife = c3:Dropdown("Skin_Knife", "Knife", { "Default" }, "Default")
end
-- 9 TWEAKS
do
	local P = newPage(9)
	local c = P:Card("Delay Changer", 1)
	c:Toggle("DelayChanger", "Delay Changer", false)
	c:Slider("RevolverDelay", "Revolver Delay", 0, 1, .03, nil, 2)
	c:Slider("DoubleBarrelDelay", "Double-Barrel Delay", 0, 1, .3, nil, 2)
	c = P:Card("FPS", 2)
	c:Toggle("FPSUnlock", "FPS Unlocker", false, applyFPS)
	c:Slider("FPSTarget", "FPS Target", 30, 360, 240, applyFPS)
end
-- 10 SYSTEM
do
	local P = newPage(10)
	local c = P:Card("Theme Presets", 1)
	for _, n in ipairs(ThemeOrder) do c:Button(n, function() applyTheme(n) end) end
	local c2 = P:Card("Piano", 2)
	c2:Toggle("KeySounds", "Key Sounds", true)
	c2:Slider("PianoVolume", "Volume", 0, 1, .6, nil, 2)
	c2:Toggle("HeartTrail", "Heart Cursor Trail", true)
	c2:Toggle("FlowGrad", "Flowing Gradient", true)
	c2:Toggle("Heartbeat", "Heartbeat Line", true, function(v) ecgClip.Visible = v; bpm.Visible = v end)
	local c3 = P:Card("Stickers", 2)
	c3:Dropdown("StickerStyle", "Sticker Style", { "Theme Default", "Bunny", "Bear", "Heart", "Star", "Bow", "Off" }, "Theme Default", refreshStickers)
	c3:Toggle("CustomSticker", "Custom Sticker Color", false, refreshStickers)
	c3:Slider("StickerHue", "Sticker Hue", 0, 360, 300, refreshStickers)
	local c4 = P:Card("Panel", 1)
	c4:Toggle("Notify", "Notifications", true)
	c4:Keybind("KeyUI", "Show / Hide Panel", CONFIG.ToggleKey, function() Root.Visible = not Root.Visible end)
	c4:Button("Save Config", function() Panel.Save() end)
	c4:Button("Load Config", function() Panel.Load() end)
	c4:Button("Unload Panel", function() Panel.Unload() end)
end
-- 11 DEVS
do
	local P = newPage(11)
	local c = P:Card("nexus", 1)
	c:Label("made by nexus ♡")
	c:Label(".gg/znwCgvzBgu")
	c:Button("copy discord", function() if setclipboard then setclipboard(".gg/znwCgvzBgu"); Notify("copied!") end end)
	c = P:Card("about", 2)
	c:Label("lace · lock · piano edition")
	c:Label("RightShift = show / hide panel")
	c:Label("keys sound better with sound on ♪")
end
Panel.Tabs = Pages
captureAnims()

--=========================================================== CONFIG SAVE / LOAD
local CFG = "MilkPanel/config.json"
function Panel.Save()
	if not writefile then Notify("executor has no writefile"); return end
	pcall(function()
		if makefolder and isfolder and not isfolder("MilkPanel") then makefolder("MilkPanel") end
		writefile(CFG, HttpService:JSONEncode(F))
		Notify("config saved")
	end)
end
function Panel.Load()
	if not (isfile and readfile and isfile(CFG)) then return end
	local ok, d = pcall(function() return HttpService:JSONDecode(readfile(CFG)) end)
	if not ok or type(d) ~= "table" then return end
	Panel.Loading = true
	if d.Theme then applyTheme(d.Theme) end
	for k, v in pairs(d) do if Setters[k] then pcall(Setters[k], v) end end
	Panel.Loading = false
	refreshStickers()
end

--=========================================================== MAIN LOOPS
pcall(function() return Svc("VirtualUser") end)
bind(LP.Idled, function()
	if F.AntiAFK then pcall(function() local vu = Svc("VirtualUser"); vu:CaptureController(); vu:ClickButton2(Vector2.new()) end) end
end)

local t0 = os.clock()
bind(RunService.RenderStepped, function(dt)
	if not Panel.Running then return end
	local now = os.clock()
	local c = cam()
	local aimPt = getAimScreenPoint()
	fovCircle.Visible = (F.SilentAim or F.HCSilentAim) and F.ShowFOV and true or false
	if fovCircle.Visible then
		local r = (F.FOVRadius or 320) * 2
		fovCircle.Size = UDim2.fromOffset(r, r); fovCircle.Position = UDim2.fromOffset(aimPt.X, aimPt.Y)
	end
	if F.SilentAim or F.HCSilentAim or F.ForceHit or F.Flamelock then
		local wall = (F.SilentAim and F.WallCheck) or (F.HCSilentAim and F.HCWallCheck)
		local part = pickTarget(F.AimPart or "HumanoidRootPart", F.FOVRadius or 320, wall, F.KnockCheck)
		SilentTarget = part and { part = part, pos = part.Position + part.AssemblyLinearVelocity * (F.Prediction or 0) } or nil
	else SilentTarget = nil end
	if F.Camlock and lockTarget then
		if lockTarget.Parent and lockTarget.Parent:FindFirstChildOfClass("Humanoid") and lockTarget.Parent.Humanoid.Health > 0 then
			local goal = CFrame.new(c.CFrame.Position, lockTarget.Position)
			c.CFrame = c.CFrame:Lerp(goal, math.clamp(1 - (F.CamSmooth or 50) / 100, .03, 1))
		else lockTarget = nil end
	end
	if F.FOVOn then c.FieldOfView = F.FOVValue or 90 end
	updateESP()
	trailStep(dt)
	if F.FlowGrad then bgG.Offset = Vector2.new(math.sin((now - t0) * .35) * .3, 0) end
	if F.Heartbeat then
		ecgStrip.Position = UDim2.fromOffset(-((now - t0) * 70 % 170), 0)
	end
end)
local lastBpm = 0
bind(RunService.Heartbeat, function(dt)
	if not Panel.Running then return end
	local now = os.clock()
	pcall(moveStep, dt, now)
	pcall(toolStep, now)
	pcall(hitboxStep)
	if now - lastBpm > 2.5 then lastBpm = now; bpm.Text = "♥ " .. math.random(72, 82) .. " BPM" end
end)

--=========================================================== WINDOW BUTTONS + FAB
local minimized = false
btnMin.MouseButton1Click:Connect(function()
	minimized = not minimized
	Body.Visible = not minimized
	TweenService:Create(Root, TweenInfo.new(.25), { Size = UDim2.fromOffset(WIN_W, minimized and 104 or WIN_H) }):Play()
end)
btnClose.MouseButton1Click:Connect(function() Root.Visible = false end)

local Fab = mk("TextButton", { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 12, .45, 0), Text = "🎀", TextSize = 24, AutoButtonColor = false, ZIndex = 800 }, Gui)
T(Fab, "BackgroundColor3", "panel"); corner(Fab, 23); stroke(Fab, "accent", 2)
local fabDrag = makeDraggable(Fab, Fab)
Fab.Activated:Connect(function() if not fabDrag.moved then Root.Visible = not Root.Visible end end)

--=========================================================== UNLOAD
function Panel.Unload()
	Panel.Running = false
	for _, fn in ipairs(Cleanups) do pcall(fn) end
	local h = hum(); if h and wsApplied then h.WalkSpeed = 16 end
	for _, c2 in ipairs(Panel.Conns) do pcall(function() c2:Disconnect() end) end
	for _, o in ipairs(Panel.Objs) do pcall(function() o:Destroy() end) end
	for _, h2 in pairs(hlFallback) do pcall(function() h2:Destroy() end) end
	getgenv().MilkPanel = nil
end

--=========================================================== START
applyTheme("Dolly Purple")
selectTab(1)
Panel.Load()
refreshStickers()
task.delay(1.7, function()
	if not Panel.Running then return end
	Splash:Destroy()
	Root.Visible = true
	selectTab(currentTab)
	Notify("panel loaded ♡  (RightShift hides it)")
	if not hooksOk then Notify("no hookmetamethod: silent aim disabled") end
	if not hasDrawing then Notify("no Drawing API: ESP uses highlight") end
end)
print("[milk control panel] loaded - made by nexus | .gg/znwCgvzBgu")


--[[ LOCAL CATALOG v2 | client-only | no RemoteEvents ]]
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local AES = game:GetService("AvatarEditorService")
local MPS = game:GetService("MarketplaceService")
local Lp = Players.LocalPlayer

-- موضع الزر العلوي بجانب الترس (nil = تلقائي). تقدر تسحب الزر بإصبعك وينحفظ مكانه
local BUTTON_SIZE, BUTTON_X, BUTTON_Y = nil, nil, nil
local FILE = "LocalCatalog_v2.json" -- حفظ الأزياء (executor: writefile)

------------------------------------------------------------------ theme / helpers
local C = {
	panel = Color3.fromRGB(16, 18, 44), card = Color3.fromRGB(22, 25, 58), dark = Color3.fromRGB(8, 9, 24),
	line = Color3.fromRGB(160, 150, 240), lineDim = Color3.fromRGB(100, 100, 175),
	text = Color3.fromRGB(240, 240, 255), sub = Color3.fromRGB(170, 172, 215),
	green = Color3.fromRGB(46, 214, 120), red = Color3.fromRGB(215, 60, 70), gold = Color3.fromRGB(255, 214, 70),
}
local FONT, BOLD = Enum.Font.GothamMedium, Enum.Font.GothamBold

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props or {}) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end
local function corner(i, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, i) end
local function stroke(i, c, t)
	return new("UIStroke", {Color = c or C.lineDim, Thickness = t or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, i)
end
local function btn(parent, text, props, bg)
	bg = bg or C.card
	local b = new("TextButton", {Text = text, Font = BOLD, TextSize = 13, TextColor3 = C.text, BackgroundColor3 = bg,
		AutoButtonColor = false, BorderSizePixel = 0}, parent)
	for k, v in pairs(props or {}) do b[k] = v end
	corner(b, 8)
	local over = bg:Lerp(Color3.new(1, 1, 1), 0.14)
	b.MouseEnter:Connect(function() TS:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = over}):Play() end)
	b.MouseLeave:Connect(function() TS:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = bg}):Play() end)
	return b
end
local function enumName(v) return typeof(v) == "EnumItem" and v.Name or tostring(v) end
local function A(n) local ok, v = pcall(function() return Enum.AvatarAssetType[n] end) return ok and v or nil end
local function B(n) local ok, v = pcall(function() return Enum.BundleType[n] end) return ok and v or nil end
local function alist(l) local t = {} for _, n in ipairs(l) do local v = A(n) if v then t[#t + 1] = v end end return t end
local function blist(l) local t = {} for _, n in ipairs(l) do local v = B(n) if v then t[#t + 1] = v end end return t end
local function thumb(it)
	if it.Kind == "Bundle" then return "rbxthumb://type=BundleThumbnail&id=" .. it.Id .. "&w=150&h=150" end
	return "rbxthumb://type=Asset&id=" .. it.Id .. "&w=150&h=150"
end
local function key(it) return it.Kind .. it.Id end
local function retry(f)
	for i = 1, 3 do
		local ok, r = pcall(f)
		if ok then return r end
		task.wait(0.8 * i)
	end
end
local function guiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	return Lp:WaitForChild("PlayerGui")
end

------------------------------------------------------------------ saved data (outfits / favorites / button pos)
local Data = {outfits = {}, favs = {}, btn = nil, users = {}}
pcall(function()
	if isfile and isfile(FILE) then
		local d = HttpService:JSONDecode(readfile(FILE))
		if type(d) == "table" then Data.outfits = d.outfits or {}; Data.favs = d.favs or {}; Data.btn = d.btn; Data.users = d.users or {}; Data.keep = d.keep; Data.last = d.last end
	end
end)
local function save() pcall(function() if writefile then writefile(FILE, HttpService:JSONEncode(Data)) end end) end

------------------------------------------------------------------ avatar constants
local PROP = {Shirt = "Shirt", Pants = "Pants", TShirt = "GraphicTShirt", Face = "Face", Head = "Head", Torso = "Torso",
	LeftArm = "LeftArm", RightArm = "RightArm", LeftLeg = "LeftLeg", RightLeg = "RightLeg"}
local ANIM_PROPS = {"IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation"}
for _, n in ipairs(ANIM_PROPS) do PROP[n] = n end
PROP.DynamicHead = "Head"; PROP.MoodAnimation = "MoodAnimation"
local ACC = {Hat = "Hat", HairAccessory = "Hair", FaceAccessory = "Face", NeckAccessory = "Neck", ShoulderAccessory = "Shoulder",
	FrontAccessory = "Front", BackAccessory = "Back", WaistAccessory = "Waist", TShirtAccessory = "TShirt", ShirtAccessory = "Shirt",
	PantsAccessory = "Pants", JacketAccessory = "Jacket", SweaterAccessory = "Sweater", ShortsAccessory = "Shorts",
	LeftShoeAccessory = "LeftShoe", RightShoeAccessory = "RightShoe", DressSkirtAccessory = "DressSkirt",
	EyebrowAccessory = "Eyebrow", EyelashAccessory = "Eyelash"}
local REV = {}
for k, v in pairs(ACC) do REV[v] = k end
local LAYERED = {TShirtAccessory = true, ShirtAccessory = true, PantsAccessory = true, JacketAccessory = true,
	SweaterAccessory = true, ShortsAccessory = true, LeftShoeAccessory = true, RightShoeAccessory = true, DressSkirtAccessory = true}
local STACK = {Hat = true, FaceAccessory = true, NeckAccessory = true, ShoulderAccessory = true,
	FrontAccessory = true, BackAccessory = true, WaistAccessory = true}
local function groupOf(t)
	if t == "HairAccessory" then return "Hair" end
	if STACK[t] then return "Accessories" end
	if LAYERED[t] then return "Layered Clothing" end
	if t == "Shirt" or t == "Pants" or t == "TShirt" then return "Classic Clothing" end
	if t == "Face" then return "Face" end
	if t:find("Animation") then return "Animations" end
	if ACC[t] then return "Accessories" end
	return "Body Parts"
end
local SKINS = {{234, 184, 146}, {204, 142, 105}, {253, 234, 141}, {240, 213, 160}, {124, 92, 70}, {105, 64, 40},
	{248, 248, 248}, {163, 162, 165}, {27, 42, 53}, {159, 243, 233}, {255, 175, 200}, {180, 210, 228}}

------------------------------------------------------------------ categories
local function subs(...) return {{"All"}, {"Free", free = true}, ...} end
local CATS = {
	{id = "Inventory", label = "Inventory", kind = "inv"},
	{id = "Recent", label = "Recent", kind = "recent"},
	{id = "Combos", label = "Combos", kind = "combos"},
	{id = "Favorites", label = "Favorites", kind = "favs"},
	{id = "Loader", label = "Outfit Loader", kind = "loader"},
	{id = "Body", label = "Body", kind = "body", subs = {{"Skin", panel = "skin"}, {"Size", panel = "size"},
		{"Head", types = {"Head", "DynamicHead"}}, {"Torso", types = {"Torso"}}, {"L.Arm", types = {"LeftArm"}}, {"R.Arm", types = {"RightArm"}},
		{"L.Leg", types = {"LeftLeg"}}, {"R.Leg", types = {"RightLeg"}}, {"Bundles", bundles = {"BodyParts"}}}},
	{id = "NewYear", label = "New Year", event = true, keyword = "New Year", subs = subs()},
	{id = "Featured", label = "Featured", filter = "Featured", banner = true, subs = subs()},
	{id = "Accessories", label = "Accessories", types = {"Hat", "FaceAccessory", "NeckAccessory", "ShoulderAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory"},
		subs = subs({"Hat", types = {"Hat"}}, {"Face", types = {"FaceAccessory"}}, {"Neck", types = {"NeckAccessory"}},
			{"Shoulder", types = {"ShoulderAccessory"}}, {"Front", types = {"FrontAccessory"}}, {"Back", types = {"BackAccessory"}}, {"Waist", types = {"WaistAccessory"}})},
	{id = "Hair", label = "Hair", types = {"HairAccessory"}, subs = subs()},
	{id = "Clothing", label = "Clothing", types = {"Shirt", "Pants", "TShirt", "TShirtAccessory", "ShirtAccessory", "PantsAccessory", "JacketAccessory", "SweaterAccessory", "ShortsAccessory", "DressSkirtAccessory"},
		subs = subs({"Layered", types = {"TShirtAccessory", "ShirtAccessory", "PantsAccessory", "JacketAccessory", "SweaterAccessory", "ShortsAccessory", "DressSkirtAccessory"}},
			{"T-Shirts", types = {"TShirt"}}, {"Classic", types = {"Shirt", "Pants"}}, {"Jackets", types = {"JacketAccessory"}},
			{"Shirts", types = {"ShirtAccessory", "TShirtAccessory"}}, {"Sweaters", types = {"SweaterAccessory"}}, {"Shorts", types = {"ShortsAccessory"}},
			{"Dress/Skirts", types = {"DressSkirtAccessory"}}, {"Shoes", types = {"LeftShoeAccessory", "RightShoeAccessory"}})},
	{id = "Faces", label = "Faces", types = {"Face"}, subs = subs()},
	{id = "Animations", label = "Animations", bundles = {"Animations"}, banner = true,
		subs = {{"All"}, {"Anim Packs", bundles = {"Animations"}}, {"Emotes", types = {"EmoteAnimation"}}}},
	{id = "Collectibles", label = "Collectibles", filter = "Collectibles", subs = {{"All"}}},
	{id = "Gear", label = "Gear", web = 5, subs = {{"All"}}},
}
local CAT = {}
for _, c in ipairs(CATS) do CAT[c.id] = c end

------------------------------------------------------------------ state
local State = {subIdx = 1, keyword = "", token = 0, busy = false, finished = false, src = nil, worn = {}, recent = {}, cart = {},
	gear = {}, cards = {}, cols = 5, cell = 0, rev = 0, toastK = 0, auto = true, focus = false, inspect = false,
	parts = {}, scales = {}, bodySel = 1, dirty = false}
local X = {}   -- everything new lives in this one table
local load, showHome, showGrid, setCat, refreshChecks, tryItem, toggleItem, openCart, scheduleApply, renderCombos

------------------------------------------------------------------ GUI root
local gui = new("ScreenGui", {Name = "LocalCatalog2", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
gui.Parent = guiParent()
local window = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, gui)

local toastLbl = new("TextLabel", {TextWrapped = true, Size = UDim2.fromOffset(420, 46), Position = UDim2.new(0.5, -210, 1, -90), BackgroundColor3 = C.dark,
	TextColor3 = C.text, Font = FONT, TextSize = 14, Visible = false, ZIndex = 200}, gui)
corner(toastLbl, 10); stroke(toastLbl, C.line)
local function toast(t)
	toastLbl.Text = t; toastLbl.Visible = true
	State.toastK += 1
	local k = State.toastK
	task.delay(2.4, function() if State.toastK == k then toastLbl.Visible = false end end)
end

local function panel(parent, pos, size)
	local f = new("Frame", {Position = pos, Size = size, BackgroundColor3 = C.panel, BackgroundTransparency = 0.12}, parent)
	corner(f, 10); stroke(f, C.line, 2)
	return f
end
local function modal(size)
	local dim = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
		Text = "", AutoButtonColor = false, ZIndex = 40}, window)
	local box = new("Frame", {Size = size, Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.panel}, dim)
	corner(box, 12); stroke(box, C.line, 2)
	local x = btn(box, "X", {Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -40, 0, 8), TextSize = 14}, C.red)
	local function close() dim:Destroy() end
	x.Activated:Connect(close)
	return box, close
end
local function label(parent, text, props)
	local l = new("TextLabel", {BackgroundTransparency = 1, Text = text, Font = BOLD, TextSize = 14, TextColor3 = C.text}, parent)
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end

------------------------------------------------------------------ top button (next to the settings gear)
local H = workspace.CurrentCamera.ViewportSize.Y
local bSize = BUTTON_SIZE or math.floor(H * 0.1056)
local bx = (Data.btn and Data.btn[1]) or BUTTON_X or math.floor(H * 1.118)
local by = (Data.btn and Data.btn[2]) or BUTTON_Y or math.floor(H * 0.0306)
do   -- keep the button on screen (a saved / default spot can be outside the screen on some phones)
	local vp = workspace.CurrentCamera.ViewportSize
	bx = math.clamp(bx, 4, math.max(4, vp.X - bSize - 4)); by = math.clamp(by, 4, math.max(4, vp.Y - bSize - 4))
end
local topBtn = new("TextButton", {Size = UDim2.fromOffset(bSize, bSize), Position = UDim2.fromOffset(bx, by), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.3, Text = "👕", TextSize = math.floor(bSize * 0.5), AutoButtonColor = false, ZIndex = 100}, gui)
corner(topBtn, bSize / 2)

local function toggleWindow()
	window.Visible = not window.Visible
	if window.Visible and not State.opened then State.opened = true; showHome() end
end
do
	local dragStart, startPos, moved
	topBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragStart, startPos, moved = i.Position, topBtn.Position, false
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End and dragStart then
					if moved then Data.btn = {topBtn.Position.X.Offset, topBtn.Position.Y.Offset}; save() else toggleWindow() end
					dragStart = nil
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragStart and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			if d.Magnitude > 12 then moved = true end
			if moved then topBtn.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y) end
		end
	end)
	UIS.InputBegan:Connect(function(i, gp) if not gp and i.KeyCode == Enum.KeyCode.RightShift then toggleWindow() end end)
end

------------------------------------------------------------------ left column: preview / toolbar / worn strip
local view = new("ViewportFrame", {Position = UDim2.fromScale(0.018, 0.165), Size = UDim2.fromScale(0.255, 0.545),
	BackgroundColor3 = Color3.fromRGB(110, 85, 80), Ambient = Color3.fromRGB(175, 175, 175), LightColor = Color3.new(1, 1, 1),
	LightDirection = Vector3.new(-1, -1, -1), ClipsDescendants = true}, window)
corner(view, 10); stroke(view, C.line, 2)
new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(50, 42, 90), Color3.fromRGB(170, 125, 85))}, view)
local world = new("WorldModel", {}, view)
local cam = new("Camera", {FieldOfView = 35}, view)
view.CurrentCamera = cam

local bFace = btn(view, "🙂", {Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(8, 8), TextSize = 18, ZIndex = 5}, C.dark)
local bUndo = btn(view, "↩", {Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -42, 0, 8), TextSize = 20, ZIndex = 5}, C.dark)
local animBar = new("Frame", {Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 1, -30), BackgroundTransparency = 1, ZIndex = 5}, view)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4)}, animBar)

local toolbar = panel(window, UDim2.fromScale(0.018, 0.725), UDim2.fromScale(0.255, 0.085))
new("UIGridLayout", {CellSize = UDim2.new(1 / 6, -6, 1, -10), CellPadding = UDim2.fromOffset(6, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center}, toolbar)
local function tbtn(text) return btn(toolbar, text, {TextSize = 17}, C.dark) end
local tLink, tCart, tReset, tTrash, tSave, tAuto = tbtn(""), tbtn("🛒"), tbtn("🔄"), tbtn("🗑"), tbtn("💾"), tbtn("👤")
do -- Roblox-style logo on the first button
	local o = new("Frame", {Size = UDim2.fromOffset(15, 15), Position = UDim2.new(0.5, -7, 0.5, -7), BackgroundColor3 = C.text, Rotation = 20, BorderSizePixel = 0}, tLink)
	corner(o, 3)
	new("Frame", {Size = UDim2.fromScale(0.36, 0.36), Position = UDim2.fromScale(0.32, 0.32), BackgroundColor3 = C.dark, BorderSizePixel = 0}, o)
end

local strip = new("ScrollingFrame", {Position = UDim2.fromScale(0.018, 0.825), Size = UDim2.fromScale(0.255, 0.14), BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
	ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0}, window)
corner(strip, 10); stroke(strip, C.line, 2)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center}, strip)
new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, strip)

------------------------------------------------------------------ preview rig
local Preview = {}
local yaw, dragging, lastX = 0.6, false, 0
view.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = true; lastX = i.Position.X end
end)
UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		yaw -= (i.Position.X - lastX) * 0.012; lastX = i.Position.X
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
RS.RenderStepped:Connect(function(dt)
	if not window.Visible then return end
	if not dragging then yaw += dt * 0.4 end
	local d, ty = 9, 3
	if State.focus then d, ty = 4.2, 4.6 end
	cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(yaw) * d, ty + 0.8, math.cos(yaw) * d), Vector3.new(0, ty, 0))
end)
bFace.Activated:Connect(function() State.focus = not State.focus end)

local function stopAnim() if Preview.track then pcall(function() Preview.track:Stop() end) Preview.track = nil end end
local function playAnim(id)
	stopAnim()
	local hum = Preview.hum
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	local a = new("Animation", {AnimationId = "rbxassetid://" .. id})
	local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
	if ok and tr then tr.Looped = true; tr:Play(); Preview.track = tr else toast("Can't preview this animation") end
end
local function playDescAnim(n)
	local id = State.desc and State.desc[n .. "Animation"]
	if id and id ~= 0 then playAnim(id) end
end
local pills = {}
for _, n in ipairs({"Idle", "Walk", "Run", "Jump", "Fall", "Climb"}) do
	local p = btn(animBar, n, {Size = UDim2.fromOffset(44, 22), TextSize = 10, Visible = false}, C.dark)
	p.Activated:Connect(function() playDescAnim(n) end)
	pills[n] = p
end
local function refreshAnimBar()
	for n, p in pairs(pills) do
		local id = State.desc and State.desc[n .. "Animation"]
		p.Visible = id ~= nil and id ~= 0
	end
end

local function loadPreview(desc, cb)
	State.rev += 1
	local my = State.rev
	task.spawn(function()
		local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, State.rig or Enum.HumanoidRigType.R15) end)
		if not ok or not model or my ~= State.rev then if ok and model then model:Destroy() end return end
		stopAnim()
		if Preview.model then Preview.model:Destroy() end
		local hrp = model:FindFirstChild("HumanoidRootPart")
		if hrp then hrp.Anchored = true; hrp.CFrame = CFrame.new(0, 3, 0) end
		model.Parent = world
		Preview.model = model
		Preview.hum = model:FindFirstChildOfClass("Humanoid")
		refreshAnimBar()
		if cb then cb() end
	end)
end

------------------------------------------------------------------ outfit logic
local function myHumanoid() local c = Lp.Character return c and c:FindFirstChildOfClass("Humanoid") end

local function applyPart(d, id, t)
	if PROP[t] then d[PROP[t]] = id return end
	local at = ACC[t]
	if not at then return end
	local accs = d:GetAccessories(true)
	if not STACK[t] then
		for i = #accs, 1, -1 do if accs[i].AccessoryType == Enum.AccessoryType[at] then table.remove(accs, i) end end
	end
	table.insert(accs, {AssetId = id, AccessoryType = Enum.AccessoryType[at], IsLayered = LAYERED[t] or false, Order = #accs + 1})
	d:SetAccessories(accs, true)
end

local function renderStrip()
	for _, c in ipairs(strip:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	local function add(img, onClick)
		local b = new("ImageButton", {Size = UDim2.fromScale(0, 0.82), BackgroundColor3 = C.dark, BackgroundTransparency = 0.2, Image = img}, strip)
		new("UIAspectRatioConstraint", {AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height}, b)
		corner(b, 8); stroke(b, C.lineDim)
		if onClick then b.Activated:Connect(onClick) end
	end
	if State.base then
		for _, a in ipairs(State.base:GetAccessories(true)) do
			add("rbxthumb://type=Asset&id=" .. a.AssetId .. "&w=150&h=150", function()   -- tap = take it off
				local l = State.base:GetAccessories(true)
				for i = #l, 1, -1 do if l[i].AssetId == a.AssetId and l[i].Order == a.Order then table.remove(l, i) break end end
				State.base:SetAccessories(l, true)
				State.rebuild(scheduleApply)
			end)
		end
	end
	for idx, w in ipairs(State.worn) do
		add(thumb(w.item), function() table.remove(State.worn, idx); State.rebuild(scheduleApply) end)
	end
end

function State.rebuild(cb)
	if not State.base then return end
	local d = State.base:Clone()
	for _, w in ipairs(State.worn) do
		for _, p in ipairs(w.parts) do pcall(applyPart, d, p.id, p.type) end
	end
	X.paint(d)
	State.desc = d
	renderStrip(); refreshChecks()
	loadPreview(d)
	if cb then cb() end   -- do not wait for the preview (it can fail in some games)
	X.saveLast()
end

function scheduleApply()
	State.dirty = true
	if not State.auto then return end
	State.applyTick = (State.applyTick or 0) + 1
	local my = State.applyTick
	task.delay(0.5, function()
		if my ~= State.applyTick then return end
		State.dirty = true
		task.spawn(X.applyLive)   -- local only
	end)
end
Lp.CharacterAdded:Connect(function(c)
	c:WaitForChild("Humanoid"); task.wait(1)
	X.fails = {}
	if State.dirty or #State.worn > 0 or State.skin then scheduleApply() end
end)

------------------------------------------------------------------ X: logic (saving / loading / applying / body)  -- kept in one table X, no extra locals
X.NUM = {"Shirt", "Pants", "GraphicTShirt", "Face", "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
	"IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation", "MoodAnimation",
	"BodyTypeScale", "HeightScale", "WidthScale", "DepthScale", "HeadScale", "ProportionScale"}
X.COL = {"HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor"}
X.CLOTH = {"Shirt", "Pants", "GraphicTShirt", "Face"}
X.BODY = {"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "BodyTypeScale", "HeightScale", "WidthScale", "DepthScale", "HeadScale", "ProportionScale",
	"HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor"}
X.ANIMS = {"IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation", "MoodAnimation"}
X.SCALES = {"HeightScale", "WidthScale", "DepthScale", "HeadScale", "ProportionScale", "BodyTypeScale"}
X.SCALEVAL = {HeightScale = "BodyHeightScale", WidthScale = "BodyWidthScale", DepthScale = "BodyDepthScale", HeadScale = "HeadScale",
	ProportionScale = "BodyProportionScale", BodyTypeScale = "BodyTypeScale"}
X.RANGE = {HeightScale = {0.5, 1.6}, WidthScale = {0.5, 1.4}, DepthScale = {0.5, 1.4}, HeadScale = {0.5, 1.5}, ProportionScale = {0, 1}, BodyTypeScale = {0, 1}}
X.PARTNAMES = {
	HeadColor = {"Head"},
	TorsoColor = {"UpperTorso", "LowerTorso", "Torso"},
	LeftArmColor = {"LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm"},
	RightArmColor = {"RightUpperArm", "RightLowerArm", "RightHand", "Right Arm"},
	LeftLegColor = {"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg"},
	RightLegColor = {"RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg"},
}
X.BCPROP = {HeadColor = "HeadColor3", TorsoColor = "TorsoColor3", LeftArmColor = "LeftArmColor3", RightArmColor = "RightArmColor3",
	LeftLegColor = "LeftLegColor3", RightLegColor = "RightLegColor3"}

function X.get(d, k) local ok, v = pcall(function() return d[k] end) if ok then return v end end
function X.set(d, k, v) pcall(function() d[k] = v end) end

-- HumanoidDescription  <->  plain table (JSON friendly)
function X.ser(d)
	local t = {n = {}, c = {}, a = {}}
	for _, k in ipairs(X.NUM) do local v = X.get(d, k) if type(v) == "number" then t.n[k] = v end end
	for _, k in ipairs(X.COL) do local v = X.get(d, k) if typeof(v) == "Color3" then t.c[k] = {v.R, v.G, v.B} end end
	local ok, accs = pcall(function() return d:GetAccessories(true) end)
	if ok and accs then
		for _, a in ipairs(accs) do
			t.a[#t.a + 1] = {id = a.AssetId, ty = enumName(a.AccessoryType), l = a.IsLayered and true or false, o = a.Order, p = a.Puffiness}
		end
	end
	return t
end
function X.de(t, into)
	local d = into or Instance.new("HumanoidDescription")
	if type(t) ~= "table" then return d end
	for k, v in pairs(t.n or {}) do X.set(d, k, v) end
	for k, c in pairs(t.c or {}) do if type(c) == "table" then X.set(d, k, Color3.new(c[1] or 0, c[2] or 0, c[3] or 0)) end end
	local accs = {}
	for i, a in ipairs(t.a or {}) do
		local ok, at = pcall(function() return Enum.AccessoryType[a.ty] end)
		if ok and at then accs[#accs + 1] = {AssetId = a.id, AccessoryType = at, IsLayered = a.l and true or false, Order = a.o or i, Puffiness = a.p} end
	end
	pcall(function() d:SetAccessories(accs, true) end)
	return d
end
function X.colsOut(m) local o = {} for k, c in pairs(m or {}) do o[k] = {c.R, c.G, c.B} end return o end
function X.colsIn(t) local o = {} for k, c in pairs(t or {}) do if type(c) == "table" then o[k] = Color3.new(c[1] or 0, c[2] or 0, c[3] or 0) end end return o end
function X.parseHex(s)
	s = tostring(s or ""):gsub("[#%s]", "")
	if #s ~= 6 or s:find("%X") then return nil end
	return Color3.fromRGB(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end
function X.hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
function X.shade(c, s)   -- s in [-1, 1]: negative = darker, positive = lighter
	if s >= 0 then return c:Lerp(Color3.new(1, 1, 1), s) end
	return c:Lerp(Color3.new(0, 0, 0), -s)
end
function X.clampScale(n, v)
	local r = X.RANGE[n]
	if not r then return v end
	return math.clamp(v, r[1], r[2])
end
function X.copyKeys(from, to, keys) for _, k in ipairs(keys) do local v = X.get(from, k) if v ~= nil then X.set(to, k, v) end end end
function X.later(f, wait)   -- debounce (sliders)
	X.lk = (X.lk or 0) + 1
	local k = X.lk
	task.delay(wait or 0.3, function() if k == X.lk then f() end end)
end

-- colours / sizes the user chose, written into a description
function X.paint(d)
	if State.skin then for _, n in ipairs(X.COL) do d[n] = State.skin end end
	for n, c in pairs(State.parts) do X.set(d, n, c) end
	for n, v in pairs(State.scales) do X.set(d, n, X.clampScale(n, v)) end
end
function X.colorOf(prop)
	if prop then return State.parts[prop] or State.skin or X.get(State.base, prop) or Color3.new(1, 1, 1) end
	return State.skin or X.get(State.base, "HeadColor") or Color3.new(1, 1, 1)
end
function X.scaleOf(n) return State.scales[n] or X.get(State.base, n) or 1 end

-- apply straight onto the live character (works even when ApplyDescription is refused / reset by the game)
function X.forceLive(d)
	local ch = Lp.Character
	if not (ch and d) then return end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local bc = ch:FindFirstChildOfClass("BodyColors")
	if not bc then pcall(function() bc = Instance.new("BodyColors"); bc.Parent = ch end) end
	for prop, names in pairs(X.PARTNAMES) do
		local c = X.get(d, prop)
		if typeof(c) == "Color3" then
			if bc then X.set(bc, X.BCPROP[prop], c) end
			for _, n in ipairs(names) do
				local p = ch:FindFirstChild(n)
				if p and p:IsA("BasePart") then p.Color = c end
			end
		end
	end
	if hum then
		for n, vn in pairs(X.SCALEVAL) do
			local v = X.get(d, n)
			if type(v) == "number" then
				local nv = hum:FindFirstChild(vn)
				if not nv and math.abs(v - 1) > 0.001 and hum.RigType == Enum.HumanoidRigType.R15 then   -- R15 only reads these when they exist
					pcall(function() nv = Instance.new("NumberValue"); nv.Name = vn; nv.Value = v; nv.Parent = hum end)
				elseif nv and nv:IsA("NumberValue") then nv.Value = v end
			end
		end
	end
end
X.STACKT = {Hat = true, Face = true, Neck = true, Shoulder = true, Front = true, Back = true, Waist = true}
function X.load1(id)   -- load one asset through the executor
	for _ = 1, 2 do
		local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
		if ok and objs and objs[1] then return objs[1] end
		task.wait(0.2)
	end
end
X.ATT = {Hat = "Head", Hair = "Head", FaceFront = "Head", FaceCenter = "Head", Neck = "UpperTorso", BodyFront = "UpperTorso", BodyBack = "UpperTorso",
	LeftShoulder = "UpperTorso", RightShoulder = "UpperTorso", WaistFront = "LowerTorso", WaistBack = "LowerTorso", WaistCenter = "LowerTorso"}
function X.ensureAttach(acc, ch)   -- the character must own the attachment the accessory wants, otherwise it never sticks
	local handle = acc:FindFirstChild("Handle")
	if not handle then return end
	for _, a in ipairs(handle:GetChildren()) do
		if a:IsA("Attachment") and a.Name:match("Attachment$") and not ch:FindFirstChild(a.Name, true) then
			local key = a.Name:gsub("Attachment$", "")
			local part = ch:FindFirstChild(X.ATT[key] or "") or (key ~= "" and ch:FindFirstChild("Torso")) or ch:FindFirstChild("Head")
			if X.ATT[key] == "Head" then part = ch:FindFirstChild("Head") end
			if part and part:IsA("BasePart") then
				local na = Instance.new("Attachment")
				na.Name = a.Name
				na.Parent = part
			end
		end
	end
end
function X.forceItems(d)   -- put the chosen items on the live character directly (no ApplyDescription needed)
	local ch = Lp.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum then return 0, 0 end
	local added, bad = 0, 0
	X.fails = X.fails or {}
	local ok, accs0 = pcall(function() return d:GetAccessories(true) end)
	local accs = {}
	for _, a in ipairs(ok and accs0 or {}) do if (tonumber(a.AssetId) or 0) > 0 then accs[#accs + 1] = a end end   -- ignore empty / invalid ids
	local want, wantType, origSet = {}, {}, {}
	for _, a in ipairs(accs) do want[tostring(a.AssetId)] = true; wantType[enumName(a.AccessoryType)] = true end
	local ok2, oacc = pcall(function() return State.orig and State.orig:GetAccessories(true) end)
	for _, a in ipairs(ok2 and oacc or {}) do origSet[tostring(a.AssetId)] = enumName(a.AccessoryType) end
	-- what the game already shows: GetAppliedDescription reads the real character
	local applied, ad = {}, nil
	local okG, got = pcall(function() return hum:GetAppliedDescription() end)
	if okG and got then
		ad = got
		local okL, al = pcall(function() return ad:GetAccessories(true) end)
		for _, a in ipairs(okL and al or {}) do applied[tostring(a.AssetId)] = true end
	end
	local total = 0
	local function removeOld(ty)
		for _, c in ipairs(ch:GetChildren()) do
			if c:IsA("Accessory") and not c:GetAttribute("CatalogForce") and enumName(c.AccessoryType) == ty then c:Destroy() end
		end
	end
	local have, phys, need = {}, {}, {}   -- phys = what is REALLY on the character now, per accessory type
	for _, a in ipairs(accs) do local t = enumName(a.AccessoryType); need[t] = (need[t] or 0) + 1 end
	local function recount()
		phys = {}
		for _, c in ipairs(ch:GetChildren()) do
			if c:IsA("Accessory") then local t = enumName(c.AccessoryType); phys[t] = (phys[t] or 0) + 1 end
		end
	end
	recount()
	for _, c in ipairs(ch:GetChildren()) do   -- items we added earlier: keep if still wanted
		if c:IsA("Accessory") then total = total + 1 end
		if c:IsA("Accessory") and c:GetAttribute("CatalogForce") then
			local id = tostring(c:GetAttribute("CatalogForce"))
			if want[id] then have[id] = true else c:Destroy() end
		end
	end
	for id, ty in pairs(origSet) do   -- items of your own avatar that you took off (nothing of that type wanted any more)
		if not want[id] and not wantType[ty] then removeOld(ty) end
	end
	recount()
	local wantN = 0
	for _ in pairs(want) do wantN = wantN + 1 end
	for _, a in ipairs(accs) do   -- missing items
		local id, ty = tostring(a.AssetId), enumName(a.AccessoryType)
		local missing
		local short = (phys[ty] or 0) < (need[ty] or 0)   -- fewer of this type on the body than wanted: trust the body, not the description
		if ad then missing = not have[id] and (not applied[id] or short) else missing = not have[id] and (not origSet[id] or short) end
		if missing and (X.fails[id] or 0) < 3 then
			local o = X.load1(id)
			local acc = o and (o:IsA("Accessory") and o or o:FindFirstChildWhichIsA("Accessory", true))
			if acc and acc:FindFirstChild("Handle") then
				if not X.STACKT[ty] then removeOld(ty) end
				acc:SetAttribute("CatalogForce", id)
				pcall(X.ensureAttach, acc, ch)
				pcall(function() hum:AddAccessory(acc) end)
				if acc.Parent ~= ch then pcall(function() acc.Parent = ch end) end   -- AddAccessory refused: parent it, the engine welds it
				have[id] = true; total = total + 1; added = added + 1; phys[ty] = (phys[ty] or 0) + 1
			else X.fails[id] = (X.fails[id] or 0) + 1; bad = bad + 1 end
		end
	end
	-- classic clothing
	for _, p in ipairs({{"Shirt", "Shirt", "ShirtTemplate"}, {"Pants", "Pants", "PantsTemplate"}, {"GraphicTShirt", "ShirtGraphic", "Graphic"}}) do
		local id = X.get(d, p[1])
		if type(id) == "number" and id > 0 and (X.fails[p[1] .. id] or 0) < 3 then
			local cur = ch:FindFirstChildOfClass(p[2])
			local same = cur and (cur:GetAttribute("CatalogForce") == id or tostring(X.get(cur, p[3])):find(tostring(id), 1, true))
			if not same and not (ad and X.get(ad, p[1]) == id and cur) then
				local o = X.load1(id)
				local inst = o and (o:IsA(p[2]) and o or o:FindFirstChildWhichIsA(p[2], true))
				if inst then
					if cur then cur:Destroy() end
					inst:SetAttribute("CatalogForce", id); inst.Parent = ch; added = added + 1
				else X.fails[p[1] .. id] = (X.fails[p[1] .. id] or 0) + 1; bad = bad + 1 end
			end
		end
	end
	-- face (a Decal on the head)
	local fid = X.get(d, "Face")
	local head = ch:FindFirstChild("Head")
	if type(fid) == "number" and fid > 0 and head and (X.fails["Face" .. fid] or 0) < 3 then
		local cur = head:FindFirstChildOfClass("Decal")
		if not cur then   -- no face decal at all: make one
			pcall(function() cur = Instance.new("Decal"); cur.Name = "face"; cur.Face = Enum.NormalId.Front; cur.Parent = head end)
		end
		if cur and cur:GetAttribute("CatalogForce") ~= fid and not (ad and cur.Parent and X.get(ad, "Face") == fid and cur.Texture ~= "") then
			local o = X.load1(fid)
			local dec = o and (o:IsA("Decal") and o or o:FindFirstChildWhichIsA("Decal", true))
			if dec then cur.Texture = dec.Texture; cur:SetAttribute("CatalogForce", fid); added = added + 1
			else X.fails["Face" .. fid] = (X.fails["Face" .. fid] or 0) + 1; bad = bad + 1 end
		end
	end
	return added, bad
end
function X.timeout(f, sec)   -- ApplyDescription can hang: never wait for it forever
	local done, ok, err = false, false, nil
	task.spawn(function() ok, err = pcall(f); done = true end)
	local t = 0
	while not done and t < sec do task.wait(0.1); t = t + 0.1 end
	if not done then return false, "timeout" end
	return ok, err
end
function X.applyLive()
	local h, d = myHumanoid(), State.desc
	if not (h and d) then X.stat = "No character or description yet"; return end
	if X.applying then X.pending = true return end
	X.applying = true
	repeat
		X.pending = false
		d = State.desc
		pcall(X.forceLive, d); pcall(X.forceItems, d)                              -- 1) direct: shows at once, does not depend on the game
		local okA, errA = X.timeout(function() h:ApplyDescription(d) end, 2)      -- 2) official way, quick try only (yields; local only)
		local okF, added, bad = pcall(X.forceItems, d)                            -- 3) fill whatever the game removed / refused
		pcall(X.forceLive, d)                                                      -- 4) colours + sizes straight on the parts
		X.stat = "ApplyDescription: " .. (okA and "ok" or ("refused: " .. tostring(errA):sub(1, 60))) .. "  |  forced " .. tostring(okF and added or "?") .. " item(s), failed " .. tostring(okF and bad or "?")
		if (okF and ((added or 0) > 0 or (bad or 0) > 0)) or not okA then toast(X.stat) end
	until not X.pending
	X.lastApply = os.clock()
	X.applying = false
end
function X.liveOk()   -- does the character still look like the description?
	local ch, d = Lp.Character, State.desc
	if not (ch and d) then return true end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local head = ch:FindFirstChild("Head")
	local hc = X.get(d, "HeadColor")
	if head and head:IsA("BasePart") and typeof(hc) == "Color3" then
		local c = head.Color
		if math.abs(c.R - hc.R) + math.abs(c.G - hc.G) + math.abs(c.B - hc.B) > 0.05 then return false end
	end
	if hum then
		for n, vn in pairs(X.SCALEVAL) do
			local nv = hum:FindFirstChild(vn)
			local v = X.get(d, n)
			if nv and nv:IsA("NumberValue") and type(v) == "number" and math.abs(nv.Value - v) > 0.02 then return false end
		end
	end
	return true
end
function X.itemsShort(d)   -- cheap: is anything missing on the body? (no downloads)
	local ch = Lp.Character
	if not (ch and d) then return false end
	local ok, accs = pcall(function() return d:GetAccessories(true) end)
	local need, phys = {}, {}
	for _, a in ipairs(ok and accs or {}) do
		if (tonumber(a.AssetId) or 0) > 0 then local t = enumName(a.AccessoryType); need[t] = (need[t] or 0) + 1 end
	end
	for _, c in ipairs(ch:GetChildren()) do
		if c:IsA("Accessory") then local t = enumName(c.AccessoryType); phys[t] = (phys[t] or 0) + 1 end
	end
	for t, n in pairs(need) do if (phys[t] or 0) < n then return true end end
	for _, p in ipairs({{"Shirt", "Shirt", "ShirtTemplate"}, {"Pants", "Pants", "PantsTemplate"}}) do
		local id = X.get(d, p[1])
		if type(id) == "number" and id > 0 then
			local cur = ch:FindFirstChildOfClass(p[2])
			if not cur or not (cur:GetAttribute("CatalogForce") == id or tostring(X.get(cur, p[3])):find(tostring(id), 1, true)) then return true end
		end
	end
	return false
end
function X.watch()
	task.spawn(function()
		while true do
			task.wait(2)
			if State.dirty and State.auto and State.desc and not X.applying and os.clock() - (X.lastApply or 0) > 2.5 then
				local ok, good = pcall(X.liveOk)
				if ok and not good then pcall(X.forceLive, State.desc) end
				local okS, short = pcall(X.itemsShort, State.desc)
				if okS and short then pcall(X.forceItems, State.desc) end   -- only download when something is really missing
			end
		end
	end)
end

-- remember the last look in the json file (restored next time)
function X.wornRec()
	local o = {}
	for _, w in ipairs(State.worn) do o[#o + 1] = {item = w.item, parts = w.parts} end
	return o
end
function X.saveLast()
	if Data.keep == false then return end
	X.sk = (X.sk or 0) + 1
	local k = X.sk
	task.delay(1.5, function()
		if k ~= X.sk or not State.base then return end
		Data.last = {base = X.ser(State.base), worn = X.wornRec(), skin = State.skin and {State.skin.R, State.skin.G, State.skin.B} or nil,
			parts = X.colsOut(State.parts), scales = State.scales, dirty = State.dirty}
		save()
	end)
end
function X.restore(r)
	if type(r) ~= "table" or type(r.base) ~= "table" then return false end
	State.base = X.de(r.base)
	State.worn = {}
	for _, e in ipairs(r.worn or {}) do if e.item and e.parts then State.worn[#State.worn + 1] = {item = e.item, parts = e.parts} end end
	State.skin = type(r.skin) == "table" and Color3.new(r.skin[1], r.skin[2], r.skin[3]) or nil
	State.parts = X.colsIn(r.parts)
	State.scales = type(r.scales) == "table" and r.scales or {}
	return true
end

-- Outfit Loader: copy the avatar of another user (by name or id)
function X.fetch(input)   -- read another user's avatar (nothing is changed yet)
	input = tostring(input or ""):match("^%s*(.-)%s*$")
	if input == "" then return nil, "Type a username or ID" end
	local uid, real = tonumber(input), input
	if uid then
		local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
		if ok and n then real = n end
	else
		local ok, r = pcall(function() return Players:GetUserIdFromNameAsync(input) end)
		if not ok or not r then return nil, "User not found: " .. input end
		uid = r
	end
	local desc = retry(function() return Players:GetHumanoidDescriptionFromUserId(uid) end)
	if not desc then return nil, "Couldn't read this avatar" end
	return desc, uid, real
end
function X.remember(uid, real)
	X.loaded = {uid = uid, name = real}
	for i = #Data.users, 1, -1 do if tostring(Data.users[i]):lower() == real:lower() then table.remove(Data.users, i) end end
	table.insert(Data.users, 1, real)
	while #Data.users > 8 do table.remove(Data.users) end
	save()
end
function X.wearDesc(desc, uid, real, opt)   -- copy whole groups at once
	opt = opt or {clothes = true, body = true, anims = false}
	local nb = State.base:Clone()
	if opt.clothes then
		X.copyKeys(desc, nb, X.CLOTH)
		local ok, accs = pcall(function() return desc:GetAccessories(true) end)
		if ok and accs then pcall(function() nb:SetAccessories(accs, true) end) end
	end
	if opt.body then X.copyKeys(desc, nb, X.BODY) end
	if opt.anims then X.copyKeys(desc, nb, X.ANIMS) end
	State.base = nb
	State.worn = {}
	if opt.body then State.skin = nil; State.parts = {}; State.scales = {} end
	X.remember(uid, real)
	State.rebuild(scheduleApply)
	return true
end
function X.loadUser(input, opt)
	local desc, uid, real = X.fetch(input)
	if not desc then return nil, uid end
	return X.wearDesc(desc, uid, real, opt)
end
-- list everything the other avatar wears, so you can pick single items
function X.items(desc)
	local out = {}
	local ok, accs = pcall(function() return desc:GetAccessories(true) end)
	for _, a in ipairs(ok and accs or {}) do
		out[#out + 1] = {key = "a:" .. a.AssetId, id = a.AssetId, ty = enumName(a.AccessoryType), acc = a}
	end
	for _, k in ipairs(X.CLOTH) do
		local v = X.get(desc, k)
		if type(v) == "number" and v > 0 then out[#out + 1] = {key = "c:" .. k, id = v, ty = k, prop = k} end
	end
	for _, k in ipairs({"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"}) do
		local v = X.get(desc, k)
		if type(v) == "number" and v > 0 then out[#out + 1] = {key = "b:" .. k, id = v, ty = k, prop = k} end
	end
	return out
end
-- put only the picked items on you (sel = set of keys, plus "colors" / "sizes" / "anims")
function X.wearSel(desc, sel, uid, real)
	local nb = State.base:Clone()
	local list = nb:GetAccessories(true)
	local n = 0
	for _, it in ipairs(X.items(desc)) do
		if sel[it.key] then
			n = n + 1
			if it.acc then
				local ty = enumName(it.acc.AccessoryType)
				if not X.STACKT[ty] then
					for i = #list, 1, -1 do if enumName(list[i].AccessoryType) == ty then table.remove(list, i) end end
				end
				local mx = 0
				for _, e in ipairs(list) do if (e.Order or 0) > mx then mx = e.Order end end
				list[#list + 1] = {AssetId = it.acc.AssetId, AccessoryType = it.acc.AccessoryType, IsLayered = it.acc.IsLayered and true or false,
					Order = mx + 1, Puffiness = it.acc.Puffiness}
			else X.set(nb, it.prop, it.id) end
		end
	end
	pcall(function() nb:SetAccessories(list, true) end)
	if sel.colors then X.copyKeys(desc, nb, X.COL); State.skin = nil; State.parts = {}; n = n + 1 end
	if sel.sizes then X.copyKeys(desc, nb, X.SCALES); State.scales = {}; n = n + 1 end
	if sel.anims then X.copyKeys(desc, nb, X.ANIMS); n = n + 1 end
	State.base = nb
	X.remember(uid, real)
	State.rebuild(scheduleApply)
	return n
end

local function resolveParts(item)
	local parts = {}
	if item.Kind == "Bundle" then
		local d = AES:GetItemDetails(item.Id, Enum.AvatarItemType.Bundle)
		local ids = {}
		for _, b in ipairs(d.BundledItems or {}) do
			local ty = b.Type
			if typeof(ty) == "EnumItem" then ty = ty.Name end
			if ty == nil or ty == "Asset" then ids[#ids + 1] = b.Id end
		end
		if #ids > 0 then
			local ok, res = pcall(function() return AES:GetBatchItemDetails(ids, Enum.AvatarItemType.Asset) end)
			if ok and res then for _, x in ipairs(res) do parts[#parts + 1] = {id = x.Id, type = enumName(x.AssetType)} end end
		end
	else
		local t = item.AssetType
		if not t then t = enumName(AES:GetItemDetails(item.Id, Enum.AvatarItemType.Asset).AssetType) end
		parts[1] = {id = item.Id, type = t}
	end
	return parts
end

local function equipGear(item)
	local ok, res = pcall(function() return game:GetObjects("rbxassetid://" .. item.Id) end)
	if not ok or not res or not res[1] then toast("Gear needs an executor (GetObjects)") return end
	local obj = res[1]
	local tool = obj:IsA("Tool") and obj or obj:FindFirstChildWhichIsA("Tool", true)
	if not tool then toast("No tool inside this item") return end
	tool.Parent = Lp:FindFirstChildOfClass("Backpack") or Lp:WaitForChild("Backpack")
	State.gear[#State.gear + 1] = tool
	toast("Added to your backpack (local)")
end

local function pushRecent(item)
	for i = #State.recent, 1, -1 do if key(State.recent[i]) == key(item) then table.remove(State.recent, i) end end
	table.insert(State.recent, 1, item)
	if #State.recent > 40 then table.remove(State.recent) end
end

local function overlaps(w, keep)
	local newT = {}
	for _, p in ipairs(keep) do if not STACK[p.type] then newT[p.type] = true end end
	for _, p in ipairs(w.parts) do if STACK[p.type] or not newT[p.type] then return false end end
	return true
end

function tryItem(item)
	State.last = item
	task.spawn(function()
		if item.Gear or item.AssetType == "Gear" then pushRecent(item); equipGear(item) return end
		local ok, parts = pcall(resolveParts, item)
		if not ok or not parts or #parts == 0 then toast("Couldn't load this item") return end
		pushRecent(item)
		local keep, emote, hasAnim = {}, nil, false
		for _, p in ipairs(parts) do
			if p.type == "EmoteAnimation" or p.type == "PoseAnimation" then emote = p.id
			else
				keep[#keep + 1] = p
				if p.type:find("Animation") then hasAnim = true end
			end
		end
		if #keep > 0 then
			for i = #State.worn, 1, -1 do if overlaps(State.worn[i], keep) then table.remove(State.worn, i) end end
			table.insert(State.worn, {item = item, parts = keep})
			State.rebuild(function() if hasAnim then playDescAnim("Idle") end scheduleApply() end)
		end
		if emote then playAnim(emote) end
	end)
end
function toggleItem(item)
	for i, w in ipairs(State.worn) do
		if key(w.item) == key(item) then table.remove(State.worn, i); State.rebuild(scheduleApply) return end
	end
	tryItem(item)
end

------------------------------------------------------------------ right panel (header / tabs)
local right = panel(window, UDim2.fromScale(0.335, 0.015), UDim2.fromScale(0.61, 0.97))
local bBack = btn(right, "←", {Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(10, 10), TextSize = 22}, C.dark)
local searchBox = new("TextBox", {Size = UDim2.new(0.25, 0, 0, 40), Position = UDim2.fromOffset(56, 10), BackgroundColor3 = C.dark,
	PlaceholderText = "Search..", Text = "", ClearTextOnFocus = false, Font = FONT, TextSize = 15, TextColor3 = C.text,
	PlaceholderColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left}, right)
corner(searchBox, 20); stroke(searchBox, C.line); new("UIPadding", {PaddingLeft = UDim.new(0, 14)}, searchBox)
local bClose = btn(right, "X", {Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -44, 0, 10), TextSize = 16}, C.dark)
local tabBox = new("Frame", {Position = UDim2.new(0.25, 66, 0, 10), Size = UDim2.new(0.75, -118, 0, 40), BackgroundTransparency = 1, ClipsDescendants = true}, right)
corner(tabBox, 6); stroke(tabBox, C.line, 1.5)
local tabs = new("ScrollingFrame", {Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, ScrollBarThickness = 0,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0}, tabBox)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, tabs)
local subRow = new("ScrollingFrame", {Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, ScrollBarThickness = 0,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0}, tabBox)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, subRow)

local tabBtns = {}
local function refreshTabs()
	for id, t in pairs(tabBtns) do
		local on = State.cat and State.cat.id == id
		t.b.TextColor3 = t.cat.event and C.gold or (on and C.text or C.sub)
		t.line.Visible = on
	end
end
for i, cat in ipairs(CATS) do
	local b = new("TextButton", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, Text = cat.label,
		Font = BOLD, TextSize = 12, TextColor3 = C.sub, LayoutOrder = i}, tabs)
	new("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, b)
	local line = new("Frame", {Size = UDim2.new(1, -14, 0, 2), Position = UDim2.new(0, 7, 1, -2), BackgroundColor3 = C.text, BorderSizePixel = 0, Visible = false}, b)
	b.Activated:Connect(function() setCat(cat) end)
	tabBtns[cat.id] = {b = b, line = line, cat = cat}
end
local function buildSubs()
	for _, c in ipairs(subRow:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for i, s in ipairs(State.cat and State.cat.subs or {}) do
		local on = State.subIdx == i
		local b = new("TextButton", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, Text = s[1],
			Font = FONT, TextSize = 10, TextColor3 = on and C.text or C.sub, LayoutOrder = i}, subRow)
		new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, b)
		if on then new("Frame", {Size = UDim2.new(1, -12, 0, 1), Position = UDim2.new(0, 6, 1, -1), BackgroundColor3 = C.text, BorderSizePixel = 0}, b) end
		b.Activated:Connect(function() State.subIdx = i; buildSubs(); load() end)
	end
end

------------------------------------------------------------------ content: home tiles + grid
local content = new("Frame", {Position = UDim2.new(0, 10, 0, 60), Size = UDim2.new(1, -20, 1, -110), BackgroundTransparency = 1}, right)
local tilesF = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, content)
local scroll = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 4, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Visible = false}, content)
new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
local bannerHolder = new("Frame", {Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1}, scroll)
local holder = new("Frame", {Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, scroll)
local gridLayout = new("UIGridLayout", {CellSize = UDim2.fromOffset(120, 164), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder}, holder)
local status = new("TextLabel", {Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0.4), BackgroundTransparency = 1, Text = "", Font = FONT,
	TextSize = 15, TextColor3 = C.sub, Visible = false}, content)

local function relayout()
	local w = holder.AbsoluteSize.X
	if w <= 0 then return end
	local pad = 8
	local cell = math.floor((w - pad * (State.cols - 1)) / State.cols)
	if cell ~= State.cell then State.cell = cell; gridLayout.CellSize = UDim2.fromOffset(cell, cell + 44) end
end
holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

local function clearGrid()
	State.cards = {}; State.ov = nil
	for _, cn in ipairs(X.conns or {}) do pcall(function() cn:Disconnect() end) end
	X.conns = {}
	for _, c in ipairs(holder:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	for _, c in ipairs(bannerHolder:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
end

local function robux(parent)
	local f = new("Frame", {Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1}, parent)
	local c = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, f); corner(c, 6); stroke(c, C.sub, 1.5)
	new("Frame", {Size = UDim2.fromScale(0.4, 0.4), Position = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = C.sub, BorderSizePixel = 0}, f)
end
local function priceText(it)
	if it.Owned then return "Owned" end
	if it.Price == 0 then return "Free" end
	return it.Price and tostring(it.Price) or "Off sale"
end

local function makeCard(it)
	local card = new("Frame", {BackgroundTransparency = 1}, holder)
	local tb = new("TextButton", {Size = UDim2.new(1, 0, 1, -44), BackgroundColor3 = C.card, Text = "", AutoButtonColor = false, ClipsDescendants = true}, card)
	corner(tb, 8); stroke(tb, C.line, 2)
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(34, 38, 84), Color3.fromRGB(18, 20, 46))}, tb)
	new("ImageLabel", {Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, Image = thumb(it)}, tb)
	local check = new("TextLabel", {Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -22, 0, 4), BackgroundColor3 = C.green, Text = "✓",
		Font = BOLD, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), Visible = false}, tb)
	corner(check, 9)
	local star = new("TextButton", {Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, Text = "☆",
		Font = BOLD, TextSize = 15, TextColor3 = C.sub}, tb)
	if it.Limited then
		local lt = new("TextLabel", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 12), Position = UDim2.new(0, 4, 1, -16), BackgroundColor3 = C.gold,
			Text = it.Unique and "LIMITED U" or "LIMITED", Font = BOLD, TextSize = 8, TextColor3 = Color3.new(0, 0, 0)}, tb)
		corner(lt, 3); new("UIPadding", {PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3)}, lt)
	end
	label(card, it.Name, {Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -42), TextSize = 10, TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top})
	local pr = new("Frame", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -14), BackgroundTransparency = 1}, card)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4)}, pr)
	if not it.Owned and it.Price then robux(pr) end
	label(pr, priceText(it), {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), TextSize = 10, Font = FONT, TextColor3 = C.sub})

	local ov
	tb.Activated:Connect(function()
		if State.inspect then
			pcall(function() setclipboard(tostring(it.Id)) end)
			toast("ID " .. it.Id .. " copied") return
		end
		if State.ov and State.ov ~= ov and State.ov.Parent then State.ov.Visible = false end
		if not ov then
			ov = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Visible = false}, tb)
			local t = btn(ov, "TRY  👁", {Size = UDim2.new(0.84, 0, 0, 28), Position = UDim2.new(0.08, 0, 0.5, -34), TextSize = 12}, C.green)
			local b = btn(ov, "BUY  ⛶", {Size = UDim2.new(0.84, 0, 0, 28), Position = UDim2.new(0.08, 0, 0.5, 4), TextSize = 12}, C.green)
			t.Activated:Connect(function() ov.Visible = false; toggleItem(it) end)
			b.Activated:Connect(function()
				ov.Visible = false
				local dup = false
				for _, c in ipairs(State.cart) do if key(c) == key(it) then dup = true end end
				if not dup then table.insert(State.cart, it) end
				openCart("cart")
			end)
		end
		ov.Visible = not ov.Visible
		State.ov = ov
	end)
	star.Activated:Connect(function()
		local k = key(it)
		Data.favs[k] = (not Data.favs[k]) and it or nil
		save(); refreshChecks()
	end)
	State.cards[#State.cards + 1] = {key = key(it), check = check, star = star}
end

local function makeBanner(it)
	local f = new("Frame", {Size = UDim2.new(1, 0, 0, 140), BackgroundColor3 = C.card, ClipsDescendants = true}, bannerHolder)
	corner(f, 10); stroke(f, C.line, 2)
	new("ImageLabel", {Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromScale(0.5, 0), BackgroundTransparency = 1, Image = thumb(it), ScaleType = Enum.ScaleType.Fit}, f)
	label(f, string.upper(it.Name), {Size = UDim2.new(0.55, 0, 0, 50), Position = UDim2.fromOffset(12, 8), TextSize = 17, Font = Enum.Font.GothamBlack,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top})
	local t = btn(f, "Try On", {Size = UDim2.fromOffset(86, 30), Position = UDim2.new(0, 12, 1, -42), TextSize = 13}, C.dark)
	stroke(t, C.text, 1.5)
	t.Activated:Connect(function() toggleItem(it) end)
	local p = new("Frame", {Size = UDim2.fromOffset(86, 30), Position = UDim2.new(0.5, -96, 1, -42), BackgroundColor3 = C.dark}, f)
	corner(p, 8)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5)}, p)
	if it.Price then robux(p) end
	label(p, priceText(it), {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), TextSize = 13})
end

function refreshChecks()
	local set = {}
	for _, w in ipairs(State.worn) do set[key(w.item)] = true end
	for _, c in ipairs(State.cards) do
		if c.check.Parent then
			c.check.Visible = set[c.key] == true
			local fav = Data.favs[c.key] ~= nil
			c.star.Text = fav and "★" or "☆"
			c.star.TextColor3 = fav and C.gold or C.sub
		end
	end
end

local function render(items, first)
	if first and State.cat.banner and items[1] and items[1].Kind == "Bundle" then
		makeBanner(items[1]); table.remove(items, 1)
	end
	for _, it in ipairs(items) do makeCard(it) end
	relayout(); refreshChecks()
	status.Visible = (#State.cards == 0 and #bannerHolder:GetChildren() == 0)
	if status.Visible then status.Text = "No results" end
end

------------------------------------------------------------------ data sources (Roblox.com)
local function norm(d, kind)
	return {Id = d.Id, Name = d.Name or "Item", Price = d.Price, Kind = kind, AssetType = d.AssetType and enumName(d.AssetType) or nil,
		Limited = d.IsLimited or d.IsLimitedUnique or false, Unique = d.IsLimitedUnique or false}
end
local function convSearch(pages)
	local raw = pages:GetCurrentPage()
	local aIds, bIds, map = {}, {}, {}
	for _, it in ipairs(raw) do
		if enumName(it.ItemType) == "Bundle" then bIds[#bIds + 1] = it.Id else aIds[#aIds + 1] = it.Id end
	end
	local function fetch(ids, kind)
		if #ids == 0 then return end
		local ok, res = pcall(function() return AES:GetBatchItemDetails(ids, Enum.AvatarItemType[kind]) end)
		if ok and res then for _, d in ipairs(res) do map[kind .. d.Id] = norm(d, kind) end end
	end
	fetch(aIds, "Asset"); fetch(bIds, "Bundle")
	local out = {}
	for _, it in ipairs(raw) do
		local kind = enumName(it.ItemType) == "Bundle" and "Bundle" or "Asset"
		local n = map[kind .. it.Id]
		if n then out[#out + 1] = n end
	end
	return out
end
local function convInv(pages, kw)
	local out = {}
	for _, it in ipairs(pages:GetCurrentPage()) do
		if not kw or kw == "" or (it.Name or ""):lower():find(kw:lower(), 1, true) then
			out[#out + 1] = {Id = it.AssetId, Name = it.Name, Kind = "Asset", AssetType = enumName(it.AssetType), Owned = true}
		end
	end
	return out
end

local function srcCatalog(cat, sub, kw)
	local s, pages = {done = false}, nil
	local function params()
		local p = CatalogSearchParams.new()
		p.SearchKeyword = ((cat.keyword or "") .. " " .. kw):match("^%s*(.-)%s*$")
		local types, bundles = cat.types, cat.bundles
		if sub.types or sub.bundles then types, bundles = sub.types, sub.bundles end
		if cat.filter then p.CategoryFilter = Enum.CatalogCategoryFilter[cat.filter] end
		if types then local l = alist(types) if #l > 0 then p.AssetTypes = l end end
		if bundles then local l = blist(bundles) if #l > 0 then p.BundleTypes = l end end
		if sub.free then p.MinPrice = 0; p.MaxPrice = 0 end
		return p
	end
	function s.first() pages = AES:SearchCatalog(params()); s.done = pages.IsFinished; return convSearch(pages) end
	function s.more()
		if pages.IsFinished then s.done = true return {} end
		pages:AdvanceToNextPageAsync(); s.done = pages.IsFinished
		return convSearch(pages)
	end
	return s
end
local httpReq = (syn and syn.request) or (http and http.request) or http_request or request
local function srcWeb(num, kw)
	local s, cursor = {done = false}, ""
	local function page()
		if not httpReq then error("needs executor request()") end
		local url = ("https://catalog.roblox.com/v1/search/items/details?Category=%d&Limit=30&Keyword=%s&cursor=%s"):format(num, HttpService:UrlEncode(kw or ""), cursor)
		local d = HttpService:JSONDecode(httpReq({Url = url, Method = "GET"}).Body)
		cursor = d.nextPageCursor or ""; s.done = (cursor == "")
		local out = {}
		for _, x in ipairs(d.data or {}) do
			out[#out + 1] = {Id = x.id, Name = x.name, Price = x.price, Kind = (x.itemType == "Bundle") and "Bundle" or "Asset", Gear = (num == 5)}
		end
		return out
	end
	s.first = page
	s.more = function() if s.done then return {} end return page() end
	return s
end
local function srcInv(kw)
	local s, pages = {done = false}, nil
	function s.first()
		if not State.invOK then
			pcall(function() AES:PromptAllowInventoryReadAccess() end)
			if AES.PromptAllowInventoryReadAccessCompleted:Wait() ~= Enum.AvatarPromptResult.Success then error("denied") end
			State.invOK = true
		end
		pages = AES:GetInventory(alist({"Hat", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShoulderAccessory", "FrontAccessory", "BackAccessory",
			"WaistAccessory", "Shirt", "Pants", "TShirt", "Face", "TShirtAccessory", "ShirtAccessory", "PantsAccessory", "JacketAccessory",
			"SweaterAccessory", "ShortsAccessory", "LeftShoeAccessory", "RightShoeAccessory", "DressSkirtAccessory", "EmoteAnimation"}))
		s.done = pages.IsFinished
		return convInv(pages, kw)
	end
	function s.more()
		if pages.IsFinished then s.done = true return {} end
		pages:AdvanceToNextPageAsync(); s.done = pages.IsFinished
		return convInv(pages, kw)
	end
	return s
end
local function makeSource(cat, subIdx, kw)
	local sub = cat.subs and cat.subs[subIdx] or {"All"}
	if cat.kind == "recent" or cat.kind == "favs" then
		local list = {}
		if cat.kind == "recent" then list = State.recent else for _, v in pairs(Data.favs) do list[#list + 1] = v end end
		local out = {}
		for _, it in ipairs(list) do if kw == "" or (it.Name or ""):lower():find(kw:lower(), 1, true) then out[#out + 1] = it end end
		return {done = true, first = function() return out end, more = function() return {} end}
	elseif cat.kind == "inv" then return srcInv(kw)
	elseif cat.web then return srcWeb(cat.web, kw) end
	return srcCatalog(cat, sub, kw)
end

function load()
	if not State.cat then return end
	State.token += 1
	local tk = State.token
	clearGrid(); State.src = nil; State.busy = false; State.finished = false
	status.Text = "Loading..."; status.Visible = true
	task.spawn(function()
		local cat = State.cat
		if cat.kind == "combos" then status.Visible = false; renderCombos() return end
		local sub0 = cat.subs and cat.subs[State.subIdx]
		if cat.kind == "loader" or (sub0 and sub0.panel) then
			status.Visible = false
			X.panel(cat.kind == "loader" and "loader" or sub0.panel)
			return
		end
		local src = makeSource(cat, State.subIdx, State.keyword)
		local items = retry(src.first)
		if tk ~= State.token then return end
		if not items then status.Text = "Couldn't load from Roblox right now" return end
		State.src = src; State.finished = src.done
		status.Visible = false
		render(items, true)
	end)
end
local function loadMore()
	if State.busy or State.finished or not State.src then return end
	State.busy = true
	local tk = State.token
	task.spawn(function()
		local items = retry(State.src.more)
		if tk == State.token then
			if items then render(items, false) end
			State.finished = (not items) or State.src.done
		end
		State.busy = false
	end)
end
scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	if scroll.CanvasPosition.Y + scroll.AbsoluteWindowSize.Y >= scroll.AbsoluteCanvasSize.Y - 260 then loadMore() end
end)

------------------------------------------------------------------ combos (saved outfits)
local function savePrompt()
	local box, close = modal(UDim2.fromOffset(340, 170))
	label(box, "Save outfit", {Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(14, 8), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left})
	local default = X.loaded and (X.loaded.name .. " outfit") or ("Outfit " .. (#Data.outfits + 1))
	local tb = new("TextBox", {Size = UDim2.new(1, -28, 0, 38), Position = UDim2.fromOffset(14, 56), BackgroundColor3 = C.dark, Text = default, ClearTextOnFocus = false,
		Font = FONT, TextSize = 15, TextColor3 = C.text}, box)
	corner(tb, 8); stroke(tb, C.line)
	local no = btn(box, "Cancel", {Size = UDim2.new(0.5, -21, 0, 38), Position = UDim2.new(0, 14, 1, -52)}, C.dark)
	local ok = btn(box, "Save", {Size = UDim2.new(0.5, -21, 0, 38), Position = UDim2.new(0.5, 7, 1, -52)}, C.green)
	no.Activated:Connect(close)
	ok.Activated:Connect(function()
		local rec = {name = tb.Text ~= "" and tb.Text or default, items = {}, skin = State.skin and {State.skin.R, State.skin.G, State.skin.B} or nil,
			parts = X.colsOut(State.parts), scales = State.scales, base = X.ser(State.base), uid = X.loaded and X.loaded.uid or nil}
		for _, w in ipairs(State.worn) do rec.items[#rec.items + 1] = {item = w.item, parts = w.parts} end
		table.insert(Data.outfits, rec); save(); close(); toast("Outfit saved")
		if State.cat and State.cat.kind == "combos" then load() end
	end)
end

function renderCombos()
	clearGrid(); relayout()
	local plus = new("TextButton", {BackgroundColor3 = C.card, Text = "+\nSave current", Font = BOLD, TextSize = 14, TextColor3 = C.text, AutoButtonColor = false}, holder)
	corner(plus, 8); stroke(plus, C.line, 2)
	plus.Activated:Connect(savePrompt)
	for idx, rec in ipairs(Data.outfits) do
		local card = new("Frame", {BackgroundTransparency = 1}, holder)
		local tb = new("Frame", {Size = UDim2.new(1, 0, 1, -44), BackgroundColor3 = C.card}, card)
		corner(tb, 8); stroke(tb, C.line, 2)
		new("UIGridLayout", {CellSize = UDim2.new(0.5, -6, 0.5, -6), CellPadding = UDim2.fromOffset(4, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center}, tb)
		for i = 1, math.min(4, #rec.items) do
			new("ImageLabel", {BackgroundTransparency = 1, Image = thumb(rec.items[i].item)}, tb)
		end
		if #rec.items == 0 and rec.uid then
			new("ImageLabel", {BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. rec.uid .. "&w=150&h=150"}, tb)
		end
		label(card, rec.name, {Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -42), TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd})
		local wear = btn(card, "Wear", {Size = UDim2.new(0.68, -2, 0, 22), Position = UDim2.new(0, 0, 1, -24), TextSize = 11}, C.green)
		local del = btn(card, "Del", {Size = UDim2.new(0.32, -2, 0, 22), Position = UDim2.new(0.68, 2, 1, -24), TextSize = 11}, C.red)
		wear.Activated:Connect(function()
			State.worn = {}
			for _, e in ipairs(rec.items) do table.insert(State.worn, {item = e.item, parts = e.parts}) end
			State.skin = rec.skin and Color3.new(rec.skin[1], rec.skin[2], rec.skin[3]) or nil
			State.parts = X.colsIn(rec.parts); State.scales = type(rec.scales) == "table" and rec.scales or {}
			if rec.base then State.base = X.de(rec.base) end
			X.loaded = rec.uid and {uid = rec.uid, name = rec.name} or nil
			State.rebuild(scheduleApply); toast("Outfit loaded")
		end)
		del.Activated:Connect(function() table.remove(Data.outfits, idx); save(); load() end)
	end
	status.Visible = false
end

------------------------------------------------------------------ X: panels (Body / Size / Outfit Loader)
X.PARTS = {{"All", nil}, {"Head", "HeadColor"}, {"Torso", "TorsoColor"}, {"L.Arm", "LeftArmColor"}, {"R.Arm", "RightArmColor"},
	{"L.Leg", "LeftLegColor"}, {"R.Leg", "RightLegColor"}}
X.TONES = {
	{255, 224, 196}, {250, 214, 180}, {241, 194, 155}, {234, 184, 146}, {224, 172, 130}, {213, 157, 115}, {204, 142, 105},
	{190, 125, 90}, {171, 108, 75}, {150, 90, 60}, {124, 92, 70}, {105, 64, 40}, {85, 50, 32}, {62, 38, 25},
	{253, 234, 141}, {248, 248, 248}, {163, 162, 165}, {27, 42, 53}, {17, 17, 17}, {159, 243, 233}, {255, 175, 200},
	{180, 210, 228}, {150, 200, 120}, {200, 150, 230}, {240, 120, 120}, {120, 160, 240}, {255, 170, 60}, {80, 200, 120},
}
X.SIZEPRESETS = {
	{"Normal", {HeightScale = 1, WidthScale = 1, DepthScale = 1, HeadScale = 1}},
	{"Tiny", {HeightScale = 0.6, WidthScale = 0.6, DepthScale = 0.6, HeadScale = 1}},
	{"Tall", {HeightScale = 1.4, WidthScale = 0.9, DepthScale = 0.9, HeadScale = 1}},
	{"Wide", {HeightScale = 1, WidthScale = 1.35, DepthScale = 1.35, HeadScale = 1}},
	{"Giant", {HeightScale = 1.6, WidthScale = 1.4, DepthScale = 1.4, HeadScale = 1}},
	{"Big head", {HeadScale = 1.5}},
}
X.opt = {clothes = true, body = true, anims = false}
X.sel = {}

function X.mkPanel()
	local pf = new("Frame", {Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, bannerHolder)
	new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, pf)
	return pf
end
function X.title(pf, text)
	return label(pf, text, {Size = UDim2.new(1, 0, 0, 22), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left})
end
function X.pill(parent, text, on)
	local b = new("TextButton", {Text = text, Font = BOLD, TextSize = 12, TextColor3 = C.text, AutoButtonColor = false, BorderSizePixel = 0,
		BackgroundColor3 = on and C.green or C.card, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30)}, parent)
	corner(b, 8); new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, b)
	return b
end
function X.chips(parent, list, cur, onPick)
	local sf = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0}, parent)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center}, sf)
	local bs = {}
	for i, name in ipairs(list) do
		local b = X.pill(sf, name, i == cur)
		bs[i] = b
		b.Activated:Connect(function()
			for j, o in ipairs(bs) do o.BackgroundColor3 = (j == i) and C.green or C.card end
			onPick(i)
		end)
	end
	return sf
end
function X.toggle(parent, text, get, set)
	local row = new("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.card, Text = "", AutoButtonColor = false}, parent)
	corner(row, 8); stroke(row, C.lineDim)
	label(row, text, {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -80, 1, 0), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left})
	local pill = new("TextLabel", {Size = UDim2.fromOffset(46, 22), Position = UDim2.new(1, -56, 0.5, -11), Font = BOLD, TextSize = 11, TextColor3 = C.text}, row)
	corner(pill, 11)
	local function show() local v = get() pill.Text = v and "ON" or "OFF"; pill.BackgroundColor3 = v and C.green or C.dark end
	show()
	row.Activated:Connect(function() set(not get()); show() end)
	return row
end
function X.slider(parent, text, lo, hi, val, onSet, fmt)
	local row = new("Frame", {Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.card}, parent)
	corner(row, 8); stroke(row, C.lineDim)
	label(row, text, {Position = UDim2.fromOffset(12, 4), Size = UDim2.new(0.6, 0, 0, 20), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left})
	local vl = label(row, "", {Position = UDim2.new(0.6, 0, 0, 4), Size = UDim2.new(0.4, -12, 0, 20), TextSize = 12, Font = FONT, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right})
	local track = new("TextButton", {Text = "", AutoButtonColor = false, Position = UDim2.new(0, 44, 0, 36), Size = UDim2.new(1, -88, 0, 8), BackgroundColor3 = C.dark, BorderSizePixel = 0}, row)
	corner(track, 4)
	local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.green, BorderSizePixel = 0}, track); corner(fill, 4)
	local knob = new("Frame", {Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C.text, BorderSizePixel = 0}, track)
	corner(knob, 10)
	local cur = val
	local function show(v)
		cur = v
		local a = math.clamp((v - lo) / (hi - lo), 0, 1)
		fill.Size = UDim2.fromScale(a, 1); knob.Position = UDim2.fromScale(a, 0.5)
		vl.Text = fmt and fmt(v) or string.format("%.2f", v)
	end
	show(val)
	local function put(v) v = math.floor(math.clamp(v, lo, hi) * 100 + 0.5) / 100; show(v); onSet(v) end
	local function nudge(sign) put(cur + sign * (hi - lo) / 20) end
	local m = btn(row, "-", {Size = UDim2.fromOffset(30, 26), Position = UDim2.fromOffset(8, 28), TextSize = 16}, C.dark)
	local p = btn(row, "+", {Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, -38, 0, 28), TextSize = 16}, C.dark)
	m.Activated:Connect(function() nudge(-1) end)
	p.Activated:Connect(function() nudge(1) end)
	local drag = false
	local function fromX(x) put(lo + (hi - lo) * math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)) end
	track.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true; fromX(i.Position.X) end
	end)
	X.conns = X.conns or {}
	table.insert(X.conns, UIS.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromX(i.Position.X) end
	end))
	table.insert(X.conns, UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end))
	return {show = show}
end

function X.setColor(prop, c)
	if not prop then State.skin = c; State.parts = {} else State.parts[prop] = c end
	X.later(function() State.rebuild(scheduleApply) end, 0.25)
end

function X.pSkin()
	local pf = X.mkPanel()
	X.title(pf, "Skin colour  -  pick the body part, then a tone")
	local names = {}
	for _, p in ipairs(X.PARTS) do names[#names + 1] = p[1] end
	local curBox = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.card}, pf)
	corner(curBox, 8); stroke(curBox, C.lineDim)
	local sw = new("Frame", {Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(6, 4), BackgroundColor3 = C.dark}, curBox); corner(sw, 13); stroke(sw, C.text, 1)
	local hexLbl = label(curBox, "", {Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -50, 1, 0), TextSize = 12, Font = FONT, TextXAlignment = Enum.TextXAlignment.Left})
	local shadeS
	local function prop() return X.PARTS[State.bodySel or 1][2] end
	local function sync()
		local c = X.colorOf(prop())
		sw.BackgroundColor3 = c
		hexLbl.Text = X.PARTS[State.bodySel or 1][1] .. "   " .. X.hex(c)
	end
	X.chips(pf, names, State.bodySel or 1, function(i) State.bodySel = i; X.tone = nil; if shadeS then shadeS.show(0) end sync() end)
	local grid = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, pf)
	new("UIGridLayout", {CellSize = UDim2.fromOffset(38, 38), CellPadding = UDim2.fromOffset(8, 8)}, grid)
	for _, s in ipairs(X.TONES) do
		local c = Color3.fromRGB(s[1], s[2], s[3])
		local b = new("TextButton", {BackgroundColor3 = c, Text = "", AutoButtonColor = false}, grid)
		corner(b, 19); stroke(b, C.line, 1)
		b.Activated:Connect(function()
			X.tone = c
			if shadeS then shadeS.show(0) end
			X.setColor(prop(), c); sync()
		end)
	end
	shadeS = X.slider(pf, "Shade  (dark  <->  light)", -0.6, 0.6, 0, function(v)
		local base = X.tone or X.colorOf(prop())
		X.tone = base
		X.setColor(prop(), X.shade(base, v)); sync()
	end, function(v) return (v > 0 and "+" or "") .. math.floor(v * 100) .. "%" end)
	local row = new("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1}, pf)
	local hb = new("TextBox", {Size = UDim2.new(1, -190, 1, 0), BackgroundColor3 = C.dark, PlaceholderText = "#RRGGBB", Text = "", ClearTextOnFocus = false,
		Font = FONT, TextSize = 14, TextColor3 = C.text, PlaceholderColor3 = C.sub}, row)
	corner(hb, 8); stroke(hb, C.line)
	local setb = btn(row, "Set", {Size = UDim2.fromOffset(80, 38), Position = UDim2.new(1, -180, 0, 0), TextSize = 13}, C.green)
	local rst = btn(row, "Reset", {Size = UDim2.fromOffset(90, 38), Position = UDim2.new(1, -90, 0, 0), TextSize = 13}, C.red)
	local function applyHex()
		local c = X.parseHex(hb.Text)
		if not c then toast("Use a colour like #E8B890") return end
		X.tone = c; shadeS.show(0); X.setColor(prop(), c); sync()
	end
	setb.Activated:Connect(applyHex)
	hb.FocusLost:Connect(function(enter) if enter then applyHex() end end)
	rst.Activated:Connect(function()
		State.skin = nil; State.parts = {}; X.tone = nil; shadeS.show(0)
		State.rebuild(scheduleApply); sync(); toast("Colours reset")
	end)
	sync()
end

function X.pSize()
	local pf = X.mkPanel()
	X.title(pf, "Body size  -  height / width / depth / head")
	if State.rig == Enum.HumanoidRigType.R6 then
		label(pf, "Your character is R6: sizes only show in the preview.", {Size = UDim2.new(1, 0, 0, 20), TextSize = 11, Font = FONT, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left})
	end
	local sliders = {}
	local function push() X.later(function() State.rebuild(scheduleApply) end, 0.3) end
	local all = X.slider(pf, "All sizes together", 0.5, 1.6, 1, function(v)
		for _, n in ipairs({"HeightScale", "WidthScale", "DepthScale"}) do
			State.scales[n] = X.clampScale(n, v)
			if sliders[n] then sliders[n].show(State.scales[n]) end
		end
		push()
	end)
	local defs = {{"HeightScale", "Height"}, {"WidthScale", "Width"}, {"DepthScale", "Depth"}, {"HeadScale", "Head size"},
		{"ProportionScale", "Proportions"}, {"BodyTypeScale", "Body type"}}
	for _, d in ipairs(defs) do
		local n = d[1]
		local r = X.RANGE[n]
		sliders[n] = X.slider(pf, d[2], r[1], r[2], X.clampScale(n, X.scaleOf(n)), function(v) State.scales[n] = v; push() end)
	end
	X.title(pf, "Presets")
	local pr = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, pf)
	new("UIGridLayout", {CellSize = UDim2.fromOffset(92, 32), CellPadding = UDim2.fromOffset(8, 8)}, pr)
	for _, p in ipairs(X.SIZEPRESETS) do
		local b = btn(pr, p[1], {TextSize = 12}, C.card)
		b.Activated:Connect(function()
			for n, v in pairs(p[2]) do State.scales[n] = v; if sliders[n] then sliders[n].show(v) end end
			State.rebuild(scheduleApply)
		end)
	end
	local rs = btn(pf, "Reset sizes", {Size = UDim2.new(1, 0, 0, 36), TextSize = 13}, C.red)
	rs.Activated:Connect(function()
		State.scales = {}
		for n, s in pairs(sliders) do s.show(X.scaleOf(n)) end
		all.show(1)
		State.rebuild(scheduleApply); toast("Sizes reset")
	end)
end

function X.pLoader()
	local pf = X.mkPanel()
	X.title(pf, "Outfit Loader  -  type a username or user ID, then pick items")
	local row = new("Frame", {Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1}, pf)
	local face = new("ImageLabel", {Size = UDim2.fromOffset(46, 46), BackgroundColor3 = C.dark,
		Image = X.fetched and ("rbxthumb://type=AvatarHeadShot&id=" .. X.fetched.uid .. "&w=150&h=150") or ""}, row)
	corner(face, 10); stroke(face, C.lineDim)
	local box = new("TextBox", {Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -154, 1, 0), BackgroundColor3 = C.dark, PlaceholderText = "Username or ID..",
		Text = "", ClearTextOnFocus = false, Font = FONT, TextSize = 15, TextColor3 = C.text, PlaceholderColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left}, row)
	corner(box, 10); stroke(box, C.line); new("UIPadding", {PaddingLeft = UDim.new(0, 12)}, box)
	local go = btn(row, "Load", {Size = UDim2.fromOffset(92, 46), Position = UDim2.new(1, -92, 0, 0), TextSize = 15}, C.green)
	local info = label(pf, X.fetched and ("Loaded: " .. X.fetched.name) or "Nothing loaded yet", {Size = UDim2.new(1, 0, 0, 20), TextSize = 12, Font = FONT, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left})
	local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1}, pf)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, bar)
	local bAll = btn(bar, "Select all", {Size = UDim2.new(0.3, -4, 1, 0), TextSize = 12}, C.card)
	local bNone = btn(bar, "Clear", {Size = UDim2.new(0.22, -4, 1, 0), TextSize = 12}, C.card)
	local bWear = btn(bar, "Wear selected", {Size = UDim2.new(0.48, -4, 1, 0), TextSize = 13}, C.green)
	local grid = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, pf)
	new("UIGridLayout", {CellSize = UDim2.fromOffset(78, 96), CellPadding = UDim2.fromOffset(8, 8)}, grid)
	local tiles = {}
	local function mark(key) local t = tiles[key] if t then t.stroke.Color = X.sel[key] and C.green or C.line; t.stroke.Thickness = X.sel[key] and 3 or 1 end end
	local function tile(key, text, img, col)
		local t = new("TextButton", {BackgroundColor3 = col or C.card, Text = "", AutoButtonColor = false}, grid)
		corner(t, 10)
		local st = stroke(t, C.line, 1)
		if img then new("ImageLabel", {BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 60), Image = img}, t) end
		label(t, text, {Position = UDim2.new(0, 2, 1, -28), Size = UDim2.new(1, -4, 0, 26), TextSize = 10, Font = FONT, TextWrapped = true})
		tiles[key] = {stroke = st}
		mark(key)
		t.Activated:Connect(function() X.sel[key] = not X.sel[key] or nil; mark(key) end)
	end
	local function fill()
		for _, c in ipairs(grid:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		tiles = {}
		local f = X.fetched
		if not f then return end
		for _, it in ipairs(X.items(f.desc)) do
			tile(it.key, it.ty, "rbxthumb://type=Asset&id=" .. it.id .. "&w=150&h=150")
		end
		local hc = X.get(f.desc, "HeadColor")
		tile("colors", "Skin colours", nil, typeof(hc) == "Color3" and hc or C.card)
		tile("sizes", "Body sizes")
		tile("anims", "Animations")
	end
	local function run(name)
		if X.busy then return end
		X.busy = true; info.Text = "Loading..."
		task.spawn(function()
			local desc, uid, real = X.fetch(name or box.Text)
			X.busy = false
			if not desc then info.Text = tostring(uid); toast(tostring(uid)) return end
			X.fetched = {desc = desc, uid = uid, name = real}
			X.sel = {}
			if info.Parent then
				face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=150&h=150"
				info.Text = "Loaded: " .. real .. "  -  tap items to pick them, then Wear selected"
				fill()
			end
		end)
	end
	go.Activated:Connect(function() run() end)
	box.FocusLost:Connect(function(enter) if enter then run() end end)
	bAll.Activated:Connect(function()
		if not X.fetched then return end
		for _, it in ipairs(X.items(X.fetched.desc)) do X.sel[it.key] = true end
		X.sel.colors = true; X.sel.sizes = true
		for k in pairs(tiles) do mark(k) end
	end)
	bNone.Activated:Connect(function() X.sel = {}; for k in pairs(tiles) do mark(k) end end)
	bWear.Activated:Connect(function()
		local f = X.fetched
		if not f then toast("Load a user first") return end
		if not next(X.sel) then toast("Pick at least one item") return end
		local n = X.wearSel(f.desc, X.sel, f.uid, f.name)
		toast("Wearing " .. n .. " item(s) from " .. f.name)
	end)
	local fa = btn(pf, "Force apply now", {Size = UDim2.new(1, 0, 0, 38), TextSize = 13}, C.card)
	local st = label(pf, X.stat or "", {Size = UDim2.new(1, 0, 0, 34), TextSize = 11, Font = FONT, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left})
	fa.Activated:Connect(function()
		st.Text = "Applying..."
		State.rebuild()
		task.spawn(function()
			X.stat = nil
			X.applyLive()
			local t = 0   -- an apply may already be running: wait for it, then show ITS result
			while (X.applying or not X.stat) and t < 10 do task.wait(0.2); t = t + 0.2 end
			if st.Parent then st.Text = X.stat or "No result (no character / description yet)" end
		end)
	end)
	fill()
	if X.fetched then info.Text = "Loaded: " .. X.fetched.name .. "  -  tap items to pick them, then Wear selected" end
	if #Data.users > 0 then
		X.title(pf, "Recent")
		local rc = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0}, pf)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center}, rc)
		for _, n in ipairs(Data.users) do
			local b = X.pill(rc, tostring(n), false)
			b.Activated:Connect(function() box.Text = tostring(n); run(tostring(n)) end)
		end
	end
	X.title(pf, "Saving")
	X.toggle(pf, "Remember my last look (auto-restore)", function() return Data.keep ~= false end, function(v) Data.keep = v; save(); if v then X.saveLast() end end)
	local sv = btn(pf, "Save this outfit to Combos", {Size = UDim2.new(1, 0, 0, 38), TextSize = 13}, C.card)
	sv.Activated:Connect(function() savePrompt() end)
end

function X.panel(name)
	if name == "skin" then X.pSkin() elseif name == "size" then X.pSize() elseif name == "loader" then X.pLoader() end
end

------------------------------------------------------------------ home tiles
local TILES = { -- label, cat, x, y, w, h, color1, color2, textSize, subIdx
	{"FEATURED", "Featured", 0, 0, 0.385, 0.64, Color3.fromRGB(70, 205, 230), Color3.fromRGB(70, 110, 235), 26},
	{"HAIR", "Hair", 0.395, 0, 0.29, 0.31, Color3.fromRGB(215, 20, 255), Color3.fromRGB(120, 40, 190), 16},
	{"ANIMATION PACKS", "Animations", 0.395, 0.33, 0.29, 0.31, Color3.fromRGB(255, 150, 120), Color3.fromRGB(225, 95, 125), 13, 2},
	{"CLOTHING", "Clothing", 0.695, 0, 0.305, 0.64, Color3.fromRGB(90, 235, 125), Color3.fromRGB(40, 160, 70), 24},
	{"ACCESSORIES", "Accessories", 0, 0.66, 0.685, 0.34, Color3.fromRGB(255, 90, 170), Color3.fromRGB(255, 70, 70), 14},
	{"FAVORITES", "Favorites", 0.695, 0.66, 0.305, 0.34, Color3.fromRGB(225, 195, 125), Color3.fromRGB(230, 150, 75), 14},
}
local tileImgs = {}
for _, t in ipairs(TILES) do
	local b = new("TextButton", {Position = UDim2.fromScale(t[3], t[4]), Size = UDim2.new(t[5], -4, t[6], -4), BackgroundColor3 = Color3.new(1, 1, 1), Text = "",
		AutoButtonColor = false, ClipsDescendants = true}, tilesF)
	corner(b, 10); stroke(b, Color3.new(1, 1, 1), 1)
	new("UIGradient", {Rotation = 60, Color = ColorSequence.new(t[7], t[8])}, b)
	label(b, t[1], {Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 30), TextSize = t[9], Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left})
	local img = new("ImageLabel", {Size = UDim2.fromScale(0.6, 0.6), Position = UDim2.fromScale(0.5, 0.58), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1}, b)
	new("UIAspectRatioConstraint", {AspectRatio = 1}, img)
	tileImgs[#tileImgs + 1] = {img = img, tile = t}
	b.Activated:Connect(function()
		State.subIdx = t[10] or 1
		setCat(CAT[t[2]], t[10])
	end)
end
local function fetchTileThumbs()
	task.spawn(function()
		for _, r in ipairs(tileImgs) do
			local cat = CAT[r.tile[2]]
			if cat.kind ~= "favs" then
				local ok, items = pcall(function() return makeSource(cat, r.tile[10] or 1, "").first() end)
				if ok and items and items[1] then r.img.Image = thumb(items[1]) end
				task.wait(0.4)
			end
		end
	end)
end

function showHome()
	tilesF.Visible = true; scroll.Visible = false; status.Visible = false
	State.token += 1; State.cat = nil; State.src = nil; refreshTabs()
	clearGrid()   -- drop old tiles / panels / slider connections so nothing stale stays behind
	scroll.CanvasPosition = Vector2.new(0, 0)
	for _, c in ipairs(subRow:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	if not State.tilesLoaded then State.tilesLoaded = true; fetchTileThumbs() end
end
function showGrid() tilesF.Visible = false; scroll.Visible = true end
function setCat(cat, subIdx)
	State.cat = cat; State.subIdx = subIdx or 1
	refreshTabs(); buildSubs(); showGrid(); load()
end

------------------------------------------------------------------ dialogs: cart / removal / reset
local function cloneView(parent, pos, size)
	local vf = new("ViewportFrame", {Position = pos, Size = size, BackgroundColor3 = C.dark, BackgroundTransparency = 0.3}, parent)
	corner(vf, 10); stroke(vf, C.lineDim)
	local wm = new("WorldModel", {}, vf)
	local cm = new("Camera", {FieldOfView = 35}, vf)
	vf.CurrentCamera = cm
	pcall(function() if Preview.model then Preview.model:Clone().Parent = wm end end)
	cm.CFrame = CFrame.lookAt(Vector3.new(0, 3.8, 9), Vector3.new(0, 3, 0))
end

function openCart(startTab)
	local box = modal(UDim2.fromScale(0.66, 0.84))
	local tab = startTab or "cart"
	local bCart = btn(box, "Your Cart", {Size = UDim2.fromOffset(110, 28), Position = UDim2.fromOffset(14, 10), TextSize = 12})
	local bCur = btn(box, "Current Avatar", {Size = UDim2.fromOffset(120, 28), Position = UDim2.fromOffset(132, 10), TextSize = 12})
	local list = new("ScrollingFrame", {Position = UDim2.fromOffset(14, 50), Size = UDim2.new(0.52, 0, 1, -116), BackgroundTransparency = 1, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0}, box)
	new("UIListLayout", {Padding = UDim.new(0, 6)}, list)
	cloneView(box, UDim2.new(0.56, 0, 0, 50), UDim2.new(0.42, 0, 1, -116))
	local buy = btn(box, "BUY", {Size = UDim2.new(0.42, 0, 0, 44), Position = UDim2.new(0.56, 0, 1, -58), TextSize = 16}, C.green)
	local rows = {}
	local function fill()
		for _, c in ipairs(list:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		rows = {}
		bCart.BackgroundColor3 = tab == "cart" and C.text or C.card; bCart.TextColor3 = tab == "cart" and C.dark or C.text
		bCur.BackgroundColor3 = tab == "cur" and C.text or C.card; bCur.TextColor3 = tab == "cur" and C.dark or C.text
		local items = {}
		if tab == "cart" then items = State.cart else for _, w in ipairs(State.worn) do items[#items + 1] = w.item end end
		for _, it in ipairs(items) do
			local row = new("Frame", {Size = UDim2.new(1, -6, 0, 52), BackgroundColor3 = C.card}, list)
			corner(row, 8); stroke(row, C.lineDim)
			new("ImageLabel", {Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, Image = thumb(it)}, row)
			label(row, it.Name, {Position = UDim2.fromOffset(54, 4), Size = UDim2.new(1, -140, 1, -8), TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left})
			local st = label(row, "Checking...", {Position = UDim2.new(1, -84, 0, 0), Size = UDim2.fromOffset(78, 52), TextSize = 12, Font = FONT, TextColor3 = C.sub})
			local r = {it = it}
			rows[#rows + 1] = r
			task.spawn(function()
				local ok, owned = false, false
				if it.Kind == "Asset" then ok, owned = pcall(function() return MPS:PlayerOwnsAsset(Lp, it.Id) end) end
				if not st.Parent then return end
				if ok and owned then r.owned = true; st.Text = "Owned"; st.TextColor3 = C.green
				else st.Text = (it.Price == 0 and "Free") or (it.Price and tostring(it.Price)) or "--"; st.TextColor3 = C.text end
			end)
		end
	end
	bCart.Activated:Connect(function() tab = "cart"; fill() end)
	bCur.Activated:Connect(function() tab = "cur"; fill() end)
	buy.Activated:Connect(function()
		for _, r in ipairs(rows) do
			if not r.owned and r.it.Price then
				local ev = r.it.Kind == "Bundle" and MPS.PromptBundlePurchaseFinished or MPS.PromptPurchaseFinished
				local done = false
				local cn = ev:Connect(function() done = true end)
				pcall(function()
					if r.it.Kind == "Bundle" then MPS:PromptBundlePurchase(Lp, r.it.Id) else MPS:PromptPurchase(Lp, r.it.Id) end
				end)
				local t = 0
				while not done and t < 60 do task.wait(0.25); t += 0.25 end
				cn:Disconnect()
			end
		end
	end)
	fill()
end

local REMOVE_CATS = {"All", "Accessories", "Hair", "Classic Clothing", "Layered Clothing", "Face", "Body Parts", "Animations", "Gear"}
local function removeGroups(set)
	local function hit(t) return set[groupOf(t)] end
	local d = State.base
	local accs = d:GetAccessories(true)
	for i = #accs, 1, -1 do
		local tn = REV[accs[i].AccessoryType.Name]
		if tn and hit(tn) then table.remove(accs, i) end
	end
	d:SetAccessories(accs, true)
	if set["Classic Clothing"] then d.Shirt = 0; d.Pants = 0; d.GraphicTShirt = 0 end
	if set["Face"] then d.Face = 0 end
	if set["Body Parts"] then d.Head = 0; d.Torso = 0; d.LeftArm = 0; d.RightArm = 0; d.LeftLeg = 0; d.RightLeg = 0 end
	if set["Animations"] then for _, n in ipairs(ANIM_PROPS) do d[n] = 0 end end
	if set["Gear"] then for _, t in ipairs(State.gear) do pcall(function() t:Destroy() end) end State.gear = {} end
	for i = #State.worn, 1, -1 do
		local w, keep = State.worn[i], {}
		for _, p in ipairs(w.parts) do if not hit(p.type) then keep[#keep + 1] = p end end
		if #keep == 0 then table.remove(State.worn, i) else w.parts = keep end
	end
	State.rebuild(scheduleApply)
end
local function removalDialog()
	local box, close = modal(UDim2.fromScale(0.5, 0.84))
	label(box, "Item Removal", {Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(14, 8), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left})
	local sel = {}
	local lf = new("Frame", {Position = UDim2.fromOffset(14, 46), Size = UDim2.new(0.5, 0, 1, -110), BackgroundTransparency = 1}, box)
	new("UIListLayout", {Padding = UDim.new(0, 6)}, lf)
	for _, name in ipairs(REMOVE_CATS) do
		local row = new("TextButton", {Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, lf)
		local bx = new("TextLabel", {Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(0, 3), BackgroundColor3 = C.dark, Text = "", Font = BOLD, TextSize = 14,
			TextColor3 = C.green}, row)
		corner(bx, 4); stroke(bx, C.line)
		label(row, name, {Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -30, 1, 0), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left})
		row.Activated:Connect(function() sel[name] = not sel[name]; bx.Text = sel[name] and "✓" or "" end)
	end
	cloneView(box, UDim2.new(0.55, 0, 0, 46), UDim2.new(0.42, 0, 1, -110))
	local rm = btn(box, "Remove", {Size = UDim2.new(0.5, 0, 0, 40), Position = UDim2.new(0.25, 0, 1, -54), TextSize = 15}, C.red)
	rm.Activated:Connect(function()
		local set = {}
		if sel["All"] then for _, n in ipairs(REMOVE_CATS) do set[n] = true end else set = sel end
		removeGroups(set); close()
	end)
end
local function resetDialog()
	local box, close = modal(UDim2.fromOffset(380, 330))
	label(box, "Reset avatar?", {Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 8), TextSize = 18})
	local img = new("ImageLabel", {Size = UDim2.fromOffset(150, 150), Position = UDim2.new(0.5, -75, 0, 52), BackgroundColor3 = C.dark,
		Image = "rbxthumb://type=Avatar&id=" .. Lp.UserId .. "&w=150&h=150"}, box)
	corner(img, 10)
	label(box, "Your outfit will be reset to your current Roblox avatar.", {Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 212), TextSize = 12,
		Font = FONT, TextWrapped = true, TextColor3 = C.sub})
	local no = btn(box, "Cancel", {Size = UDim2.new(0.5, -21, 0, 38), Position = UDim2.new(0, 14, 1, -50)}, C.dark)
	local ok = btn(box, "Reset", {Size = UDim2.new(0.5, -21, 0, 38), Position = UDim2.new(0.5, 7, 1, -50)}, C.text)
	ok.TextColor3 = C.dark
	no.Activated:Connect(close)
	ok.Activated:Connect(function()
		State.base = State.orig:Clone(); State.worn = {}; State.skin = nil; State.parts = {}; State.scales = {}; X.loaded = nil
		for _, t in ipairs(State.gear) do pcall(function() t:Destroy() end) end State.gear = {}
		State.rebuild(function()
			local h = myHumanoid()
			if h then pcall(function() h:ApplyDescription(State.orig) end) pcall(X.forceLive, State.orig) end
			State.dirty = false
			Data.last = nil; save()
		end)
		close()
	end)
end

------------------------------------------------------------------ bottom bar (link / palette / zoom / inspect)
local linkBox = new("TextBox", {Position = UDim2.new(0, 10, 1, -44), Size = UDim2.new(0.4, 0, 0, 34), BackgroundColor3 = C.dark, BackgroundTransparency = 0.2,
	PlaceholderText = "Enter Item Link..", Text = "", ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = C.text, PlaceholderColor3 = C.sub,
	TextXAlignment = Enum.TextXAlignment.Left}, right)
corner(linkBox, 8); stroke(linkBox, C.lineDim); new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, linkBox)
local function ibtn(text, offsetX)
	return btn(right, text, {Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, offsetX, 1, -44), TextSize = 16}, C.dark)
end
local bInspect, bZoomOut, bZoomIn, bPalette = ibtn("🔎", -44), ibtn("－", -84), ibtn("＋", -124), ibtn("🎨", -164)
local palette = new("Frame", {Size = UDim2.fromOffset(190, 84), Position = UDim2.new(1, -204, 1, -134), BackgroundColor3 = C.panel, Visible = false, ZIndex = 20}, right)
corner(palette, 10); stroke(palette, C.line, 2)
new("UIGridLayout", {CellSize = UDim2.fromOffset(24, 24), CellPadding = UDim2.fromOffset(6, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center}, palette)
for _, s in ipairs(SKINS) do
	local c = Color3.fromRGB(s[1], s[2], s[3])
	local sw = new("TextButton", {BackgroundColor3 = c, Text = "", AutoButtonColor = false}, palette)
	corner(sw, 12); stroke(sw, C.line, 1)
	sw.Activated:Connect(function() State.skin = c; State.parts = {}; palette.Visible = false; State.rebuild(scheduleApply) end)
end
bPalette.Activated:Connect(function() palette.Visible = not palette.Visible end)
bZoomIn.Activated:Connect(function() State.cols = math.max(3, State.cols - 1); relayout() end)
bZoomOut.Activated:Connect(function() State.cols = math.min(8, State.cols + 1); relayout() end)
bInspect.Activated:Connect(function()
	State.inspect = not State.inspect
	bInspect.BackgroundColor3 = State.inspect and C.green or C.dark
	toast(State.inspect and "Inspect ON: tap an item to copy its ID" or "Inspect OFF")
end)

linkBox.FocusLost:Connect(function(enter)
	if not enter or linkBox.Text == "" then return end
	local s = linkBox.Text
	local kind = s:find("/bundles/") and "Bundle" or "Asset"
	local id = tonumber(s:match("/catalog/(%d+)") or s:match("/bundles/(%d+)") or s:match("/library/(%d+)") or s:match("(%d+)"))
	if not id then toast("Invalid link") return end
	task.spawn(function()
		local ok, d = pcall(function() return AES:GetItemDetails(id, Enum.AvatarItemType[kind]) end)
		if not ok or not d then toast("Item not found") return end
		tryItem(norm(d, kind)); linkBox.Text = ""
	end)
end)
searchBox.FocusLost:Connect(function()
	State.keyword = searchBox.Text
	if tilesF.Visible then setCat(CAT.Featured) else load() end
end)

------------------------------------------------------------------ toolbar / header actions
bBack.Activated:Connect(function() if tilesF.Visible then window.Visible = false else showHome() end end)
bClose.Activated:Connect(function() window.Visible = false end)
bUndo.Activated:Connect(function() table.remove(State.worn); State.rebuild(scheduleApply) end)
tLink.Activated:Connect(function()
	local it = State.last
	if not it then toast("Try an item first") return end
	local url = "https://www.roblox.com/" .. (it.Kind == "Bundle" and "bundles/" or "catalog/") .. it.Id
	local ok = pcall(function() setclipboard(url) end)
	toast(ok and "Roblox link copied" or url)
end)
tCart.Activated:Connect(function() openCart("cur") end)
tReset.Activated:Connect(resetDialog)
tTrash.Activated:Connect(removalDialog)
tSave.Activated:Connect(savePrompt)
tAuto.BackgroundColor3 = C.green
tAuto.Activated:Connect(function()
	State.auto = not State.auto
	tAuto.BackgroundColor3 = State.auto and C.green or C.dark
	toast(State.auto and "Auto-apply on your avatar: ON (local)" or "Auto-apply: OFF (preview only)")
end)

------------------------------------------------------------------ start
task.spawn(function()
	local char = Lp.Character or Lp.CharacterAdded:Wait()
	local hum = char:WaitForChild("Humanoid")
	State.orig = hum:GetAppliedDescription()
	State.base = State.orig:Clone()
	State.rig = hum.RigType
	local back = Data.keep ~= false and Data.last and X.restore(Data.last)
	State.rebuild(back and scheduleApply or nil)
	X.watch()
end)
-- open the window by itself when the script starts (button = close/open / RightShift to hide)
pcall(function() if not window.Visible then toggleWindow() end end)
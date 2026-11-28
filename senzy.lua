local SENZY = {
	Options = {},
	Folder = "SENZY HUB",
	Version = "1",
	-- studio / brand info, shown on the Info tab and the minimize button
	Brand = {
		Name = "SENZY HUB",
		Description = "SENZY INFO",
		Logo = "rbxassetid://107218341568380",
		Discord = "https://discord.gg/rhPgnAJE4B",
	},
	GetService = function(service)
		return cloneref and cloneref(game:GetService(service)) or game:GetService(service)
	end,
}

--// Services
local TweenService     = SENZY.GetService("TweenService")
local RunService       = SENZY.GetService("RunService")
local HttpService      = SENZY.GetService("HttpService")
local ContentProvider  = SENZY.GetService("ContentProvider")
local UserInputService  = SENZY.GetService("UserInputService")
local Players          = SENZY.GetService("Players")

local isStudio    = RunService:IsStudio()
local LocalPlayer = Players.LocalPlayer

--// Theme -------------------------------------------------------------
-- A theme is only 4 colors. Every other shade is derived from them, so any
-- custom combination (including light themes) stays consistent.
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

SENZY.Presets = {
	Senzy    = { Accent = rgb(164, 108, 232), Accent2 = rgb(238, 128, 196), Background = rgb(15, 11, 21),    Text = rgb(246, 238, 250) },
	Nebula   = { Accent = rgb(79, 124, 255),  Accent2 = rgb(155, 92, 255),  Background = rgb(13, 13, 22),    Text = rgb(237, 238, 250) },
	Ocean    = { Accent = rgb(56, 132, 255),  Accent2 = rgb(34, 200, 238),  Background = rgb(10, 15, 24),    Text = rgb(232, 242, 250) },
	Amethyst = { Accent = rgb(139, 92, 246),  Accent2 = rgb(217, 100, 239), Background = rgb(17, 12, 24),    Text = rgb(244, 237, 250) },
	Rose     = { Accent = rgb(244, 92, 140),  Accent2 = rgb(251, 130, 100), Background = rgb(21, 12, 17),    Text = rgb(250, 237, 242) },
	Emerald  = { Accent = rgb(34, 190, 130),  Accent2 = rgb(60, 205, 195),  Background = rgb(10, 18, 16),    Text = rgb(233, 247, 242) },
	Mono     = { Accent = rgb(240, 240, 240), Accent2 = rgb(170, 170, 170), Background = rgb(10, 10, 10),    Text = rgb(240, 240, 240) },
	Light    = { Accent = rgb(70, 105, 240),  Accent2 = rgb(135, 80, 235),  Background = rgb(244, 245, 250), Text = rgb(25, 27, 40) },
}
SENZY.PresetOrder = { "Senzy", "Nebula", "Ocean", "Amethyst", "Rose", "Emerald", "Mono", "Light" }

local C = {
	scrim = rgb(0, 0, 0),
	white = rgb(255, 255, 255),
	ok    = rgb(110, 225, 160),
	bad   = rgb(240, 110, 125),
}

local function buildPalette(t)
	local bg, ink = t.Background, t.Text
	local function mix(a) return bg:Lerp(ink, a) end
	C.ground = bg
	C.panel  = mix(0.035)
	C.raise  = mix(0.085)
	C.hover  = mix(0.14)
	C.line   = mix(0.12)
	C.line2  = mix(0.18)
	C.ink    = ink
	C.ink2   = ink:Lerp(bg, 0.1)
	C.label  = ink:Lerp(bg, 0.26)
	C.dim    = ink:Lerp(bg, 0.4)
	C.dim2   = ink:Lerp(bg, 0.6)
	C.accent  = t.Accent
	C.accent2 = t.Accent2
	C.accentText = t.Accent:Lerp(ink, 0.35)
	-- text drawn on top of the accent: dark on bright accents, white otherwise
	local a, b = t.Accent, t.Accent2
	local lum = 0.299 * (a.R + b.R) / 2 + 0.587 * (a.G + b.G) / 2 + 0.114 * (a.B + b.B) / 2
	C.onAccent = lum > 0.68 and rgb(18, 18, 24) or C.white
end

SENZY.Theme = table.clone(SENZY.Presets.Senzy)
SENZY.ThemeName = "Senzy"
buildPalette(SENZY.Theme)

-- Live bindings: instance -> { property = theme key | function }.
-- Strong keys on purpose; entries are removed when the instance is destroyed.
local Bindings = {}

local function resolve(v)
	if type(v) == "function" then v = v() end
	if type(v) == "string" then return C[v] end
	return v
end

local function bind(obj, prop, value)
	local b = Bindings[obj]
	if type(value) == "string" or type(value) == "function" then
		if not b then
			b = {}
			Bindings[obj] = b
			obj.Destroying:Connect(function() Bindings[obj] = nil end)
		end
		b[prop] = value
	elseif b then
		b[prop] = nil
	end
	return resolve(value)
end

-- set a themed property so it keeps following the theme
local function paint(obj, prop, value)
	obj[prop] = bind(obj, prop, value)
end

local themeListeners = {}
local function refreshTheme()
	buildPalette(SENZY.Theme)
	for obj, props in pairs(Bindings) do
		for prop, value in pairs(props) do
			obj[prop] = resolve(value)
		end
	end
	for _, fn in pairs(themeListeners) do task.spawn(fn) end
end

-- SENZY:SetTheme("Ocean")  or  SENZY:SetTheme({ Accent = Color3, ... })
function SENZY:SetTheme(theme)
	if type(theme) == "string" then
		local preset = SENZY.Presets[theme]
		if not preset then return false, "Unknown theme." end
		SENZY.Theme = table.clone(preset)
		SENZY.ThemeName = theme
	elseif type(theme) == "table" then
		for k, v in pairs(theme) do
			if SENZY.Theme[k] and typeof(v) == "Color3" then SENZY.Theme[k] = v end
		end
		SENZY.ThemeName = "Custom"
	else
		return false, "Invalid theme."
	end
	refreshTheme()
	return true
end

function SENZY:SetAccent(c1, c2)
	return SENZY:SetTheme({ Accent = c1, Accent2 = c2 or c1 })
end

-- Background image shared by every window. Transparency is the image's own
-- transparency; Glass is how see-through the panels become while it is shown.
SENZY.Background = { Image = "", Transparency = 0.55, Glass = 0.3 }

function SENZY:SetBackground(image, transparency, glass)
	local bg = SENZY.Background
	if image ~= nil then bg.Image = tostring(image) end
	if transparency ~= nil then bg.Transparency = math.clamp(transparency, 0, 1) end
	if glass ~= nil then bg.Glass = math.clamp(glass, 0, 0.9) end
	for _, fn in pairs(themeListeners) do task.spawn(fn) end
end

local function toHex(c)
	return string.format("#%02X%02X%02X",
		math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function fromHex(h)
	if type(h) ~= "string" then return nil end
	local r, g, b = h:match("^#?(%x%x)(%x%x)(%x%x)$")
	if not r then return nil end
	return rgb(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end

function SENZY:ExportTheme()
	local colors = {}
	for k, v in pairs(SENZY.Theme) do colors[k] = toHex(v) end
	return { name = SENZY.ThemeName, colors = colors, background = table.clone(SENZY.Background) }
end

function SENZY:ImportTheme(data)
	if type(data) ~= "table" then return end
	for k, hex in pairs(data.colors or {}) do
		local c = fromHex(hex)
		if c and SENZY.Theme[k] then SENZY.Theme[k] = c end
	end
	SENZY.ThemeName = data.name or "Custom"
	refreshTheme()
	local bg = data.background
	if type(bg) == "table" then SENZY:SetBackground(bg.Image, bg.Transparency, bg.Glass) end
end

function SENZY:SaveTheme()
	if not (writefile and isfolder and makefolder) then return false, "Saving unavailable." end
	local ok, err = pcall(function()
		if not isfolder(SENZY.Folder) then makefolder(SENZY.Folder) end
		writefile(SENZY.Folder .. "/theme.json", HttpService:JSONEncode(SENZY:ExportTheme()))
	end)
	return ok, err
end

function SENZY:LoadTheme()
	if not (isfile and readfile) then return false, "Loading unavailable." end
	local file = SENZY.Folder .. "/theme.json"
	if not isfile(file) then return false, "No saved theme." end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
	if not ok then return false, "JSON decode failed." end
	SENZY:ImportTheme(data)
	return true
end

local FONT = "rbxasset://fonts/families/BuilderSans.json"
local W = {
	reg  = Enum.FontWeight.Regular,
	med  = Enum.FontWeight.Medium,
	semi = Enum.FontWeight.SemiBold,
	bold = Enum.FontWeight.Bold,
}
local function font(weight)
	return Font.new(FONT, weight or W.reg, Enum.FontStyle.Normal)
end

--// Builders ----------------------------------------------------------
local function new(class, props, children)
	local obj = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				if k:sub(-6) == "Color3" or k == "Color" then
					obj[k] = bind(obj, k, v)
				else
					obj[k] = v
				end
			end
		end
	end
	if children then
		for _, c in ipairs(children) do
			c.Parent = obj
		end
	end
	if props and props.Parent then
		obj.Parent = props.Parent
	end
	return obj
end

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 4) })
end

local function stroke(col, th, tr)
	return new("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = col or "line",
		Thickness = th or 1,
		Transparency = tr or 0,
	})
end

local function pad(t, r, b, l)
	return new("UIPadding", {
		PaddingTop = UDim.new(0, t or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingBottom = UDim.new(0, b or 0),
		PaddingLeft = UDim.new(0, l or 0),
	})
end

local function list(dir, padPx, align)
	return new("UIListLayout", {
		FillDirection = dir or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, padPx or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
	})
end

local function tween(inst, info, goal)
	for prop, value in pairs(goal) do
		if prop:sub(-6) == "Color3" or prop == "Color" then
			goal[prop] = bind(inst, prop, value)
		end
	end
	return TweenService:Create(inst, info, goal)
end
-- blue -> purple sweep. The host must have a white background.
local function accentGradient(rotation)
	return new("UIGradient", {
		Color = function() return ColorSequence.new(C.accent, C.accent2) end,
		Rotation = rotation or 0,
	})
end
local T = TweenInfo.new(0.12, Enum.EasingStyle.Sine)
local TQ = TweenInfo.new(0.18, Enum.EasingStyle.Quad)

local function GetGui()
	local g = Instance.new("ScreenGui")
	g.Name = "SENZY_" .. HttpService:GenerateGUID(false):sub(1, 6)
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 2147483647
	local parent = RunService:IsStudio()
		and LocalPlayer:FindFirstChild("PlayerGui")
		or (gethui and gethui())
		or (cloneref and cloneref(SENZY.GetService("CoreGui")) or SENZY.GetService("CoreGui"))
	g.Parent = parent
	return g
end

-- Resolve an icon source into something ImageLabel.Image accepts.
-- rbxassetid:// / rbxthumb / numbers pass through untouched. http(s) URLs
-- (e.g. a GitHub raw link) are downloaded and converted to a usable asset via
-- the executor's getcustomasset, cached on disk by URL so it downloads once.
local imageCache = {}
local function resolveImage(img)
	if type(img) ~= "string" or img == "" then return img end
	if img:sub(1, 4) ~= "http" then return img end
	if imageCache[img] then return imageCache[img] end
	local getcustom = getcustomasset or getsynasset or (syn and syn.getcustomasset)
	if not (getcustom and writefile and isfolder and makefolder and isfile) then
		return ""
	end
	local ok = pcall(function()
		if not isfolder(SENZY.Folder) then makefolder(SENZY.Folder) end
		if not isfolder(SENZY.Folder .. "/assets") then makefolder(SENZY.Folder .. "/assets") end
	end)
	if not ok then return "" end
	local path = img:match("^[^%?#]+") or img
	local ext = path:match("%.(%a%a%a?%a?)$") or "png"
	local hash = 5381
	for i = 1, #img do hash = (hash * 33 + img:byte(i)) % 4294967296 end
	local fname = string.format("%s/assets/%08x_%s.%s",
		SENZY.Folder, hash, (path:gsub("[^%w]", "_")):sub(-32), ext)
	if not isfile(fname) then
		local dok, data = pcall(function() return game:HttpGet(img) end)
		if not dok or not data then return "" end
		if not pcall(writefile, fname, data) then return "" end
	end
	local aok, asset = pcall(getcustom, fname)
	if aok and asset then
		imageCache[img] = asset
		return asset
	end
	return ""
end


--// Icons: Lucide image assets (IDs from the Fluent library's Icons.lua)
SENZY.Icons = {
	home        = "rbxassetid://10723407389",
	info        = "rbxassetid://10723415903",
	grid        = "rbxassetid://10723424838",
	settings    = "rbxassetid://10734950309",
	user        = "rbxassetid://10747373176",
	star        = "rbxassetid://10734966248",
	list        = "rbxassetid://10723433811",
	eye         = "rbxassetid://10723346959",
	["eye-off"] = "rbxassetid://10723346871",
}

-- accepts a name from SENZY.Icons, an asset id / URL, or a bare number
local function iconSource(icon)
	if SENZY.Icons[icon] then return SENZY.Icons[icon] end
	local text = tostring(icon)
	if text:match("^%d+$") then return "rbxassetid://" .. text end
	if text:match("^rbx") or text:match("^http") then return resolveImage(text) end
	warn("SENZY: unknown icon '" .. text .. "'")
	return SENZY.Icons.list
end

local function makeIcon(icon, parent)
	local image = new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = iconSource(icon),
		ImageColor3 = "label",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		Parent = parent,
	})
	return image, function(token) paint(image, "ImageColor3", token) end
end

-- pick a sensible icon when a tab has neither Icon nor Image
local function guessIcon(tabName)
	local n = tostring(tabName):lower()
	if n:find("info", 1, true) then return "info" end
	if n:find("main", 1, true) or n:find("home", 1, true) then return "home" end
	if n:find("setting", 1, true) or n:find("config", 1, true) then return "settings" end
	if n:find("player", 1, true) or n:find("user", 1, true) then return "user" end
	if n:find("element", 1, true) then return "grid" end
	return "list"
end


--// Intro splash (yields until it has finished) --------------------------
local function playIntro(gui, brand)
	local function info(t, style, direction, repeats)
		return TweenInfo.new(t, style or Enum.EasingStyle.Quad,
			direction or Enum.EasingDirection.Out, repeats or 0)
	end
	local function circle()
		return new("UICorner", { CornerRadius = UDim.new(1, 0) })
	end

	local splash = new("CanvasGroup", {
		Name = "Intro",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 380),
		ZIndex = 60,
		Parent = gui,
	})
	local splashScale = new("UIScale", { Parent = splash })

	local function centered(class, size, props)
		props.AnchorPoint = Vector2.new(0.5, 0.5)
		props.Position = props.Position or UDim2.fromOffset(180, 165)
		props.Size = UDim2.fromOffset(size, size)
		props.Parent = splash
		return new(class, props)
	end

	-- dark disc behind the logo, so it reads on any game background
	local disc = centered("Frame", 0, {
		BackgroundColor3 = "ground", BackgroundTransparency = 0.15, BorderSizePixel = 0,
	})
	circle().Parent = disc
	tween(disc, info(0.45, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(150, 150) }):Play()

	-- two comet rings spinning in opposite directions
	local function ring(size, thickness, startAngle, turn, seconds)
		local f = centered("Frame", 40, { BackgroundTransparency = 1 })
		circle().Parent = f
		local line = stroke("white", thickness, 0)
		line.Parent = f
		local sweep = accentGradient(startAngle)
		sweep.Transparency = NumberSequence.new(0, 1)
		sweep.Parent = line
		tween(f, info(0.6, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(size, size) }):Play()
		tween(sweep, info(seconds, Enum.EasingStyle.Linear, nil, -1), { Rotation = startAngle + turn }):Play()
	end
	ring(164, 3, 0, 360, 0.9)
	ring(192, 1.5, 180, -360, 1.4)

	-- logo spins and bounces in
	local logo = centered("ImageLabel", 0, {
		BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		Image = "", Rotation = -180, ZIndex = 3,
	})
	task.spawn(function() logo.Image = resolveImage(brand.Logo) end)
	task.wait(0.15)
	tween(logo, info(0.7, Enum.EasingStyle.Back), {
		Size = UDim2.fromOffset(120, 120), Rotation = 0,
	}):Play()
	task.wait(0.35)

	-- impact: shockwave + sparks
	local wave = centered("Frame", 110, { BackgroundTransparency = 1 })
	circle().Parent = wave
	local waveLine = stroke("accent2", 4, 0)
	waveLine.Parent = wave
	tween(wave, info(0.6), { Size = UDim2.fromOffset(300, 300) }):Play()
	tween(waveLine, info(0.6), { Transparency = 1, Thickness = 0 }):Play()

	for i = 1, 16 do
		local angle = (i / 16) * math.pi * 2
		local distance = (i % 2 == 0) and 135 or 108
		local spark = centered("Frame", (i % 2 == 0) and 7 or 5, {
			BackgroundColor3 = (i % 2 == 0) and "accent2" or "accent",
			BorderSizePixel = 0, Rotation = 45, ZIndex = 4,
		})
		tween(spark, info(0.7, Enum.EasingStyle.Quint), {
			Position = UDim2.fromOffset(180 + math.cos(angle) * distance, 165 + math.sin(angle) * distance),
			Size = UDim2.fromOffset(0, 0),
			Rotation = 225,
		}):Play()
	end

	-- name types itself in
	local title = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = font(W.bold),
		Text = brand.Name,
		TextColor3 = "ink",
		TextSize = 30,
		TextStrokeColor3 = "ground",
		TextStrokeTransparency = 0.4,
		MaxVisibleGraphemes = 0,
		Position = UDim2.fromOffset(0, 271),
		Size = UDim2.new(1, 0, 0, 36),
		Parent = splash,
	})
	local count = utf8.len(brand.Name) or #brand.Name
	for i = 1, count do
		title.MaxVisibleGraphemes = i
		task.wait(0.06)
	end

	-- loading bar
	local barBack = new("Frame", {
		BackgroundColor3 = "raise",
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(180, 319),
		Size = UDim2.fromOffset(200, 5),
		Parent = splash,
	}, { circle() })
	local barFill = new("Frame", {
		BackgroundColor3 = "white",
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Parent = barBack,
	}, { circle(), accentGradient(0) })
	tween(barFill, info(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
		{ Size = UDim2.fromScale(1, 1) }):Play()
	task.wait(0.95)

	-- zoom through and fade out
	tween(splashScale, info(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 1.35 }):Play()
	tween(splash, info(0.3), { GroupTransparency = 1 }):Play()
	task.wait(0.3)
	splash:Destroy()
end


--  WINDOW
function SENZY:Window(Settings)
	Settings = Settings or {}
	local Window = { Settings = Settings }
	if Settings.Theme then SENZY:SetTheme(Settings.Theme) end
	local gui = GetGui()

	local windowState = true
	local unloaded = false
	local tabs = {}
	local currentTabInstance
	local tabIndex = 0
	local hasGlobalSetting = false

	-- every connection to a global service is tracked so Unload() can drop it
	local connections = {}
	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end
	local ownedFlags = {}
	local function register(flag, obj)
		if flag then
			SENZY.Options[flag] = obj
			ownedFlags[flag] = obj
		end
	end

	-- panels that turn see-through while a background image is shown
	local glassSurfaces = {}
	local function glass(obj)
		glassSurfaces[obj] = true
		obj.Destroying:Connect(function() glassSurfaces[obj] = nil end)
		obj.BackgroundTransparency = SENZY.Background.Image ~= "" and SENZY.Background.Glass or 0
		return obj
	end

	local searchIndex = {} -- { inst, name(), kind, tab, section }
	local userListeners = {}
	local themeSync = {} -- refreshes the controls made by InsertThemeSection

	--// Notifications layer ------------------------------------------
	local notifications = new("Frame", {
		Name = "Notifications",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20,
		Parent = gui,
	}, {
		new("UIListLayout", {
			Padding = UDim.new(0, 8),
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		pad(12, 12, 12, 12),
	})

	--// Base window ---------------------------------------------------
	local base = new("Frame", {
		Name = "Base",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = Settings.Size or UDim2.fromOffset(760, 520),
		Visible = false, -- shown with an animation once everything is built
		BackgroundColor3 = "ground",
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		corner(14),
	})
	-- gradient outline
	do
		local edge = stroke("white", 1.4, 0.25)
		edge.Parent = base
		local edgeSweep = accentGradient(35)
		edgeSweep.Parent = edge
		tween(edgeSweep, TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{ Rotation = 395 }):Play()
	end

	--// Background image (behind everything) ---------------------------
	local bgImage = new("ImageLabel", {
		Name = "Background",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Visible = false,
		Parent = base,
	}, { corner(14) })
	local baseScale = new("UIScale", { Parent = base })

	--// Responsive fit: shrink the window to fit small screens (mobile) ---
	local userScale = 1
	local fitScale = 1
	local showWindow
	local isZoomed = false
	local function applyScale(zoomState, animate)
		local sz = Settings.Size or UDim2.fromOffset(760, 520)
		local dw, dh = sz.X.Offset, sz.Y.Offset
		if dw <= 0 then dw = base.AbsoluteSize.X end
		if dh <= 0 then dh = base.AbsoluteSize.Y end
		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
		local fit = 1
		if dw > 0 and dh > 0 and vp.X > 0 and vp.Y > 0 then
			fit = math.min(1, (vp.X * 0.94) / dw, (vp.Y * 0.92) / dh)
		end
		if type(zoomState) == "boolean" then isZoomed = zoomState end
		fitScale = userScale * fit
		if isZoomed and dw > 0 and dh > 0 then
			-- grow by 20%, but never past the edges of the screen
			local limit = math.min((vp.X * 0.97) / dw, (vp.Y * 0.95) / dh)
			fitScale = math.max(fitScale, math.min(fitScale * 1.2, limit))
		end
		if animate then
			tween(baseScale, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Scale = fitScale }):Play()
		else
			baseScale.Scale = fitScale
		end
	end
	applyScale()
	do
		local camConn
		local function hookCam()
			if camConn then camConn:Disconnect() end
			local cam = workspace.CurrentCamera
			if cam then camConn = connect(cam:GetPropertyChangedSignal("ViewportSize"), applyScale) end
			applyScale()
		end
		hookCam()
		connect(workspace:GetPropertyChangedSignal("CurrentCamera"), hookCam)
	end

	local SIDEBAR_W = Settings.SidebarWidth or 210

	--// Sidebar -------------------------------------------------------
	local sidebar = new("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = "panel",
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(0, SIDEBAR_W - 8, 1, -16),
		Parent = base,
	}, {
		corner(10),
		stroke("line", 1, 0),
	})
	glass(sidebar)

	local HEADER_H = Settings.ControlsSide == "Right" and 66 or 86
	-- Header (wordmark + subtitle + settings globe)
	local header = new("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, HEADER_H),
		Parent = sidebar,
	}, {
		pad(Settings.ControlsSide == "Right" and 18 or 40, 16, 0, 18),
	})

	local titleLabel = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		FontFace = font(W.bold),
		Text = Settings.Title or "SENZY",
		TextColor3 = "white",
		TextSize = 19,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, -20, 0, 18),
		Parent = header,
	})
	do
		-- lighten the sweep so the wordmark stays readable on dark and light themes
		new("UIGradient", {
			Color = function()
				return ColorSequence.new(C.accent:Lerp(C.ink, 0.2), C.accent2:Lerp(C.ink, 0.2))
			end,
			Parent = titleLabel,
		})
	end
	local subtitleLabel = new("TextLabel", {
		Name = "Subtitle",
		BackgroundTransparency = 1,
		FontFace = font(W.med),
		Text = Settings.Subtitle or "",
		TextColor3 = "dim",
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, -20, 0, 14),
		Parent = header,
	})

	local globeBtn = new("ImageButton", {
		Name = "Settings",
		BackgroundTransparency = 1,
		Image = "rbxassetid://108952102602834",
		ImageColor3 = "label",
		ImageTransparency = 0.35,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		Size = UDim2.fromOffset(15, 15),
		Visible = false,
		Parent = header,
	})
	globeBtn.MouseEnter:Connect(function()
		tween(globeBtn, T, { ImageTransparency = 0.1 }):Play()
	end)
	globeBtn.MouseLeave:Connect(function()
		tween(globeBtn, T, { ImageTransparency = 0.35 }):Play()
	end)

	new("Frame", {
		BackgroundColor3 = "line",
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, HEADER_H),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = sidebar,
	})

	-- Tab list
	local tabList = new("ScrollingFrame", {
		Name = "TabList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, HEADER_H + 1),
		Size = UDim2.new(1, 0, 1, -(HEADER_H + 1) - 62),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = "line2",
		ScrollBarImageTransparency = 0.4,
		TopImage = "", BottomImage = "",
		Parent = sidebar,
	}, {
		list(nil, 3, Enum.HorizontalAlignment.Center),
		pad(12, 0, 12, 0),
	})

	-- User info (bottom)
	local userInfo = new("Frame", {
		Name = "UserInfo",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		Parent = sidebar,
	}, {
		pad(0, 14, 0, 14),
	})
	new("Frame", {
		BackgroundColor3 = "line",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		Parent = userInfo,
	})

	local isReady, headshotImage = pcall(function()
		return Players:GetUserThumbnailAsync(LocalPlayer.UserId,
			Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size48x48)
	end)

	local headshot = new("ImageLabel", {
		Name = "Headshot",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 2),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = "raise",
		BorderSizePixel = 0,
		Image = (isReady and headshotImage) or "",
		Parent = userInfo,
	}, {
		corner(15),
		stroke("line2", 1, 0),
	})

	local displayName = new("TextLabel", {
		Name = "DisplayName",
		BackgroundTransparency = 1,
		FontFace = font(W.semi),
		Text = LocalPlayer.DisplayName,
		TextColor3 = "ink2",
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 40, 0.5, -9),
		Size = UDim2.new(1, -44, 0, 13),
		Parent = userInfo,
	})
	local username = new("TextLabel", {
		Name = "Username",
		BackgroundTransparency = 1,
		FontFace = font(W.reg),
		Text = "@" .. LocalPlayer.Name,
		TextColor3 = "dim",
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 40, 0.5, 5),
		Size = UDim2.new(1, -44, 0, 12),
		Parent = userInfo,
	})

	--// Content -------------------------------------------------------
	local content = new("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(1, -SIDEBAR_W, 1, 0),
		BackgroundTransparency = 1,
		Parent = base,
	})

	local topbar = new("Frame", {
		Name = "Topbar",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 48),
		Parent = content,
	}, {
		pad(0, 16, 0, 20),
	})
	new("Frame", {
		BackgroundColor3 = "line",
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = topbar,
	})

	local currentTabLabel = new("TextLabel", {
		Name = "CurrentTab",
		BackgroundTransparency = 1,
		FontFace = font(W.semi),
		Text = "",
		TextColor3 = "ink2",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, Settings.ControlsSide == "Right" and -290 or -220, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = topbar,
	})

	local searchHolder = new("Frame", {
		Name = "Search",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, Settings.ControlsSide == "Right" and -76 or 0, 0.5, 0),
		Size = UDim2.fromOffset(200, 28),
		BackgroundColor3 = "raise",
		BorderSizePixel = 0,
		Parent = topbar,
	}, { corner(8), pad(0, 10, 0, 10) })
	local searchStroke = stroke("line", 1, 0)
	searchStroke.Parent = searchHolder
	local globalSearch = new("TextBox", {
		BackgroundTransparency = 1,
		FontFace = font(W.med),
		PlaceholderText = "Search...  (Ctrl+K)",
		PlaceholderColor3 = "dim2",
		Text = "",
		TextColor3 = "ink",
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Size = UDim2.fromScale(1, 1),
		Parent = searchHolder,
	})

	-- window controls: macOS "traffic lights", top left by default.
	-- Settings.ControlsSide = "Right" keeps them at the top right instead.
	local controlsLeft = Settings.ControlsSide ~= "Right"
	local controls = new("Frame", {
		Name = "Controls",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(controlsLeft and 0 or 1, 0.5),
		Position = controlsLeft and UDim2.fromOffset(14, 20) or UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(66, 22),
		ZIndex = 3,
		Parent = controlsLeft and sidebar or topbar,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 3),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	local glyphs = {}
	local function trafficLight(name, color, glyph, order)
		-- the button is larger than the dot, so it is easier to hit on touch screens
		local b = new("TextButton", {
			Name = name,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			Size = UDim2.fromOffset(20, 22),
			ZIndex = 3,
			Parent = controls,
		})
		local dot = new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(13, 13),
			ZIndex = 3,
			Parent = b,
		}, { corner(7), stroke(color:Lerp(Color3.fromRGB(0, 0, 0), 0.22), 1, 0) })
		local mark = new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.bold),
			Text = glyph,
			TextColor3 = color:Lerp(Color3.fromRGB(0, 0, 0), 0.62),
			TextSize = 13,
			TextTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -1),
			Size = UDim2.fromOffset(13, 13),
			ZIndex = 4,
			Parent = dot,
		})
		table.insert(glyphs, mark)
		b.MouseEnter:Connect(function()
			tween(dot, T, { Size = UDim2.fromOffset(15, 15) }):Play()
		end)
		b.MouseLeave:Connect(function()
			tween(dot, T, { Size = UDim2.fromOffset(13, 13) }):Play()
		end)
		return b
	end
	local exit = trafficLight("Close", Color3.fromRGB(255, 95, 87), "×", 1)
	local minimize = trafficLight("Minimize", Color3.fromRGB(254, 188, 46), "–", 2)
	local zoom = trafficLight("Zoom", Color3.fromRGB(40, 200, 64), "+", 3)

	-- like macOS, all three symbols appear when the pointer is over the group
	local function showGlyphs(on)
		for _, mark in ipairs(glyphs) do
			tween(mark, T, { TextTransparency = on and 0 or 1 }):Play()
		end
	end
	controls.MouseEnter:Connect(function() showGlyphs(true) end)
	controls.MouseLeave:Connect(function() showGlyphs(false) end)

	local zoomed = false
	zoom.MouseButton1Click:Connect(function()
		zoomed = not zoomed
		applyScale(zoomed, true)
	end)

	-- element viewport (holds all tab content frames)
	local viewport = new("Frame", {
		Name = "Viewport",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 1, -48),
		ClipsDescendants = true,
		Parent = content,
	})

	--// Global search (across every tab) ------------------------------
	-- A TextButton so clicks never fall through to the controls underneath.
	local results = new("TextButton", {
		Name = "SearchResults",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = "panel",
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 46),
		Size = UDim2.fromOffset(300, 40),
		Visible = false,
		ZIndex = 35,
		Parent = content,
	}, { corner(10), stroke("line2", 1, 0) })
	local resultList = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = "accent",
		TopImage = "", BottomImage = "",
		ZIndex = 35,
		Parent = results,
	}, { list(nil, 2), pad(6, 6, 6, 6) })
	local noResult = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = font(W.med),
		Text = "No results",
		TextColor3 = "dim",
		TextSize = 13,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 999,
		ZIndex = 35,
		Parent = resultList,
	})

	local resultRows = {}
	local firstMatch

	local function flash(inst)
		local s = baseScale.Scale > 0 and baseScale.Scale or 1
		local rel = (inst.AbsolutePosition - viewport.AbsolutePosition) / s
		local size = inst.AbsoluteSize / s
		local mark = new("Frame", {
			BackgroundColor3 = "accent",
			BackgroundTransparency = 0.78,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(rel.X - 5, rel.Y - 3),
			Size = UDim2.fromOffset(size.X + 10, size.Y + 6),
			ZIndex = 10,
			Parent = viewport,
		}, { corner(8) })
		local ring = stroke("accent", 1.5, 0)
		ring.Parent = mark
		task.delay(0.8, function()
			if not mark.Parent then return end
			local info = TweenInfo.new(0.5)
			tween(ring, info, { Transparency = 1 }):Play()
			tween(mark, info, { BackgroundTransparency = 1 }):Play()
			task.wait(0.5)
			mark:Destroy()
		end)
	end

	local function jumpTo(entry)
		globalSearch.Text = ""
		globalSearch:ReleaseFocus()
		entry.tab.select()
		task.spawn(function()
			task.wait() -- let the tab lay out before measuring
			task.wait()
			if not entry.inst.Parent then return end
			local scroll = entry.tab.scroll
			local s = baseScale.Scale > 0 and baseScale.Scale or 1
			local y = (entry.inst.AbsolutePosition.Y - scroll.AbsolutePosition.Y) / s
			scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.CanvasPosition.Y + y - 40))
			task.wait()
			if currentTabInstance == entry.tab.content then flash(entry.inst) end
		end)
	end

	local function runSearch()
		for _, r in ipairs(resultRows) do r:Destroy() end
		table.clear(resultRows)
		firstMatch = nil
		local q = globalSearch.Text:lower():match("^%s*(.-)%s*$")
		if q == "" then
			results.Visible = false
			return
		end
		local count = 0
		for _, e in ipairs(searchIndex) do
			if count >= 30 then break end
			local name = tostring(e.name())
			local path = e.tab.name .. (e.section ~= "" and ("  /  " .. e.section) or "")
			local hay = (name .. " " .. path):lower()
			-- respect SetVisibility(false) on the element
			if e.inst.Parent and e.inst.Visible and hay:find(q, 1, true) then
				count += 1
				firstMatch = firstMatch or e
				local row = new("TextButton", {
					Text = "",
					AutoButtonColor = false,
					BackgroundColor3 = "raise",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					LayoutOrder = count,
					Size = UDim2.new(1, 0, 0, 40),
					ZIndex = 36,
					Parent = resultList,
				}, { corner(7), pad(4, 10, 4, 10) })
				new("TextLabel", {
					BackgroundTransparency = 1,
					FontFace = font(W.semi),
					Text = name,
					TextColor3 = "ink",
					TextSize = 13,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Size = UDim2.new(1, 0, 0, 17),
					ZIndex = 36,
					Parent = row,
				})
				new("TextLabel", {
					BackgroundTransparency = 1,
					FontFace = font(W.reg),
					Text = path .. "  -  " .. e.kind,
					TextColor3 = "dim",
					TextSize = 11,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Position = UDim2.fromOffset(0, 18),
					Size = UDim2.new(1, 0, 0, 14),
					ZIndex = 36,
					Parent = row,
				})
				row.MouseEnter:Connect(function() row.BackgroundTransparency = 0 end)
				row.MouseLeave:Connect(function() row.BackgroundTransparency = 1 end)
				row.MouseButton1Click:Connect(function() jumpTo(e) end)
				table.insert(resultRows, row)
			end
		end
		noResult.Visible = count == 0
		local h = count == 0 and 40 or math.min(280, count * 42 + 12)
		resultList.CanvasPosition = Vector2.new(0, 0)
		if not results.Visible then
			results.Size = UDim2.fromOffset(300, 0)
			results.ClipsDescendants = true
			results.Visible = true
		end
		tween(results, TQ, { Size = UDim2.fromOffset(300, h) }):Play()
	end

	globalSearch:GetPropertyChangedSignal("Text"):Connect(runSearch)
	globalSearch.Focused:Connect(function()
		tween(searchStroke, T, { Color = "accent" }):Play()
	end)
	globalSearch.FocusLost:Connect(function(enterPressed)
		tween(searchStroke, T, { Color = "line" }):Play()
		if enterPressed and firstMatch then jumpTo(firstMatch) end
	end)
	connect(UserInputService.InputBegan, function(input)
		if input.KeyCode == Enum.KeyCode.K and windowState
			and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
				or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
			globalSearch:CaptureFocus()
		end
	end)

	--// Dragging (by topbar) -----------------------------------------
	do
		local dragging, dragStart, startPos
		local dragHandle = new("TextButton", {
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(1, Settings.ControlsSide == "Right" and -290 or -220, 1, 0),
			Parent = topbar,
		})
		dragHandle.ZIndex = 0
		local function begin(input)
			dragging = true
			dragStart = input.Position
			startPos = base.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
		dragHandle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				begin(input)
			end
		end)
		-- also allow dragging by the sidebar header (wordmark) area
		local headerDrag = new("TextButton", {
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 0,
			Size = UDim2.new(1, 0, 1, 0),
			Parent = header,
		})
		headerDrag.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				begin(input)
			end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - dragStart
				base.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
	end


	--  GLOBAL SETTINGS PANEL
	local gsPanel = new("Frame", {
		Name = "GlobalSettings",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(SIDEBAR_W - 6, HEADER_H - 4),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = "panel",
		BorderSizePixel = 0,
		ZIndex = 30,
		Visible = false,
		Parent = base,
	}, {
		corner(12), stroke("line2", 1, 0),
		pad(10, 12, 10, 12),
		list(nil, 4),
	})
	local gsScale = new("UIScale", { Scale = 0, Parent = gsPanel })
	local gsOpen = false
	local gsHover = false

	local function toggleGS()
		if gsOpen then
			gsPanel.Visible = true
			local tw = tween(gsScale, TQ, { Scale = 0 })
			tw:Play(); tw.Completed:Wait()
			gsPanel.Visible = false
			gsOpen = false
		else
			gsPanel.Visible = true
			gsScale.Scale = 0
			tween(gsScale, TQ, { Scale = 1 }):Play()
			gsOpen = true
		end
	end
	globeBtn.MouseButton1Click:Connect(function()
		if hasGlobalSetting then toggleGS() end
	end)
	gsPanel.MouseEnter:Connect(function() gsHover = true end)
	gsPanel.MouseLeave:Connect(function() gsHover = false end)
	connect(UserInputService.InputBegan, function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 and gsOpen and not gsHover then
			task.wait()
			if not gsHover then toggleGS() end
		end
	end)

	function Window:GlobalSetting(cfg)
		hasGlobalSetting = true
		globeBtn.Visible = true
		local GS = {}
		local row = new("TextButton", {
			BackgroundColor3 = "panel",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			Text = "",
			Size = UDim2.new(0, 190, 0, 30),
			Parent = gsPanel,
		}, { pad(0, 10, 0, 10) })

		local check = new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.bold),
			Text = "•",
			TextColor3 = "ink",
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(14, 30),
			Parent = row,
		})
		local nameLbl = new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.med),
			Text = cfg.Name,
			TextColor3 = "label",
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 18, 0.5, 0),
			Size = UDim2.new(1, -18, 1, 0),
			Parent = row,
		})

		local state = cfg.Default
		local function render()
			paint(check, "TextColor3", state and "accent" or "dim2")
			check.Text = state and "•" or "◦"
			paint(nameLbl, "TextColor3", state and "ink2" or "label")
		end
		render()
		row.MouseButton1Click:Connect(function()
			state = not state
			render()
			task.spawn(function()
				if cfg.Callback then cfg.Callback(state) end
			end)
		end)
		function GS:UpdateName(n) nameLbl.Text = n end
		function GS:UpdateState(s) state = s; render() end
		return GS
	end


	--  TAB GROUP  /  TAB

	function Window:TabGroup()
		local Group = {}

		local groupFrame = new("Frame", {
			Name = "TabGroup",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, -24, 0, 0),
			Parent = tabList,
		}, { list(nil, 3) })
		Group.Frame = groupFrame

		if Settings.__firstGroup ~= false then
			Settings.__firstGroup = false
		end

		function Group:Tab(tset)
			if type(tset) == "string" then tset = { Name = tset } end
			tset = tset or {}
			local Tab = { Settings = tset }

			tabIndex += 1
			local switcher = new("TextButton", {
				Name = "TabSwitcher",
				BackgroundColor3 = "accent",
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				BorderSizePixel = 0,
				Text = "",
				LayoutOrder = tabIndex,
				Size = UDim2.new(1, 0, 0, 34),
				Parent = groupFrame,
			}, { corner(6), pad(0, 10, 0, 12) })
			local swStroke = stroke("accent", 1, 1)
			swStroke.Parent = switcher

			-- tset.Icon = icon name or asset id (tset.Image still works)
			local swIcon, setIcon = makeIcon(tset.Image or tset.Icon or guessIcon(tset.Name), switcher)
			local swName = new("TextLabel", {
				BackgroundTransparency = 1,
				FontFace = font(W.med),
				Text = tset.Name or "Tab",
				TextColor3 = "label",
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.new(0, 26, 0, 0),
				Size = UDim2.new(1, -26, 1, 0),
				Parent = switcher,
			})

			-- tab content
			local tabContent = new("Frame", {
				Name = "TabContent",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Visible = false,
			})
			local scroll = new("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 2,
				ScrollBarImageColor3 = "line2",
				ScrollBarImageTransparency = 0.4,
				TopImage = "", BottomImage = "",
				Parent = tabContent,
			}, {
				pad(16, 0, 16, 0),
			})
			-- explicit centered width: ScrollingFrame UIPadding shifts a Scale(1)
			-- child's position but does NOT shrink its width, which overflows the
			-- clip. Size the columns holder directly and center it instead.
			local columns = new("Frame", {
				Name = "Columns",
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.new(1, -30, 0, 0),
				Parent = scroll,
			}, {
				list(Enum.FillDirection.Horizontal, 14),
			})
			local left = new("Frame", {
				Name = "Left",
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(0.5, -7, 0, 0),
				Parent = columns,
			}, { list(nil, 14) })
			local right = new("Frame", {
				Name = "Right",
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Size = UDim2.new(0.5, -7, 0, 0),
				Parent = columns,
			}, { list(nil, 14) })

			--// Section --------------------------------------------
			function Tab:Section(sset, side)
				if type(sset) == "string" then sset = { Name = sset, Side = side } end
				sset = sset or {}
				local Section = {}
				local host = (sset.Side == "Right") and right or left

				local card = new("Frame", {
					Name = "Section",
					BackgroundColor3 = "panel",
					BorderSizePixel = 0,
					AutomaticSize = Enum.AutomaticSize.Y,
					Size = UDim2.new(1, 0, 0, 0),
					Parent = host,
				}, {
					corner(10), stroke("line", 1, 0),
					pad(16, 16, 16, 16),
					list(nil, 8),
				})

				glass(card)

				if sset.Name then
					new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.bold),
						Text = string.upper(sset.Name),
						TextColor3 = "accentText",
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						Size = UDim2.new(1, 0, 0, 14),
						LayoutOrder = -10,
						Parent = card,
					})
				end

				local sectionName = sset.Name or ""
				local tabRef = {
					name = tset.Name or "Tab",
					content = tabContent,
					scroll = scroll,
					select = function() Tab:Select() end,
				}
				local function index(inst, kind, getName)
					local entry = { inst = inst, kind = kind, name = getName, tab = tabRef, section = sectionName }
					table.insert(searchIndex, entry)
					inst.Destroying:Connect(function()
						local i = table.find(searchIndex, entry)
						if i then table.remove(searchIndex, i) end
					end)
				end

				-- shared row factory (name left, control right)
				local function baseRow(height)
					local row = new("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, height or 30),
						Parent = card,
					})
					return row
				end
				local function nameLabel(row, txt, rightPad)
					return new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.med),
						Text = txt,
						TextColor3 = "ink2",
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromScale(0, 0.5),
						Size = UDim2.new(1, -(rightPad or 60), 1, 0),
						Parent = row,
					})
				end

				--// Button ------------------------------------------
				function Section:Button(cfg, Flag)
					local B = { Settings = cfg }
					local btn = new("TextButton", {
						BackgroundColor3 = "raise",
						AutoButtonColor = false,
						BorderSizePixel = 0,
						Text = "",
						Size = UDim2.new(1, 0, 0, 32),
						Parent = card,
					}, { corner(8), stroke("line", 1, 0) })
					local lbl = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.semi),
						Text = cfg.Name,
						TextColor3 = "ink2",
						TextSize = 13,
						Size = UDim2.fromScale(1, 1),
						Parent = btn,
					})
					btn.MouseEnter:Connect(function()
						tween(btn, T, { BackgroundColor3 = function() return C.raise:Lerp(C.accent, 0.28) end }):Play()
						tween(lbl, T, { TextColor3 = "ink" }):Play()
					end)
					btn.MouseLeave:Connect(function()
						tween(btn, T, { BackgroundColor3 = "raise" }):Play()
						tween(lbl, T, { TextColor3 = "ink2" }):Play()
					end)
					btn.ClipsDescendants = true
					btn.InputBegan:Connect(function(i)
						if i.UserInputType ~= Enum.UserInputType.MouseButton1
							and i.UserInputType ~= Enum.UserInputType.Touch then return end
						local k = baseScale.Scale > 0 and baseScale.Scale or 1
						local x = (i.Position.X - btn.AbsolutePosition.X) / k
						local y = (i.Position.Y - btn.AbsolutePosition.Y) / k
						local ripple = new("Frame", {
							BackgroundColor3 = "accent2",
							BackgroundTransparency = 0.6,
							BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromOffset(x, y),
							Size = UDim2.fromOffset(0, 0),
							Parent = btn,
						}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
						local reach = btn.AbsoluteSize.X / k * 2
						local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						tween(ripple, info, {
							Size = UDim2.fromOffset(reach, reach),
							BackgroundTransparency = 1,
						}):Play()
						task.delay(0.45, function() ripple:Destroy() end)
					end)
					btn.MouseButton1Click:Connect(function()
						if cfg.Callback then task.spawn(cfg.Callback) end
					end)
					index(btn, "Button", function() return lbl.Text end)
					function B:UpdateName(n) lbl.Text = n end
					function B:SetVisibility(s) btn.Visible = s end
					register(Flag or cfg.Flag, B)
					return B
				end

				--// Toggle ------------------------------------------
				function Section:Toggle(cfg, Flag)
					local Tg = { Settings = cfg, Class = "Toggle" }
					local row = baseRow(30)
					nameLabel(row, cfg.Name, 70)

					local pill = new("TextButton", {
						BackgroundColor3 = "raise",
						AutoButtonColor = false,
						BorderSizePixel = 0,
						Text = "",
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.fromOffset(38, 20),
						Parent = row,
					}, { corner(10), stroke("line2", 1, 0) })
					local pillSweep = accentGradient(0)
					pillSweep.Enabled = false
					pillSweep.Parent = pill
					local knob = new("Frame", {
						BackgroundColor3 = "dim",
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 3, 0.5, 0),
						Size = UDim2.fromOffset(14, 14),
						Parent = pill,
					}, { corner(7) })

					-- status light in front of the switch: halo + solid core
					local light = new("Frame", {
						Name = "StatusLight",
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(1, -52, 0.5, 0),
						Size = UDim2.fromOffset(18, 18),
						Parent = row,
					})
					local function orb(size, transparency, color)
						return new("Frame", {
							BackgroundColor3 = color,
							BackgroundTransparency = transparency,
							BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.5),
							Size = UDim2.fromOffset(size, size),
							Parent = light,
						}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
					end
					local halo = orb(12, 1, "ok")
					local core = orb(6, 0, "dim2")
					local pulse

					local function renderLight(on)
						if pulse then pulse:Cancel(); pulse = nil end
						tween(core, T, { BackgroundColor3 = on and "ok" or "dim2" }):Play()
						if on then
							halo.Size = UDim2.fromOffset(10, 10)
							halo.BackgroundTransparency = 0.5
							-- repeats forever, reversing, for a soft breathing glow
							pulse = tween(halo, TweenInfo.new(0.9, Enum.EasingStyle.Sine,
								Enum.EasingDirection.InOut, -1, true),
								{ Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 0.85 })
							pulse:Play()
						else
							halo.BackgroundTransparency = 1
						end
					end

					local spring = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					local st = cfg.Default and true or false
					local function render(fireCb)
						renderLight(st)
						pillSweep.Enabled = st
						if st then
							tween(pill, T, { BackgroundColor3 = "white" }):Play()
							tween(knob, spring, {
								Position = UDim2.new(1, -17, 0.5, 0),
								BackgroundColor3 = "onAccent",
							}):Play()
						else
							tween(pill, T, { BackgroundColor3 = "raise" }):Play()
							tween(knob, spring, {
								Position = UDim2.new(0, 3, 0.5, 0),
								BackgroundColor3 = "dim",
							}):Play()
						end
						Tg.State = st
						if fireCb and cfg.Callback then task.spawn(cfg.Callback, st) end
					end
					render(false)
					-- tweens may not run while the tab is detached; restart the glow on show
					row.AncestryChanged:Connect(function()
						if st then renderLight(true) end
					end)
					index(row, "Toggle", function() return cfg.Name end)
					pill.MouseButton1Click:Connect(function()
						st = not st; render(true)
					end)

					function Tg:Toggle() st = not st; render(true) end
					function Tg:UpdateState(s, silent) st = s and true or false; render(not silent) end
					function Tg:GetState() return st end
					function Tg:UpdateName(n) cfg.Name = n; row.TextLabel.Text = n end
					function Tg:SetVisibility(s) row.Visible = s end
					register(Flag or cfg.Flag, Tg)
					return Tg
				end

				--// Slider ------------------------------------------
				function Section:Slider(cfg, Flag)
					local S = { Settings = cfg, Class = "Slider" }
					local row = baseRow(42)
					new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.med),
						Text = cfg.Name,
						TextColor3 = "ink2",
						TextSize = 13,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ClipsDescendants = true,
						Position = UDim2.fromScale(0, 0),
						Size = UDim2.new(1, -70, 0, 16),
						Parent = row,
					})
					local valBox = new("TextBox", {
						BackgroundColor3 = "raise",
						BorderSizePixel = 0,
						FontFace = font(W.med),
						Text = "",
						TextColor3 = "ink",
						TextSize = 12,
						ClearTextOnFocus = false,
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.fromScale(1, 0),
						Size = UDim2.fromOffset(58, 18),
						Parent = row,
					}, { corner(4), stroke("line", 1, 0), pad(0, 4, 0, 4) })

					local barBg = new("Frame", {
						BackgroundColor3 = "raise",
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 0, 1, -4),
						Size = UDim2.new(1, 0, 0, 4),
						Parent = row,
					}, { corner(2) })
					local fill = new("Frame", {
						BackgroundColor3 = "white",
						BorderSizePixel = 0,
						Size = UDim2.fromScale(0, 1),
						Parent = barBg,
					}, { corner(2), accentGradient(0) })
					local knob = new("TextButton", {
						BackgroundColor3 = "white",
						AutoButtonColor = false,
						BorderSizePixel = 0,
						Text = "",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.fromOffset(12, 12),
						ZIndex = 3,
						Parent = barBg,
					}, { corner(6), stroke("accent", 2, 0) })

					local minv = cfg.Minimum or 0
					local maxv = cfg.Maximum or 100
					local prec = cfg.Precision
					local finalValue = cfg.Default or minv

					local function fmt(v)
						local method = cfg.DisplayMethod
						local body
						if method == "Percent" then
							local p = maxv > minv and (v - minv) / (maxv - minv) * 100 or 0
							body = (prec and string.format("%." .. prec .. "f", p) or tostring(math.round(p))) .. "%"
						elseif method == "Degrees" then
							body = (prec and string.format("%." .. prec .. "f", v) or tostring(math.round(v))) .. "°"
						elseif prec then
							body = string.format("%." .. prec .. "f", v)
						else
							body = tostring(math.round(v))
						end
						return (cfg.Prefix or "") .. body .. (cfg.Suffix or "")
					end

					local function apply(v, silent)
						v = math.clamp(v, minv, maxv)
						finalValue = v
						local a = maxv > minv and (v - minv) / (maxv - minv) or 0
						fill.Size = UDim2.fromScale(a, 1)
						knob.Position = UDim2.fromScale(a, 0.5)
						valBox.Text = fmt(v)
						S.Value = v
						if not silent and cfg.Callback then task.spawn(cfg.Callback, v) end
					end
					apply(finalValue, true)
					index(row, "Slider", function() return cfg.Name end)

					local dragging = false
					local function fromX(px)
						local a = math.clamp((px - barBg.AbsolutePosition.X) / barBg.AbsoluteSize.X, 0, 1)
						apply(minv + a * (maxv - minv))
					end
					knob.InputBegan:Connect(function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1
							or i.UserInputType == Enum.UserInputType.Touch then dragging = true end
					end)
					barBg.InputBegan:Connect(function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1
							or i.UserInputType == Enum.UserInputType.Touch then
							dragging = true; fromX(i.Position.X)
						end
					end)
					connect(UserInputService.InputChanged, function(i)
						if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
							or i.UserInputType == Enum.UserInputType.Touch) then
							fromX(i.Position.X)
						end
					end)
					connect(UserInputService.InputEnded, function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1
							or i.UserInputType == Enum.UserInputType.Touch then
							if dragging and cfg.onInputComplete then cfg.onInputComplete(finalValue) end
							dragging = false
						end
					end)
					valBox.FocusLost:Connect(function()
						local n = tonumber((valBox.Text:gsub("[^%d%.%-]", "")))
						if n then apply(n) else valBox.Text = fmt(finalValue) end
					end)

					function S:UpdateValue(v, silent)
						v = tonumber(v)
						if v then apply(v, silent) end
					end
					function S:GetValue() return finalValue end
					function S:SetVisibility(s) row.Visible = s end
					register(Flag or cfg.Flag, S)
					return S
				end

				--// Input -------------------------------------------
				function Section:Input(cfg, Flag)
					local I = { Settings = cfg, Class = "Input" }
					local row = baseRow(30)
					nameLabel(row, cfg.Name, 130)

					local box = new("TextBox", {
						BackgroundColor3 = "raise",
						BorderSizePixel = 0,
						FontFace = font(W.med),
						Text = cfg.Default or "",
						PlaceholderText = cfg.Placeholder or "",
						PlaceholderColor3 = "dim2",
						TextColor3 = "ink",
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						ClearTextOnFocus = false,
						ClipsDescendants = true,
						TextTruncate = Enum.TextTruncate.AtEnd,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.fromOffset(120, 22),
						Parent = row,
					}, { corner(4), stroke("line", 1, 0), pad(0, 8, 0, 8) })

					local function limit(v)
						if cfg.CharacterLimit then return v:sub(1, cfg.CharacterLimit) end
						return v
					end
					local subs = {
						All = function(v) return limit(v) end,
						Numeric = function(v) return limit((v:gsub("[^%d%.%-]", ""))) end,
						Alphabetic = function(v) return limit((v:gsub("[^%a ]", ""))) end,
						AlphaNumeric = function(v) return limit((v:gsub("[^%w]", ""))) end,
					}
					local accept = type(cfg.AcceptedCharacters) == "function"
						and cfg.AcceptedCharacters or (subs[cfg.AcceptedCharacters] or subs.All)

					I.Text = box.Text -- so an untouched default is still saved
					index(row, "Input", function() return cfg.Name end)

					box:GetPropertyChangedSignal("Text"):Connect(function()
						box.Text = accept(box.Text)
						I.Text = box.Text
						if cfg.onChanged then cfg.onChanged(box.Text) end
					end)
					box.FocusLost:Connect(function()
						if cfg.Callback then task.spawn(cfg.Callback, box.Text) end
					end)

					function I:GetInput() return box.Text end
					function I:UpdateText(t, silent)
						box.Text = accept(tostring(t))
						if not silent and cfg.Callback then task.spawn(cfg.Callback, box.Text) end
					end
					function I:UpdatePlaceholder(p) box.PlaceholderText = p end
					function I:SetVisibility(s) row.Visible = s end
					register(Flag or cfg.Flag, I)
					return I
				end

				--// Keybind -----------------------------------------
				function Section:Keybind(cfg, Flag)
					local K = { Settings = cfg, Class = "Keybind" }
					local row = baseRow(30)
					nameLabel(row, cfg.Name, 90)

					local box = new("TextButton", {
						BackgroundColor3 = "raise",
						AutoButtonColor = false,
						BorderSizePixel = 0,
						FontFace = font(W.med),
						Text = cfg.Default and cfg.Default.Name or "...",
						TextColor3 = "ink",
						TextSize = 12,
						AutomaticSize = Enum.AutomaticSize.X,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.fromOffset(40, 22),
						Parent = row,
					}, { corner(4), stroke("line", 1, 0), pad(0, 10, 0, 10) })

					local binded = cfg.Default
					local listening = false

					box.MouseButton1Click:Connect(function()
						listening = true
						box.Text = "..."
						paint(box, "TextColor3", "ok")
					end)
					connect(UserInputService.InputBegan, function(input, gpe)
						if listening then
							if input.UserInputType == Enum.UserInputType.Keyboard then
								binded = input.KeyCode
								box.Text = input.KeyCode.Name
							elseif input.UserInputType == Enum.UserInputType.MouseButton1
								or input.UserInputType == Enum.UserInputType.MouseButton2 then
								binded = input.UserInputType
								box.Text = input.UserInputType.Name
							else return end
							paint(box, "TextColor3", "ink")
							listening = false
							if cfg.onBinded then cfg.onBinded(binded) end
							return
						end
						if gpe then return end
						if binded and (input.KeyCode == binded or input.UserInputType == binded) then
							if cfg.Callback then cfg.Callback(binded) end
							if cfg.onBindHeld then cfg.onBindHeld(true, binded) end
						end
					end)
					connect(UserInputService.InputEnded, function(input)
						if not listening and binded and (input.KeyCode == binded or input.UserInputType == binded) then
							if cfg.onBindHeld then cfg.onBindHeld(false, binded) end
						end
					end)

					index(row, "Keybind", function() return cfg.Name end)
					function K:Bind(key) binded = key; box.Text = key.Name end
					function K:Unbind() binded = nil; box.Text = "..." end
					function K:GetBind() return binded end
					function K:SetVisibility(s) row.Visible = s end
					register(Flag or cfg.Flag, K)
					return K
				end

				--// Dropdown ----------------------------------------
				function Section:Dropdown(cfg, Flag)
					local D = { Settings = cfg, Class = "Dropdown" }
					local Selected = {}
					local OptionObjs = {}

					local wrap = new("Frame", {
						BackgroundColor3 = "raise",
						BorderSizePixel = 0,
						ClipsDescendants = true,
						Size = UDim2.new(1, 0, 0, 32),
						Parent = card,
					}, { corner(8), stroke("line", 1, 0) })

					local headBtn = new("TextButton", {
						BackgroundTransparency = 1,
						AutoButtonColor = false,
						Text = "",
						Size = UDim2.new(1, 0, 0, 32),
						Parent = wrap,
					}, { pad(0, 12, 0, 12) })
					local headLbl = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.med),
						TextColor3 = "ink2",
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						Size = UDim2.new(1, -18, 1, 0),
						Parent = headBtn,
					})
					local arrow = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.bold),
						Text = "v",
						TextColor3 = "dim",
						TextSize = 12,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.fromOffset(12, 12),
						Parent = headBtn,
					})

					local body = new("Frame", {
						BackgroundTransparency = 1,
						AutomaticSize = Enum.AutomaticSize.Y,
						Position = UDim2.fromOffset(0, 32),
						Size = UDim2.new(1, 0, 0, 0),
						Parent = wrap,
					}, { list(nil, 0), pad(0, 6, 8, 6) })

					local open = false
					local searchQuery = ""

					local searchWrap = new("Frame", {
						BackgroundColor3 = "ground",
						BorderSizePixel = 0,
						LayoutOrder = -1,
						Size = UDim2.new(1, 0, 0, 26),
						Parent = body,
					}, { corner(8), stroke("line", 1, 0), pad(0, 8, 0, 8) })
					local searchBox = new("TextBox", {
						BackgroundTransparency = 1,
						FontFace = font(W.med),
						PlaceholderText = "Search...",
						PlaceholderColor3 = "dim2",
						Text = "",
						TextColor3 = "ink2",
						TextSize = 13,
						ClipsDescendants = true,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ClearTextOnFocus = false,
						Size = UDim2.new(1, 0, 1, 0),
						Parent = searchWrap,
					})

					local function applyFilter()
						local q = searchQuery:lower()
						for name, o in pairs(OptionObjs) do
							o.btn.Visible = (q == "") or (tostring(name):lower():find(q, 1, true) ~= nil)
						end
					end

					local function updateSearchVis()
						local n = 0
						for _ in pairs(OptionObjs) do n = n + 1 end
						searchWrap.Visible = (cfg.Search ~= false) and (n > 6)
						if not searchWrap.Visible and searchQuery ~= "" then
							searchQuery = ""; searchBox.Text = ""; applyFilter()
						end
					end

					searchBox:GetPropertyChangedSignal("Text"):Connect(function()
						searchQuery = searchBox.Text or ""
						applyFilter()
					end)
					-- body.AbsoluteSize is post-UIScale; wrap.Size offsets are local (pre-scale),
					-- so on scaled screens (mobile) convert back to local units or the wrap
					-- ends up too short and clips the option list.
					local function bodyLocalH()
						local s = baseScale.Scale
						if s <= 0 then s = 1 end
						return body.AbsoluteSize.Y / s
					end
					body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
						if open then wrap.Size = UDim2.new(1, 0, 0, 32 + bodyLocalH()) end
					end)

					index(wrap, "Dropdown", function() return cfg.Name end)

					local function refreshHead()
						if #Selected > 0 then
							headLbl.Text = cfg.Name .. " : " .. table.concat(Selected, ", ")
						else
							headLbl.Text = cfg.Name .. "..."
						end
					end

					local function setOpt(name, on)
						local o = OptionObjs[name]
						if not o then return end
						if on then
							if cfg.Multi then
								if not table.find(Selected, name) then table.insert(Selected, name) end
							else
								for n2, o2 in pairs(OptionObjs) do
									if n2 ~= name then
										o2.dot.Text = "◦"; paint(o2.dot, "TextColor3", "dim2")
										paint(o2.lbl, "TextColor3", "label")
									end
								end
								Selected = { name }
							end
							o.dot.Text = "•"; paint(o.dot, "TextColor3", "accent")
							paint(o.lbl, "TextColor3", "ink")
							D.Value = cfg.Multi and Selected or name
						else
							if cfg.Multi then
								local idx = table.find(Selected, name)
								if idx then table.remove(Selected, idx) end
							else
								Selected = {}
							end
							o.dot.Text = "◦"; paint(o.dot, "TextColor3", "dim2")
							paint(o.lbl, "TextColor3", "label")
							D.Value = cfg.Multi and Selected or nil
						end
						refreshHead()
					end

					local function addOption(i, v)
						local opt = new("TextButton", {
							BackgroundTransparency = 1,
							AutoButtonColor = false,
							Text = "",
							LayoutOrder = i,
							Size = UDim2.new(1, 0, 0, 26),
							Parent = body,
						}, { pad(0, 6, 0, 6) })
						local dot = new("TextLabel", {
							BackgroundTransparency = 1,
							FontFace = font(W.bold),
							Text = "◦",
							TextColor3 = "dim2",
							TextSize = 14,
							TextXAlignment = Enum.TextXAlignment.Left,
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.fromScale(0, 0.5),
							Size = UDim2.fromOffset(14, 26),
							Parent = opt,
						})
						local lbl = new("TextLabel", {
							BackgroundTransparency = 1,
							FontFace = font(W.med),
							Text = v,
							TextColor3 = "label",
							TextSize = 13,
							TextXAlignment = Enum.TextXAlignment.Left,
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.new(0, 18, 0.5, 0),
							Size = UDim2.new(1, -18, 1, 0),
							Parent = opt,
						})
						OptionObjs[v] = { btn = opt, dot = dot, lbl = lbl, Index = i }
						opt.MouseButton1Click:Connect(function()
							local on = not (table.find(Selected, v) and true or false)
							if cfg.Required and not on and #Selected <= 1 then return end
							setOpt(v, on)
							task.spawn(function()
								if cfg.Multi then
									local ret = {}
									for _, s in ipairs(Selected) do ret[s] = true end
									if cfg.Callback then cfg.Callback(ret) end
								elseif cfg.Callback then
									cfg.Callback(Selected[1])
								end
							end)
						end)
						-- apply default
						if cfg.Default then
							if cfg.Multi and type(cfg.Default) == "table" then
								if table.find(cfg.Default, v) then setOpt(v, true) end
							elseif cfg.Default == i or cfg.Default == v then
								setOpt(v, true)
							end
						end
					end

					if cfg.Options then
						for i, v in ipairs(cfg.Options) do addOption(i, v) end
					end
					updateSearchVis()
					applyFilter()
					refreshHead()

					headBtn.MouseButton1Click:Connect(function()
						open = not open
						local h = open and (32 + bodyLocalH()) or 32
						tween(wrap, TQ, { Size = UDim2.new(1, 0, 0, h) }):Play()
						tween(arrow, TQ, { Rotation = open and 180 or 0 }):Play()
					end)

					function D:UpdateSelection(sel, silent)
						for n in pairs(OptionObjs) do setOpt(n, false) end
						local picks = {}
						if type(sel) == "table" then
							for n in pairs(OptionObjs) do
								if table.find(sel, n) then setOpt(n, true); table.insert(picks, n) end
							end
						else
							for n, o in pairs(OptionObjs) do
								if n == sel or o.Index == sel then setOpt(n, true); table.insert(picks, n) end
							end
						end
						if not silent and cfg.Callback then
							if cfg.Multi then
								local ret = {}; for _, p in ipairs(picks) do ret[p] = true end
								cfg.Callback(ret)
							else
								cfg.Callback(picks[1])
							end
						end
					end
					function D:ClearOptions()
						for _, o in pairs(OptionObjs) do o.btn:Destroy() end
						OptionObjs = {}; Selected = {}; D.Value = nil; refreshHead()
						updateSearchVis()
					end
					function D:InsertOptions(opts)
						cfg.Options = opts
						for i, v in ipairs(opts) do addOption(i, v) end
						updateSearchVis(); applyFilter()
					end
					function D:GetOptions()
						local out = {}
						for n in pairs(OptionObjs) do out[n] = table.find(Selected, n) and true or false end
						return out
					end
					function D:SetVisibility(s) wrap.Visible = s end
					register(Flag or cfg.Flag, D)
					return D
				end

				--// Colorpicker -------------------------------------
				function Section:Colorpicker(cfg, Flag)
					local CP = { Settings = cfg, Class = "Colorpicker" }
					local isAlpha = cfg.Alpha ~= nil
					CP.Color = cfg.Default or Color3.fromRGB(255, 255, 255)
					CP.Alpha = isAlpha and cfg.Alpha or 0

					local row = baseRow(30)
					nameLabel(row, cfg.Name, 40)
					local swatch = new("TextButton", {
						BackgroundColor3 = CP.Color,
						BackgroundTransparency = CP.Alpha,
						AutoButtonColor = false,
						BorderSizePixel = 0,
						Text = "",
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.fromOffset(26, 20),
						Parent = row,
					}, { corner(8), stroke("line2", 1, 0) })

					-- modal
					local modal = new("TextButton", {
						Text = "",
						AutoButtonColor = false,
						BackgroundColor3 = "scrim",
						BackgroundTransparency = 0.5,
						BorderSizePixel = 0,
						Size = UDim2.fromScale(1, 1),
						Visible = false,
						ZIndex = 40,
						Parent = base,
					}, { corner(14) })
					local pnl = new("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(300, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						BackgroundColor3 = "panel",
						BorderSizePixel = 0,
						ZIndex = 41,
						Parent = modal,
					}, {
						corner(12), stroke("line2", 1, 0),
						pad(16, 16, 16, 16),
						list(nil, 12, Enum.HorizontalAlignment.Center),
					})
					new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.bold),
						Text = string.upper(cfg.Name),
						TextColor3 = "dim",
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						Size = UDim2.new(1, 0, 0, 14),
						ZIndex = 41,
						Parent = pnl,
					})

					-- Drawn entirely with gradients, so there is no image that can fail to load.
					-- square: left/right = saturation, up/down = brightness
					local square = new("TextButton", {
						Name = "SatValSquare",
						Text = "",
						AutoButtonColor = false,
						BackgroundColor3 = Color3.fromRGB(255, 0, 0),
						BorderSizePixel = 0,
						LayoutOrder = 1,
						Size = UDim2.new(1, 0, 0, 130),
						ZIndex = 41,
						Parent = pnl,
					}, { corner(6) })
					local function shade(color, rotation, from, to, z)
						new("Frame", {
							BackgroundColor3 = color,
							BorderSizePixel = 0,
							Size = UDim2.fromScale(1, 1),
							ZIndex = z,
							Parent = square,
						}, {
							corner(6),
							new("UIGradient", {
								Rotation = rotation,
								Transparency = NumberSequence.new(from, to),
							}),
						})
					end
					shade(Color3.fromRGB(255, 255, 255), 0, 0, 1, 1)
					shade(Color3.fromRGB(0, 0, 0), 90, 1, 0, 2)
					local target = new("Frame", {
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Size = UDim2.fromOffset(12, 12),
						ZIndex = 3,
						Parent = square,
					}, { corner(6), stroke(Color3.fromRGB(255, 255, 255), 2, 0) })

					local hueBar = new("TextButton", {
						Name = "HueBar",
						Text = "",
						AutoButtonColor = false,
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						BorderSizePixel = 0,
						LayoutOrder = 2,
						Size = UDim2.new(1, 0, 0, 14),
						ZIndex = 41,
						Parent = pnl,
					}, { corner(4) })
					local stops = {}
					for i = 0, 6 do
						table.insert(stops, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1)))
					end
					new("UIGradient", { Color = ColorSequence.new(stops), Parent = hueBar })
					local hueKnob = new("Frame", {
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0, 0.5),
						Size = UDim2.fromOffset(6, 20),
						ZIndex = 42,
						Parent = hueBar,
					}, { corner(3), stroke("scrim", 1, 0.3) })

					-- RGB / Hex inputs
					local inputs = new("Frame", {
						BackgroundTransparency = 1,
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 3,
						Size = UDim2.new(1, 0, 0, 0),
						ZIndex = 41,
						Parent = pnl,
					}, { list(nil, 6) })

					local function makeField(labelText, order)
						local f = new("Frame", {
							BackgroundTransparency = 1,
							Size = UDim2.new(1, 0, 0, 24),
							LayoutOrder = order,
							ZIndex = 41,
							Parent = inputs,
						})
						new("TextLabel", {
							BackgroundTransparency = 1,
							FontFace = font(W.med),
							Text = labelText,
							TextColor3 = "label",
							TextSize = 13,
							TextXAlignment = Enum.TextXAlignment.Left,
							Size = UDim2.new(0.5, 0, 1, 0),
							ZIndex = 41,
							Parent = f,
						})
						local tb = new("TextBox", {
							BackgroundColor3 = "raise",
							BorderSizePixel = 0,
							FontFace = font(W.med),
							Text = "",
							TextColor3 = "ink",
							TextSize = 12,
							ClearTextOnFocus = false,
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.fromScale(1, 0.5),
							Size = UDim2.fromOffset(120, 22),
							ZIndex = 41,
							Parent = f,
						}, { corner(4), stroke("line", 1, 0), pad(0, 8, 0, 8) })
						return tb
					end
					local fR = makeField("Red", 1)
					local fG = makeField("Green", 2)
					local fB = makeField("Blue", 3)
					local fA = isAlpha and makeField("Alpha", 4)
					local fHex = makeField("Hex", 5)

					local actions = new("Frame", {
						BackgroundTransparency = 1,
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 4,
						Size = UDim2.new(1, 0, 0, 0),
						ZIndex = 41,
						Parent = pnl,
					}, { list(Enum.FillDirection.Horizontal, 8) })
					local function actBtn(txt, order)
						local b = new("TextButton", {
							BackgroundColor3 = "raise",
							AutoButtonColor = false,
							BorderSizePixel = 0,
							FontFace = font(W.semi),
							Text = txt,
							TextColor3 = "ink2",
							TextSize = 13,
							LayoutOrder = order,
							Size = UDim2.new(0.5, -4, 0, 30),
							ZIndex = 41,
							Parent = actions,
						}, { corner(8), stroke("line", 1, 0) })
						b.MouseEnter:Connect(function() tween(b, T, { BackgroundColor3 = "hover" }):Play() end)
						b.MouseLeave:Connect(function() tween(b, T, { BackgroundColor3 = "raise" }):Play() end)
						return b
					end
					local confirm = actBtn("Confirm", 1)
					local cancel = actBtn("Cancel", 2)

					-- color math
					local hue, sat, val = 0, 0, 1
					local squareDown, hueDown = false, false
					local lastPointer = Vector2.new()
					local function isPress(i)
						return i.UserInputType == Enum.UserInputType.MouseButton1
							or i.UserInputType == Enum.UserInputType.Touch
					end

					local function pushInputs()
						local c = Color3.fromHSV(hue, sat, val)
						fR.Text = tostring(math.floor(c.R * 255 + 0.5))
						fG.Text = tostring(math.floor(c.G * 255 + 0.5))
						fB.Text = tostring(math.floor(c.B * 255 + 0.5))
						fHex.Text = string.format("#%02X%02X%02X",
							math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
						square.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
					end
					local function syncAll()
						pushInputs()
						target.Position = UDim2.fromScale(sat, 1 - val)
						hueKnob.Position = UDim2.fromScale(hue, 0.5)
					end

					local function fraction(p, start, size)
						return size > 0 and math.clamp((p - start) / size, 0, 1) or 0
					end
					local function updateSquare(x, y)
						sat = fraction(x, square.AbsolutePosition.X, square.AbsoluteSize.X)
						val = 1 - fraction(y, square.AbsolutePosition.Y, square.AbsoluteSize.Y)
						syncAll()
					end
					local function updateHue(x)
						hue = fraction(x, hueBar.AbsolutePosition.X, hueBar.AbsoluteSize.X)
						syncAll()
					end

					square.InputBegan:Connect(function(i)
						if isPress(i) then
							squareDown = true; updateSquare(i.Position.X, i.Position.Y)
						end
					end)
					hueBar.InputBegan:Connect(function(i)
						if isPress(i) then
							hueDown = true; updateHue(i.Position.X)
						end
					end)
					connect(UserInputService.InputEnded, function(i)
						if isPress(i) then squareDown, hueDown = false, false end
					end)
					connect(UserInputService.InputChanged, function(i)
						if i.UserInputType == Enum.UserInputType.MouseMovement
							or i.UserInputType == Enum.UserInputType.Touch then
							lastPointer = Vector2.new(i.Position.X, i.Position.Y)
							if squareDown then updateSquare(lastPointer.X, lastPointer.Y)
							elseif hueDown then updateHue(lastPointer.X) end
						end
					end)

					local function fromRGBFields()
						local r = math.clamp(tonumber(fR.Text) or 0, 0, 255)
						local g = math.clamp(tonumber(fG.Text) or 0, 0, 255)
						local b = math.clamp(tonumber(fB.Text) or 0, 0, 255)
						hue, sat, val = Color3.fromRGB(r, g, b):ToHSV()
						syncAll()
					end
					local function fromHexField()
						local hx = fHex.Text:gsub("#", "")
						if #hx == 6 then
							local r = tonumber(hx:sub(1, 2), 16) or 0
							local g = tonumber(hx:sub(3, 4), 16) or 0
							local b = tonumber(hx:sub(5, 6), 16) or 0
							hue, sat, val = Color3.fromRGB(r, g, b):ToHSV()
							syncAll()
						end
					end
					fR.FocusLost:Connect(fromRGBFields)
					fG.FocusLost:Connect(fromRGBFields)
					fB.FocusLost:Connect(fromRGBFields)
					fHex.FocusLost:Connect(fromHexField)

					local function loadFromSettings()
						hue, sat, val = CP.Color:ToHSV()
						if fA then fA.Text = tostring(CP.Alpha) end
						syncAll()
					end
					loadFromSettings()

					local pnlScale = new("UIScale", { Parent = pnl })
					local function openModal()
						pnlScale.Scale = 0.85
						tween(pnlScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{ Scale = 1 }):Play()
						modal.Visible = true
						loadFromSettings()
					end
					swatch.MouseButton1Click:Connect(openModal)
					cancel.MouseButton1Click:Connect(function() modal.Visible = false end)
					confirm.MouseButton1Click:Connect(function()
						modal.Visible = false
						CP.Color = Color3.fromHSV(hue, sat, val)
						CP.Alpha = fA and (math.clamp(tonumber(fA.Text) or 0, 0, 1)) or 0
						swatch.BackgroundColor3 = CP.Color
						swatch.BackgroundTransparency = CP.Alpha
						if cfg.Callback then
							task.spawn(cfg.Callback, CP.Color, isAlpha and CP.Alpha)
						end
					end)

					index(row, "Color", function() return cfg.Name end)

					function CP:SetColor(c3, silent)
						CP.Color = c3
						swatch.BackgroundColor3 = c3
						hue, sat, val = c3:ToHSV()
						syncAll()
						if not silent and cfg.Callback then task.spawn(cfg.Callback, CP.Color, isAlpha and CP.Alpha) end
					end
					function CP:SetAlpha(a)
						CP.Alpha = a
						swatch.BackgroundTransparency = a
					end
					function CP:SetVisibility(s) row.Visible = s end
					register(Flag or cfg.Flag, CP)
					return CP
				end

				--// Header / Label / SubLabel / Paragraph -----------
				function Section:Header(cfg, Flag)
					local H = { Settings = cfg }
					local lbl = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.bold),
						Text = string.upper(cfg.Text or cfg.Name or ""),
						TextColor3 = "ink2",
						TextSize = 13,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutomaticSize = Enum.AutomaticSize.Y,
						Size = UDim2.new(1, 0, 0, 16),
						Parent = card,
					})
					index(lbl, "Header", function() return lbl.Text end)
					function H:UpdateName(n) lbl.Text = string.upper(n) end
					function H:SetVisibility(s) lbl.Visible = s end
					register(Flag or cfg.Flag, H)
					return H
				end
				function Section:Label(cfg, Flag)
					local L = { Settings = cfg }
					local lbl = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.reg),
						RichText = true,
						Text = cfg.Text or cfg.Name or "",
						TextColor3 = "label",
						TextSize = 13,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutomaticSize = Enum.AutomaticSize.Y,
						Size = UDim2.new(1, 0, 0, 14),
						Parent = card,
					})
					index(lbl, "Label", function() return lbl.Text end)
					function L:UpdateName(n) lbl.Text = n end
					function L:SetVisibility(s) lbl.Visible = s end
					register(Flag or cfg.Flag, L)
					return L
				end
				function Section:SubLabel(cfg, Flag)
					local L = { Settings = cfg }
					local lbl = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.reg),
						RichText = true,
						Text = cfg.Text or cfg.Name or "",
						TextColor3 = "dim",
						TextSize = 12,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutomaticSize = Enum.AutomaticSize.Y,
						Size = UDim2.new(1, 0, 0, 13),
						Parent = card,
					})
					function L:UpdateName(n) lbl.Text = n end
					function L:SetVisibility(s) lbl.Visible = s end
					register(Flag or cfg.Flag, L)
					return L
				end
				function Section:Paragraph(cfg, Flag)
					local P = { Settings = cfg }
					local collapsible = cfg.Collapsible == true
					local open = (not collapsible) or (cfg.DefaultOpen == true)
					local rawHeader = cfg.Header or ""
					local box = new("Frame", {
						BackgroundTransparency = 1,
						AutomaticSize = Enum.AutomaticSize.Y,
						Size = UDim2.new(1, 0, 0, 0),
						Parent = card,
					}, { list(nil, 5) })
					local hdrProps = {
						BackgroundTransparency = 1,
						FontFace = font(W.semi),
						Text = rawHeader,
						TextColor3 = "ink2",
						TextSize = 13,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutomaticSize = Enum.AutomaticSize.Y,
						Size = UDim2.new(1, 0, 0, 14),
						Parent = box,
					}
					if collapsible then hdrProps.AutoButtonColor = false end
					local hdr = new(collapsible and "TextButton" or "TextLabel", hdrProps)
					local bdy = new("TextLabel", {
						BackgroundTransparency = 1,
						FontFace = font(W.reg),
						RichText = cfg.BodyRichText == true,
						Text = cfg.Body or "",
						TextColor3 = "dim",
						TextSize = 12,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 1,
						Size = UDim2.new(1, 0, 0, 12),
						Parent = box,
					})
					local function refresh()
						hdr.Text = (collapsible and (open and "- " or "+ ") or "") .. rawHeader
						if collapsible then bdy.Visible = open end
					end
					if collapsible then
						hdr.MouseButton1Click:Connect(function() open = not open; refresh() end)
					end
					refresh()
					index(box, "Info", function() return rawHeader end)
					function P:UpdateHeader(n) rawHeader = n; refresh() end
					function P:UpdateBody(n) bdy.Text = n end
					function P:SetVisibility(s) box.Visible = s end
					function P:SetOpen(s) if collapsible then open = s; refresh() end end
					register(Flag or cfg.Flag, P)
					return P
				end
				function Section:Image(cfg)
					local holder = new("ImageLabel", {
						BackgroundTransparency = 1,
						Image = "",
						ScaleType = Enum.ScaleType.Fit,
						Size = UDim2.new(1, 0, 0, cfg.Height or 110),
						Parent = card,
					})
					task.spawn(function() holder.Image = resolveImage(cfg.Image) end)
					local Im = {}
					function Im:SetVisibility(v) holder.Visible = v end
					return Im
				end
				-- read-only link box with a copy button (Roblox cannot open web pages)
				function Section:Link(cfg)
					local url = cfg.Url or ""
					local box = new("TextBox", {
						BackgroundColor3 = "raise",
						BorderSizePixel = 0,
						FontFace = font(W.med),
						Text = url,
						TextColor3 = "accentText",
						TextSize = 12,
						TextEditable = false,
						ClearTextOnFocus = false,
						ClipsDescendants = true,
						Size = UDim2.new(1, 0, 0, 30),
						Parent = card,
					}, { corner(8), stroke("line", 1, 0), pad(0, 8, 0, 8) })
					local copy = Section:Button({
						Name = cfg.Name or "Copy Link",
						Callback = function()
							local setter = setclipboard or toclipboard
							local ok = setter ~= nil and pcall(setter, url)
							Window:Notify({
								Title = ok and "Copied" or "Copy manually",
								Description = ok and "Link copied. Paste it in your browser."
									or "Select the link in the box and copy it.",
							})
						end,
					})
					index(box, "Link", function() return cfg.Name or "Copy Link" end)
					local Lk = {}
					function Lk:SetVisibility(v) box.Visible = v; copy:SetVisibility(v) end
					return Lk
				end
				function Section:Divider()
					local Dv = {}
					local d = new("Frame", {
						BackgroundColor3 = "line",
						BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, 1),
						Parent = card,
					})
					function Dv:Remove() d:Destroy() end
					function Dv:SetVisibility(s) d.Visible = s end
					return Dv
				end
				function Section:Spacer(px)
					local Sp = {}
					local s = new("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, px or 4),
						Parent = card,
					})
					function Sp:Remove() s:Destroy() end
					function Sp:SetVisibility(v) s.Visible = v end
					return Sp
				end

				return Section
			end

			--// Tab select -----------------------------------------
			local function selectThis()
				if currentTabInstance then currentTabInstance.Parent = nil end
				for btn, info in pairs(tabs) do
					local on = (btn == switcher)
					tween(btn, T, { BackgroundTransparency = on and 0.82 or 1 }):Play()
					tween(info.stroke, T, { Transparency = on and 0.45 or 1 }):Play()
					info.setIcon(on and "accentText" or "label")
					tween(info.name, T, { TextColor3 = on and "ink" or "label" }):Play()
				end
				tabContent.Parent = viewport
				tabContent.Visible = true
				currentTabInstance = tabContent
				columns.Position = UDim2.new(0.5, 0, 0, 18)
				tween(columns, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ Position = UDim2.fromScale(0.5, 0) }):Play()
				currentTabLabel.Text = tset.Name or ""
			end
			switcher.MouseButton1Click:Connect(selectThis)
			switcher.MouseEnter:Connect(function()
				if switcher.BackgroundTransparency > 0 then
					tween(swName, T, { TextColor3 = "ink2" }):Play()
				end
			end)
			switcher.MouseLeave:Connect(function()
				if switcher.BackgroundTransparency > 0 then
					tween(swName, T, { TextColor3 = "label" }):Play()
				end
			end)

			tabs[switcher] = { content = tabContent, stroke = swStroke, setIcon = setIcon, name = swName }
			function Tab:Select() selectThis() end

			--// Theme section (drop-in) ----------------------------
			-- Controls here have no flags: the theme is saved as one block.
			function Tab:InsertThemeSection(side)
				local ts = Tab:Section({ Name = "Appearance", Side = side or "Left" })
				if not isStudio then SENZY:LoadTheme() end

				local names = table.clone(SENZY.PresetOrder)
				local preset = ts:Dropdown({
					Name = "Theme", Required = true, Options = names,
					Default = table.find(names, SENZY.ThemeName),
					Callback = function(v) if v then SENZY:SetTheme(v) end end,
				})
				local pickers = {}
				for _, item in ipairs({
					{ "Accent", "Accent color" },
					{ "Accent2", "Gradient color" },
					{ "Background", "Background color" },
					{ "Text", "Text color" },
				}) do
					local key = item[1]
					pickers[key] = ts:Colorpicker({
						Name = item[2], Default = SENZY.Theme[key],
						Callback = function(c) SENZY:SetTheme({ [key] = c }) end,
					})
				end

				local hideName = ts:Toggle({
					Name = "Hide my name",
					Default = not Window:GetUserInfoState(),
					Callback = function(hidden) Window:SetUserInfoState(not hidden) end,
				})
				table.insert(userListeners, function(shown)
					if hideName:GetState() == shown then hideName:UpdateState(not shown, true) end
				end)

				ts:Divider()
				local imageBox = ts:Input({
					Name = "Image", Placeholder = "asset id / URL",
					Default = SENZY.Background.Image,
					Callback = function(v)
						if v ~= SENZY.Background.Image then SENZY:SetBackground(v) end
					end,
				})
				local fade = ts:Slider({
					Name = "Image transparency", Minimum = 0, Maximum = 100, Suffix = "%",
					Default = SENZY.Background.Transparency * 100,
					Callback = function(v) SENZY:SetBackground(nil, v / 100) end,
				})
				local see = ts:Slider({
					Name = "Panel transparency", Minimum = 0, Maximum = 90, Suffix = "%",
					Default = SENZY.Background.Glass * 100,
					Callback = function(v) SENZY:SetBackground(nil, nil, v / 100) end,
				})
				ts:Button({ Name = "Remove Image", Callback = function() SENZY:SetBackground("") end })

				ts:Divider()
				ts:Button({ Name = "Save Theme", Callback = function()
					local ok, err = SENZY:SaveTheme()
					Window:Notify({ Title = "Theme", Description = ok and "Theme saved." or tostring(err) })
				end })
				ts:Button({ Name = "Reset Theme", Callback = function()
					SENZY:SetTheme("Senzy")
					SENZY:SetBackground("", 0.55, 0.3)
				end })

				table.insert(themeSync, function()
					preset:UpdateSelection(SENZY.ThemeName, true)
					for key, picker in pairs(pickers) do picker:SetColor(SENZY.Theme[key], true) end
					imageBox:UpdateText(SENZY.Background.Image, true)
					fade:UpdateValue(SENZY.Background.Transparency * 100, true)
					see:UpdateValue(SENZY.Background.Glass * 100, true)
				end)
				return ts
			end

			--// Config section (drop-in) ---------------------------
			function Tab:InsertConfigSection(side)
				local cs = Tab:Section({ Name = "Configuration", Side = side or "Left" })
				if isStudio then
					cs:Label({ Text = "Config system unavailable (isStudio)." })
					return
				end
				local inputPath
				cs:Input({
					Name = "Config Name", Placeholder = "name", AcceptedCharacters = "All",
					Callback = function(v) inputPath = v end,
				})
				local sel = cs:Dropdown({
					Name = "Select Config", Multi = false, Required = false,
					Options = SENZY:RefreshConfigList(),
					Callback = function() end,
				})
				cs:Button({ Name = "Create", Callback = function()
					if not inputPath or inputPath:gsub(" ", "") == "" then
						Window:Notify({ Title = "Config", Description = "Name cannot be empty." }); return
					end
					local ok, err = SENZY:SaveConfig(inputPath)
					Window:Notify({ Title = "Config", Description = ok and ("Created " .. inputPath) or tostring(err) })
					sel:ClearOptions(); sel:InsertOptions(SENZY:RefreshConfigList())
				end })
				cs:Button({ Name = "Load", Callback = function()
					local ok, err = SENZY:LoadConfig(sel.Value)
					Window:Notify({ Title = "Config", Description = ok and ("Loaded " .. tostring(sel.Value)) or tostring(err) })
				end })
				cs:Button({ Name = "Overwrite", Callback = function()
					local ok, err = SENZY:SaveConfig(sel.Value)
					Window:Notify({ Title = "Config", Description = ok and ("Overwrote " .. tostring(sel.Value)) or tostring(err) })
				end })
				cs:Button({ Name = "Refresh List", Callback = function()
					sel:ClearOptions(); sel:InsertOptions(SENZY:RefreshConfigList())
				end })
				local autoLbl
				cs:Button({ Name = "Set Autoload", Callback = function()
					if not sel.Value then return end
					writefile(SENZY.Folder .. "/settings/autoload.txt", sel.Value)
					autoLbl:UpdateName("Autoload: " .. sel.Value)
					Window:Notify({ Title = "Config", Description = "Autoload set to " .. sel.Value })
				end })
				autoLbl = cs:Label({ Text = "Autoload: None" })
				if isfile and isfile(SENZY.Folder .. "/settings/autoload.txt") then
					autoLbl:UpdateName("Autoload: " .. readfile(SENZY.Folder .. "/settings/autoload.txt"))
				end
			end

			return Tab
		end

		return Group
	end

	--  NOTIFY
	-- Window:Tab("Main") without having to make a TabGroup first
	local defaultGroup
	function Window:Tab(tset)
		defaultGroup = defaultGroup or Window:TabGroup()
		return defaultGroup:Tab(tset)
	end

	function Window:Notify(cfg)
		cfg = cfg or {}
		local N = {}
		-- cfg.Image replaces the logo; cfg.Image = false shows text only
		local image = cfg.Image
		if image == nil then image = Settings.Logo or SENZY.Brand.Logo end
		local textX = image and 52 or 0
		local card = new("Frame", {
			Name = "Notification",
			BackgroundColor3 = "panel",
			BackgroundTransparency = 0.04,
			BorderSizePixel = 0,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromOffset(cfg.SizeX or 300, 0),
			Parent = notifications,
		}, {
			corner(14), stroke("line2", 1, 0),
			pad(12, 14, 12, 12),
		})
		if image then
			local logo = new("ImageLabel", {
				Name = "Logo",
				BackgroundColor3 = "raise",
				BorderSizePixel = 0,
				ScaleType = Enum.ScaleType.Fit,
				Image = "",
				Size = UDim2.fromOffset(40, 40),
				Parent = card,
			}, { corner(10), stroke("line", 1, 0) })
			task.spawn(function() logo.Image = resolveImage(image) end)
		end
		local body = new("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(textX, 0),
			Size = UDim2.new(1, -textX, 0, 0),
			Parent = card,
		}, { list(nil, 3) })
		local scale = new("UIScale", { Scale = 0, Parent = card })

		local titleLabelN = new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.semi),
			Text = cfg.Title or "SENZY",
			TextColor3 = "ink",
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 14),
			Parent = body,
		})
		new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.reg),
			Text = cfg.Description or "",
			TextColor3 = "dim",
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 12),
			Parent = body,
		})

		local life = cfg.Lifetime or 3
		if life > 0 then
			local track = new("Frame", {
				BackgroundTransparency = 1,
				LayoutOrder = 5,
				Size = UDim2.new(1, 0, 0, 6),
				Parent = body,
			})
			local bar = new("Frame", {
				BackgroundColor3 = "white",
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 2),
				Parent = track,
			}, { corner(1), accentGradient(0) })
			tween(bar, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
		end

		local alive = true
		local function dismiss()
			if not alive then return end
			alive = false
			local tw = tween(scale, TQ, { Scale = 0 })
			tw:Play(); tw.Completed:Wait()
			card:Destroy()
		end

		tween(scale, TQ, { Scale = 1 }):Play()
		task.spawn(function()
			if life > 0 then
				task.wait(life)
				dismiss()
			end
		end)

		function N:Cancel() dismiss() end
		function N:UpdateTitle(t) titleLabelN.Text = t end
		return N
	end

	
	--  DIALOG
	function Window:Dialog(cfg)
		cfg = cfg or {}
		local Dg = {}
		-- CanvasGroup so the whole dialog (scrim + panel) fades as one, in sync
		-- with the panel scale, for a smooth open/close instead of a hard pop.
		local canvas = new("CanvasGroup", {
			Name = "Dialog",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			GroupTransparency = 1,
			ZIndex = 50,
			Parent = base,
		}, { corner(12) })
		local scrim = new("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = "scrim",
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			Parent = canvas,
		}, { corner(12) })
		local pnl = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(300, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = "panel",
			BorderSizePixel = 0,
			ZIndex = 51,
			Parent = canvas,
		}, {
			corner(12), stroke("line2", 1, 0),
			pad(18, 18, 18, 18), list(nil, 10),
		})

		new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.bold),
			Text = cfg.Title or "SENZY",
			TextColor3 = "ink",
			TextSize = 15,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 18),
			ZIndex = 51,
			Parent = pnl,
		})
		new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.reg),
			Text = cfg.Description or "",
			TextColor3 = "dim",
			TextSize = 13,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 14),
			ZIndex = 51,
			Parent = pnl,
		})
		local btnHost = new("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 0),
			ZIndex = 51,
			Parent = pnl,
		}, { list(nil, 8) })

		local DINFO = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local closing = false
		local function close()
			if closing then return end
			closing = true
			local tw = tween(canvas, DINFO, { GroupTransparency = 1 })
			tw:Play(); tw.Completed:Wait()
			canvas:Destroy()
		end

		for i, b in ipairs(cfg.Buttons or {}) do
			local btn = new("TextButton", {
				BackgroundColor3 = "raise",
				AutoButtonColor = false,
				BorderSizePixel = 0,
				FontFace = font(W.semi),
				Text = b.Name,
				TextColor3 = "ink2",
				TextSize = 13,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 34),
				ZIndex = 51,
				Parent = btnHost,
			}, { corner(6), stroke("line", 1, 0) })
			btn.MouseEnter:Connect(function()
				tween(btn, T, { BackgroundColor3 = "hover", TextColor3 = "ink" }):Play()
			end)
			btn.MouseLeave:Connect(function()
				tween(btn, T, { BackgroundColor3 = "raise", TextColor3 = "ink2" }):Play()
			end)
			btn.MouseButton1Click:Connect(function()
				if b.Callback then task.spawn(b.Callback) end
				close()
			end)
		end

		-- Build finished. Let AutomaticSize settle for a frame so nothing shifts,
		-- then fade the fully-formed dialog in place (no scale -> text never moves).
		task.wait()
		canvas.GroupTransparency = 1
		tween(canvas, DINFO, { GroupTransparency = 0 }):Play()

		function Dg:Cancel() close() end
		return Dg
	end

	--  WINDOW STATE / CONTROLS
	function Window:UpdateTitle(t) titleLabel.Text = t end
	function Window:UpdateSubtitle(t) subtitleLabel.Text = t end
	function Window:SetState(s)
		windowState = s
		showWindow(s)
	end
	function Window:GetState() return windowState end
	function Window:SetSize(sz) base.Size = sz end
	function Window:GetSize() return base.Size end
	function Window:SetScale(s) userScale = s or 1; applyScale() end
	function Window:GetScale() return userScale end
	function Window:SetNotificationsState(s) notifications.Visible = s end
	function Window:GetNotificationsState() return notifications.Visible end

	-- Eye button on the user card hides the avatar and both names. The choice is
	-- remembered between runs when the environment can write files.
	local showUser = Settings.ShowUserInfo ~= false
	local function prefFile() return SENZY.Folder .. "/hide_user.txt" end
	pcall(function()
		if not isStudio and isfile and readfile and isfile(prefFile()) then
			showUser = readfile(prefFile()) ~= "1"
		end
	end)

	local eyeBtn = new("TextButton", {
		Name = "HideName",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = "raise",
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 2),
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 3,
		Parent = userInfo,
	}, { corner(8), stroke("line2", 1, 0) })
	local eyeIcon, setEyeColor = makeIcon("eye", eyeBtn)
	eyeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	eyeIcon.Position = UDim2.fromScale(0.5, 0.5)
	eyeIcon.ZIndex = 4
	eyeBtn.MouseEnter:Connect(function() tween(eyeBtn, T, { BackgroundColor3 = "hover" }):Play() end)
	eyeBtn.MouseLeave:Connect(function() tween(eyeBtn, T, { BackgroundColor3 = "raise" }):Play() end)
	local hiddenMark = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = font(W.bold),
		Text = "?",
		TextColor3 = "dim",
		TextSize = 15,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = headshot,
	})
	displayName.Size = UDim2.new(1, -76, 0, 13)
	username.Size = UDim2.new(1, -76, 0, 12)
	displayName.TextTruncate = Enum.TextTruncate.AtEnd
	username.TextTruncate = Enum.TextTruncate.AtEnd

	local function applyUser(state)
		showUser = state
		headshot.Image = (state and isReady and headshotImage) or ""
		hiddenMark.Visible = not state
		-- fixed-length mask, so the real name length is not revealed either
		displayName.Text = state and LocalPlayer.DisplayName or "Hidden"
		username.Text = state and ("@" .. LocalPlayer.Name) or "@********"
		eyeIcon.Image = state and SENZY.Icons.eye or SENZY.Icons["eye-off"]
		setEyeColor(state and "ink" or "accent2")
	end
	applyUser(showUser)

	function Window:SetUserInfoState(s)
		s = s and true or false
		if s == showUser then return end
		applyUser(s)
		pcall(function()
			if not isStudio and writefile and isfolder and makefolder then
				if not isfolder(SENZY.Folder) then makefolder(SENZY.Folder) end
				writefile(prefFile(), s and "0" or "1")
			end
		end)
		for _, fn in ipairs(userListeners) do fn(s) end
	end
	function Window:GetUserInfoState() return showUser end
	eyeBtn.MouseButton1Click:Connect(function() Window:SetUserInfoState(not showUser) end)

	-- acrylic no-ops kept for MacLib API compatibility
	function Window:SetAcrylicBlurState() end
	function Window:GetAcrylicBlurState() return false end

	local bgRequest, shownSource = 0, nil
	local function applyBackground()
		local bg = SENZY.Background
		bgImage.ImageTransparency = bg.Transparency
		local function applyGlass(on)
			for obj in pairs(glassSurfaces) do
				obj.BackgroundTransparency = on and bg.Glass or 0
			end
		end
		if bg.Image == shownSource then
			applyGlass(bgImage.Visible)
			return
		end
		shownSource = bg.Image
		bgRequest += 1
		local request = bgRequest
		local source = bg.Image
		if source:match("^%d+$") then source = "rbxassetid://" .. source end
		local resolved = resolveImage(source) -- may yield while downloading
		if request ~= bgRequest or unloaded then return end
		bgImage.Image = resolved
		bgImage.Visible = resolved ~= ""
		applyGlass(bgImage.Visible)
		if resolved == "" and source ~= "" then
			Window:Notify({ Title = "Background", Description = "Could not load that image." })
		end
	end
	local listenerKey = {}
	themeListeners[listenerKey] = applyBackground
	local syncKey = {}
	themeListeners[syncKey] = function()
		for _, fn in ipairs(themeSync) do fn() end
	end

	function Window:SetBackgroundImage(image, transparency)
		SENZY:SetBackground(image or "", transparency)
	end

	local onUnload
	function Window:Unload()
		if unloaded then return end
		if onUnload then pcall(onUnload) end
		unloaded = true
		themeListeners[listenerKey] = nil
		themeListeners[syncKey] = nil
		for _, c in ipairs(connections) do c:Disconnect() end
		table.clear(connections)
		for flag, obj in pairs(ownedFlags) do
			if SENZY.Options[flag] == obj then SENZY.Options[flag] = nil end
		end
		if base.Visible then
			tween(baseScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
			task.wait(0.2)
		end
		gui:Destroy()
	end
	function Window.onUnloaded(cb) onUnload = cb end

	-- Floating restore button, shown while the window is minimized. Uses the
	-- Settings.Logo image (rbxassetid:// or a raw http(s) URL) and falls back to
	-- an "S" glyph when no logo is given. Draggable; a real drag is not a click.
	local logoSrc = resolveImage(Settings.Logo or SENZY.Brand.Logo) or ""
	local restoreBtn = new("TextButton", {
		Name = "Restore",
		BackgroundColor3 = "panel",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Text = "",
		Position = Settings.LogoPosition or UDim2.fromOffset(24, 24),
		Size = UDim2.fromOffset(54, 54),
		Visible = false,
		ZIndex = 25,
		Parent = gui,
	}, { corner(12), stroke("line2", 1, 0) })
	if logoSrc ~= "" then
		new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = logoSrc,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -10, 1, -10),
			ZIndex = 25,
			Parent = restoreBtn,
		})
	else
		new("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = font(W.bold),
			Text = "S",
			TextColor3 = "ink",
			TextSize = 22,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 25,
			Parent = restoreBtn,
		})
	end
	restoreBtn.MouseEnter:Connect(function()
		tween(restoreBtn, T, { BackgroundColor3 = "raise" }):Play()
	end)
	restoreBtn.MouseLeave:Connect(function()
		tween(restoreBtn, T, { BackgroundColor3 = "panel" }):Play()
	end)

	local animToken = 0
	function showWindow(show)
		animToken += 1
		local token = animToken
		if show then
			if not base.Visible then baseScale.Scale = fitScale * 0.82 end
			base.Visible = true
			tween(baseScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = fitScale }):Play()
		else
			tween(baseScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = fitScale * 0.82 }):Play()
			task.delay(0.16, function()
				-- ignore if the window was reopened in the meantime
				if token == animToken and not unloaded then base.Visible = false end
			end)
		end
	end

	local MenuKeybind = Settings.Keybind or Enum.KeyCode.RightControl
	local function setMinimized(min)
		windowState = not min
		showWindow(not min)
		restoreBtn.Visible = min
		if min then
			local pop = restoreBtn:FindFirstChild("Pop") or new("UIScale", { Name = "Pop", Parent = restoreBtn })
			pop.Scale = 0
			tween(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	local introPlaying = false
	local function toggleMenu()
		if introPlaying then return end
		setMinimized(windowState) -- shown -> minimize; minimized -> restore
	end

	do
		local dragging, moved, dragStart, startPos
		restoreBtn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging, moved = true, false
				dragStart, startPos = input.Position, restoreBtn.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - dragStart
				if math.abs(d.X) + math.abs(d.Y) > 4 then moved = true end
				restoreBtn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		restoreBtn.MouseButton1Click:Connect(function()
			if moved then return end -- was a drag, not a click
			setMinimized(false)
		end)
	end

	function Window:SetKeybind(k) MenuKeybind = k end
	connect(UserInputService.InputEnded, function(inp, gpe)
		if gpe then return end
		if inp.KeyCode == MenuKeybind then toggleMenu() end
	end)
	minimize.MouseButton1Click:Connect(function() setMinimized(true) end)
	exit.MouseButton1Click:Connect(function()
		Window:Dialog({
			Title = Settings.Title or "SENZY",
			Description = "Close the menu? Unsaved configuration will be lost.",
			Buttons = {
				{ Name = "Confirm", Callback = function() Window:Unload() end },
				{ Name = "Cancel" },
			},
		})
	end)

	--  CONFIG SYSTEM
	local ClassParser = {
		Toggle = {
			Save = function(f, d) return { type = "Toggle", flag = f, state = d.State or false } end,
			Load = function(f, d) if SENZY.Options[f] and d.state ~= nil then SENZY.Options[f]:UpdateState(d.state) end end,
		},
		Slider = {
			Save = function(f, d) return { type = "Slider", flag = f, value = d.Value and tostring(d.Value) or false } end,
			Load = function(f, d) if SENZY.Options[f] and d.value then SENZY.Options[f]:UpdateValue(d.value) end end,
		},
		Input = {
			Save = function(f, d) return { type = "Input", flag = f, text = d.Text } end,
			Load = function(f, d) if SENZY.Options[f] and type(d.text) == "string" then SENZY.Options[f]:UpdateText(d.text) end end,
		},
		Keybind = {
			Save = function(f, d)
				local key = d:GetBind()
				return {
					type = "Keybind", flag = f,
					bind = key and key.Name or nil,
					mouse = key ~= nil and key.EnumType == Enum.UserInputType or nil,
				}
			end,
			Load = function(f, d)
				if SENZY.Options[f] and d.bind then
					local enum = d.mouse and Enum.UserInputType or Enum.KeyCode
					SENZY.Options[f]:Bind(enum[d.bind])
				end
			end,
		},
		Dropdown = {
			Save = function(f, d) return { type = "Dropdown", flag = f, value = d.Value } end,
			Load = function(f, d) if SENZY.Options[f] and d.value then SENZY.Options[f]:UpdateSelection(d.value) end end,
		},
		Colorpicker = {
			Save = function(f, d)
				local c = d.Color
				return {
					type = "Colorpicker", flag = f,
					color = string.format("#%02X%02X%02X",
						math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)),
					alpha = d.Alpha,
				}
			end,
			Load = function(f, d)
				if SENZY.Options[f] and d.color then
					local h = d.color:gsub("#", "")
					SENZY.Options[f]:SetColor(Color3.fromRGB(
						tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)))
					if d.alpha then SENZY.Options[f]:SetAlpha(d.alpha) end
				end
			end,
		},
	}

	local function buildTree()
		if isStudio or not (isfolder and makefolder) then return end
		for _, p in ipairs({ SENZY.Folder, SENZY.Folder .. "/settings" }) do
			if not isfolder(p) then makefolder(p) end
		end
	end

	function SENZY:SetFolder(folder)
		if isStudio then return "Config system unavailable." end
		SENZY.Folder = folder
		buildTree()
	end

	function SENZY:SaveConfig(path)
		if isStudio or not writefile then return false, "Config unavailable." end
		if not path then return false, "Please select a config file." end
		local data = { objects = {}, theme = SENZY:ExportTheme() }
		for flag, opt in pairs(SENZY.Options) do
			if ClassParser[opt.Class] and not opt.IgnoreConfig then
				table.insert(data.objects, ClassParser[opt.Class].Save(flag, opt))
			end
		end
		local ok, enc = pcall(HttpService.JSONEncode, HttpService, data)
		if not ok then return false, "JSON encode failed." end
		writefile(SENZY.Folder .. "/settings/" .. path .. ".json", enc)
		return true
	end

	function SENZY:LoadConfig(path)
		if isStudio or not (isfile and readfile) then return false, "Config unavailable." end
		if not path then return false, "Please select a config file." end
		local file = SENZY.Folder .. "/settings/" .. path .. ".json"
		if not isfile(file) then return false, "Invalid file." end
		local ok, dec = pcall(HttpService.JSONDecode, HttpService, readfile(file))
		if not ok or type(dec) ~= "table" then return false, "JSON decode failed." end
		if dec.theme then SENZY:ImportTheme(dec.theme) end
		for _, opt in ipairs(dec.objects or {}) do
			if ClassParser[opt.type] then
				task.spawn(ClassParser[opt.type].Load, opt.flag, opt)
			end
		end
		return true
	end

	function SENZY:RefreshConfigList()
		if isStudio or not (isfolder and listfiles) then return {} end
		if not (isfolder(SENZY.Folder) and isfolder(SENZY.Folder .. "/settings")) then return {} end
		local out = {}
		for _, file in ipairs(listfiles(SENZY.Folder .. "/settings")) do
			if file:sub(-5) == ".json" then
				local name = file:match("([^/\\]+)%.json$")
				if name and name ~= "options" then table.insert(out, name) end
			end
		end
		return out
	end

	function SENZY:LoadAutoLoadConfig()
		if isStudio or not (isfile and readfile) then return end
		local f = SENZY.Folder .. "/settings/autoload.txt"
		if isfile(f) then
			local name = readfile(f)
			local ok, err = SENZY:LoadConfig(name)
			Window:Notify({
				Title = "Config",
				Description = ok and ("Autoloaded " .. name) or ("Autoload error: " .. tostring(err)),
			})
		end
	end

	buildTree()
	if Settings.Background then
		SENZY:SetBackground(Settings.Background, Settings.BackgroundTransparency)
	end
	task.spawn(applyBackground)

	-- preload assets (include the restore logo so it shows instantly on minimize)
	pcall(function()
		local preload = { globeBtn }
		if logoSrc ~= "" then table.insert(preload, restoreBtn) end
		ContentProvider:PreloadAsync(preload)
	end)

	-- built-in Info tab, pinned above every other tab (Settings.Info = false hides it)
	if Settings.Info ~= false then
		local brand = table.clone(SENZY.Brand)
		if type(Settings.Info) == "table" then
			for k, v in pairs(Settings.Info) do brand[k] = v end
		end
		local infoGroup = Window:TabGroup()
		infoGroup.Frame.LayoutOrder = -100
		local info = infoGroup:Tab({ Name = "Info", Icon = "info" })

		local about = info:Section("About", "Left")
		about:Image({ Image = brand.Logo, Height = 130 })
		about:Header({ Text = brand.Name })
		about:SubLabel({ Text = brand.Description })
		about:SubLabel({ Text = "Version " .. SENZY.Version })

		local community = info:Section("Community", "Right")
		community:Paragraph({
			Header = "Discord",
			Body = "Join the " .. brand.Name .. " server for updates and help.",
		})
		community:Link({ Name = "Copy Discord Link", Url = brand.Discord })

		for switcher, data in pairs(tabs) do
			if data.name.Text == "Info" then Window.InfoSwitcher = switcher end
		end

		info:Select() -- default page until the script selects another tab
		Window.InfoTab = info
	end

	-- window unfolds, then the sidebar and tabs fly in one after another
	local function reveal()
		showWindow(windowState)
		sidebar.Position = UDim2.fromOffset(-30, 8)
		tween(sidebar, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(8, 8) }):Play()
		topbar.Position = UDim2.fromOffset(0, -48)
		tween(topbar, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(0, 0) }):Play()

		local ordered = {}
		for switcher in pairs(tabs) do table.insert(ordered, switcher) end
		table.sort(ordered, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		-- the Info tab was created last but sits at the top
		if Settings.Info ~= false and #ordered > 1 then
			local infoIndex = table.find(ordered, Window.InfoSwitcher)
			if infoIndex then table.insert(ordered, 1, table.remove(ordered, infoIndex)) end
		end
		for i, switcher in ipairs(ordered) do
			local pop = new("UIScale", { Scale = 0, Parent = switcher })
			task.delay(0.15 + i * 0.07, function()
				tween(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = 1 }):Play()
				task.wait(0.35)
				pop:Destroy()
			end)
		end

		if currentTabInstance then
			local holder = currentTabInstance:FindFirstChild("Columns", true)
			if holder then
				holder.Position = UDim2.new(0.5, 0, 0, 60)
				tween(holder, TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ Position = UDim2.fromScale(0.5, 0) }):Play()
			end
		end
	end

	-- Settings.Intro = false skips the splash. The script keeps running while it
	-- plays, so every tab and element is ready by the time the window appears.
	if Settings.Intro == false then
		reveal()
	else
		introPlaying = true
		task.spawn(function()
			local brand = table.clone(SENZY.Brand)
			if type(Settings.Info) == "table" then
				for k, v in pairs(Settings.Info) do brand[k] = v end
			end
			local ok, err = pcall(playIntro, gui, brand)
			if not ok then
				warn("SENZY intro failed: " .. tostring(err))
				local leftover = gui:FindFirstChild("Intro")
				if leftover then leftover:Destroy() end
			end
			introPlaying = false
			if not unloaded then reveal() end -- the window must appear even if the intro broke
		end)
	end

	return Window
end


--  DEMO
function SENZY:Demo()
	local Window = SENZY:Window({
		Title = "SENZY",
		Subtitle = "ui library",
		Size = UDim2.fromOffset(760, 520),
		ShowUserInfo = true,
		Keybind = Enum.KeyCode.RightControl,
	})

	Window:GlobalSetting({
		Name = "Notifications",
		Default = Window:GetNotificationsState(),
		Callback = function(b) Window:SetNotificationsState(b) end,
	})

	local group = Window:TabGroup()
	local main = group:Tab({ Name = "Demo", Icon = "home" })
	local settings = group:Tab({ Name = "Settings", Icon = "settings" })

	local sec = main:Section({ Name = "Controls", Side = "Left" })

	sec:Button({
		Name = "Open Dialog",
		Callback = function()
			Window:Dialog({
				Title = "SENZY",
				Description = "This is a confirmation dialog.",
				Buttons = {
					{ Name = "Confirm", Callback = function() print("confirmed") end },
					{ Name = "Cancel" },
				},
			})
		end,
	})

	sec:Toggle({
		Name = "Example Toggle",
		Default = false,
		Callback = function(v)
			Window:Notify({ Title = "Toggle", Description = (v and "Enabled" or "Disabled") .. " example." })
		end,
	}, "ExampleToggle")

	sec:Slider({
		Name = "Slider",
		Default = 50, Minimum = 0, Maximum = 100,
		DisplayMethod = "Percent", Precision = 0,
		Callback = function(v) print("slider", v) end,
	}, "ExampleSlider")

	sec:Input({
		Name = "Input",
		Placeholder = "type here",
		AcceptedCharacters = "All",
		Callback = function(t) print("input", t) end,
	}, "ExampleInput")

	sec:Keybind({
		Name = "Keybind",
		Callback = function(k) print("pressed", k.Name) end,
		onBinded = function(k) print("bound", k.Name) end,
	}, "ExampleKeybind")

	local sec2 = main:Section({ Name = "Selection", Side = "Right" })
	sec2:Dropdown({
		Name = "Fruit",
		Multi = false, Required = true,
		Options = { "Apple", "Banana", "Orange", "Grape", "Mango" },
		Default = 1,
		Callback = function(v) print("dropdown", v) end,
	}, "ExampleDropdown")
	sec2:Dropdown({
		Name = "Multi",
		Multi = true, Required = false,
		Options = { "One", "Two", "Three", "Four" },
		Default = { "One" },
		Callback = function(v) print("multi", v) end,
	}, "ExampleMulti")
	sec2:Colorpicker({
		Name = "Accent Color",
		Default = Color3.fromRGB(240, 240, 240),
		Callback = function(c) print("color", c) end,
	}, "ExampleColor")

	local sec3 = main:Section({ Name = "Info", Side = "Right" })
	sec3:Header({ Text = "Section Header" })
	sec3:Paragraph({
		Header = "Paragraph",
		Body = "SENZY: blue/purple by default, with custom colors, background images and search (Ctrl+K).",
	})
	sec3:Label({ Text = "This is a label." })
	sec3:SubLabel({ Text = "This is a sub-label." })
	sec3:Divider()

	SENZY:SetFolder("SENZY")
	settings:InsertThemeSection("Left")
	settings:InsertConfigSection("Right")

	main:Select()
	SENZY:LoadAutoLoadConfig()
end

return SENZY

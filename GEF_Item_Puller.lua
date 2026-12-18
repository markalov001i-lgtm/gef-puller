-- GEF Item Puller v2 (polished UI + collapsible toggle + animations)
do
	if _G.__GEFItemPullerStop then pcall(_G.__GEFItemPullerStop) end

	local Players = game:GetService("Players")
	local RS = game:GetService("ReplicatedStorage")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local LP = Players.LocalPlayer
	local playerGui = LP:WaitForChild("PlayerGui")

	local NEAR_DIST = 15
	local CATEGORY = {
		Bat = "weapon", Crowbar = "weapon", Hammer = "weapon", Handgun = "weapon",
		Shotgun = "weapon", ["Rocket Launcher"] = "weapon", ["Pillar Hammer"] = "weapon",
		Medkit = "medicine", Food = "food", Soda = "food", Bullets = "ammo", Shells = "ammo",
		Money = "money", Lantern = "utility", GPS = "utility", Flashlight = "utility", Plush = "utility",
	}
	local CAT_ORDER = { weapon=1, medicine=2, food=3, ammo=4, money=5, utility=6 }
	local CAT_LABEL = { weapon="อาวุธ", medicine="ยา", food="อาหาร/เครื่องดื่ม", ammo="กระสุน", money="เงิน", utility="อุปกรณ์" }
	local CAT_COLOR = {
		weapon=Color3.fromRGB(255,104,104), medicine=Color3.fromRGB(86,214,152), food=Color3.fromRGB(255,190,84),
		ammo=Color3.fromRGB(224,190,108), money=Color3.fromRGB(116,232,128), utility=Color3.fromRGB(120,178,255),
	}
	local ITEM_ORDER = {}
	for n in pairs(CATEGORY) do table.insert(ITEM_ORDER,n) end
	table.sort(ITEM_ORDER,function(a,b) local ca,cb=CAT_ORDER[CATEGORY[a]],CAT_ORDER[CATEGORY[b]]; if ca~=cb then return ca<cb end; return a<b end)
	local stopped = false
	local conns = {}
	local function addConn(c) table.insert(conns, c) return c end
	local function stopAll()
		stopped = true
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		table.clear(conns)
		if _G.RainbowBaseUiConns then
			for _, c in ipairs(_G.RainbowBaseUiConns) do
				if typeof(c) == "RBXScriptConnection" then pcall(function() c:Disconnect() end) end
			end
		end
	end
	_G.__GEFItemPullerStop = stopAll

	local function mk(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
		if parent then o.Parent = parent end
		return o
	end
	local function tw(obj, time, props, style, dir)
		local t = TweenService:Create(obj, TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		t:Play(); return t
	end

	-- RainbowBaseUI shell (the supplied interface)
	if _G.RainbowBaseUiConns then
		for _, item in pairs(_G.RainbowBaseUiConns) do
			if typeof(item) == "RBXScriptConnection" then pcall(function() item:Disconnect() end)
			elseif typeof(item) == "Instance" then pcall(function() item:Destroy() end) end
		end
	end
	_G.RainbowBaseUiConns = {}
	local TargetParent = (gethui and gethui()) or game:GetService("CoreGui") or playerGui
	local oldGui = TargetParent:FindFirstChild("RainbowBaseUI")
	if oldGui then oldGui:Destroy() end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RainbowBaseUI"; gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 999; gui.Parent = TargetParent

	local function MakeDraggable(obj)
		local dragging, dragInput, dragStart, startPos
		local c1 = obj.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true; dragStart = input.Position; startPos = obj.Position
				local cEnd; cEnd = input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false; if cEnd then cEnd:Disconnect() end end
				end); table.insert(_G.RainbowBaseUiConns, cEnd)
			end
		end)
		local c2 = obj.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
		end)
		local c3 = UserInputService.InputChanged:Connect(function(input)
			if input == dragInput and dragging then
				local d = input.Position - dragStart
				obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		table.insert(_G.RainbowBaseUiConns, c1); table.insert(_G.RainbowBaseUiConns, c2); table.insert(_G.RainbowBaseUiConns, c3)
	end
	local function AttachRainbowGradient(target, speed)
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255,0,60)), ColorSequenceKeypoint.new(.2, Color3.fromRGB(255,165,0)),
			ColorSequenceKeypoint.new(.4, Color3.fromRGB(255,255,0)), ColorSequenceKeypoint.new(.6, Color3.fromRGB(0,255,130)),
			ColorSequenceKeypoint.new(.8, Color3.fromRGB(0,175,255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190,60,255)) })
		grad.Parent = target
		local rot = 0
		local c = RunService.RenderStepped:Connect(function(dt) if grad.Parent then rot = (rot + dt * (speed or 95)) % 360; grad.Rotation = rot end end)
		table.insert(_G.RainbowBaseUiConns, c); return grad
	end

	local vs = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 420)
	local PW = math.floor(math.min(390, math.max(310, vs.X - 24)))
	local PH = math.floor(math.min(480, math.max(300, vs.Y - 20)))
	local panelRoot = Instance.new("Frame")
	panelRoot.Name = "MainFrame"; panelRoot.Size = UDim2.new(0, PW, 0, PH)
	panelRoot.Position = UDim2.new(.5, -PW/2, .5, -PH/2)
	panelRoot.BackgroundColor3 = Color3.fromRGB(15,15,15); panelRoot.BorderSizePixel = 0; panelRoot.Parent = gui
	Instance.new("UICorner", panelRoot).CornerRadius = UDim.new(0,14)
	local mainStroke = Instance.new("UIStroke", panelRoot); mainStroke.Color = Color3.new(1,1,1); mainStroke.Thickness = 2
	AttachRainbowGradient(mainStroke, 90)
	local shadow = mk("Frame", {Size=UDim2.new(1,0,1,0), Position=UDim2.new(0,0,0,7), BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=.7, BorderSizePixel=0, ZIndex=0}, panelRoot)
	Instance.new("UICorner", shadow).CornerRadius = UDim.new(0,14)
	local rootScale = mk("UIScale", {Scale=1}, panelRoot)
	local header = mk("Frame", {Name="TopBar", Size=UDim2.new(1,0,0,38), BackgroundColor3=Color3.fromRGB(26,26,26), BorderSizePixel=0, Active=true}, panelRoot)
	Instance.new("UICorner", header).CornerRadius = UDim.new(0,14)
	local titleLabel = mk("TextLabel", {Size=UDim2.new(1,-48,1,0), Position=UDim2.new(0,14,0,0), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=13, TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Color3.new(1,1,1), Text="RAINBOW UI • GEF ITEM PULLER"}, header)
	local minimizeBtn = mk("TextButton", {Text="–", Font=Enum.Font.GothamBold, TextSize=20, TextColor3=Color3.new(1,1,1), BackgroundTransparency=1, Size=UDim2.new(0,32,0,32), Position=UDim2.new(1,-36,0,3), AutoButtonColor=false}, header)
	local toggle = Instance.new("ImageButton")
	toggle.Name="ToggleSquareBtn"; toggle.Size=UDim2.new(0,52,0,52); toggle.Position=UDim2.new(0,18,.25,0)
	toggle.BackgroundColor3=Color3.fromRGB(18,18,18); toggle.Image="rbxassetid://118163008604465"; toggle.BorderSizePixel=0; toggle.Parent=gui
	Instance.new("UICorner", toggle).CornerRadius=UDim.new(0,12)
	local toggleStroke=Instance.new("UIStroke",toggle); toggleStroke.Color=Color3.new(1,1,1); toggleStroke.Thickness=2; AttachRainbowGradient(toggleStroke,115)
	local contentHolder = mk("Frame", {Name="ContentHolder", Size=UDim2.new(1,-24,1,-50), Position=UDim2.new(0,12,0,44), BackgroundTransparency=1, BorderSizePixel=0}, panelRoot)
	MakeDraggable(panelRoot); MakeDraggable(toggle)
	local panel = contentHolder
	local function makeCanvas(parent, props)
		local obj = Instance.new("Frame")
		for k,v in pairs(props or {}) do if k ~= "Parent" then obj[k]=v end end
		obj.Parent=parent; return obj
	end
	local function openClose(open) panelRoot.Visible = open end
	local sourceCache = {}
	local function resolveSource(name)
		if sourceCache[name] then return sourceCache[name] end
		local src
		local P = workspace:FindFirstChild("Pickups")
		if P then for _,c in ipairs(P:GetChildren()) do if c:IsA("BasePart") and c.Name==name then src=c; break end end end
		if not src then local T=RS:FindFirstChild("Tools"); local t=T and T:FindFirstChild(name); if t then src=t:FindFirstChild("Handle") or t:FindFirstChildWhichIsA("BasePart",true) end end
		if src then
			local snap=src:Clone()
			for _,d in ipairs(snap:GetDescendants()) do
				if d:IsA("ProximityPrompt") or d:IsA("LuaSourceContainer") or d:IsA("ClickDetector") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("Sound") or d:IsA("SurfaceGui") then d:Destroy() end
			end
			snap.Anchored=true; snap.CanCollide=false; snap.CanTouch=false; snap.CanQuery=false; sourceCache[name]=snap; return snap
		end
	end
	local function fillViewport(vp,name)
		vp:ClearAllChildren(); local snap=resolveSource(name); if not snap then return end
		local part=snap:Clone(); part.Anchored=true; part.CanCollide=false; part.CanTouch=false; part.CanQuery=false; part.CFrame=CFrame.new()
		local wm=Instance.new("WorldModel"); part.Parent=wm; wm.Parent=vp
		local maxd=math.max(part.Size.X,part.Size.Y,part.Size.Z,.2); local d=maxd*2.3
		local l1=Instance.new("PointLight"); l1.Brightness=3; l1.Range=maxd*8+8; l1.Color=Color3.fromRGB(255,252,245); l1.Parent=part
		local l2=Instance.new("PointLight"); l2.Brightness=1.6; l2.Range=maxd*8+8; l2.Color=Color3.fromRGB(190,215,255); l2.Name="Fill"; l2.Parent=part
		local cam=Instance.new("Camera"); cam.FieldOfView=32; cam.Parent=vp; cam.CFrame=CFrame.lookAt(Vector3.new(d*.55,d*.34,d*.9),Vector3.new()); vp.CurrentCamera=cam
		vp.Ambient=Color3.fromRGB(240,240,240); vp.LightColor=Color3.fromRGB(255,255,255); vp.LightDirection=Vector3.new(-1,-1.5,-1)
	end
	local statusLabel, subTitle
	local cards = {}
	local attempted = setmetatable({}, {__mode="k"})
	local pulling = false
	local availCounts = {}
	local openDialog
	local setStatus

	-- Search
	local searchBox = mk("TextBox", {
		Name = "Search",
		Text = "",
		PlaceholderText = "ค้นหาไอเทม...",
		PlaceholderColor3 = Color3.fromRGB(126, 138, 164),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(24, 32, 52),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -20, 0, 28),
	}, panel)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, searchBox)
	mk("UIStroke", { Color = Color3.fromRGB(150, 166, 202), Thickness = 1, Transparency = 0.2 }, searchBox)
	mk("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, searchBox)

	-- Tabs
	local tabBar = mk("Frame", {
		Name = "Tabs",
		Position = UDim2.new(0, 10, 0, 32),
		Size = UDim2.new(1, -20, 0, 24),
		BackgroundColor3 = Color3.fromRGB(204, 215, 238),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}, panel)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, tabBar)
	mk("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, tabBar)
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, tabBar)

	local TABS = {
		{ key = "all", label = "ทั้งหมด" },
		{ key = "weapon", label = "อาวุธ" },
		{ key = "medicine", label = "ยา" },
		{ key = "food", label = "อาหาร" },
		{ key = "other", label = "อื่นๆ" },
	}
	local currentFilter = "all"
	local searchText = ""
	local tabButtons = {}

	local function applyFilter()
		local q = searchText:lower()
		for _, c in pairs(cards) do
			local cat = CATEGORY[c.itemName]
			local catOk = currentFilter == "all"
				or (currentFilter == "other" and (cat == "ammo" or cat == "money" or cat == "utility"))
				or cat == currentFilter
			local nameOk = q == "" or (c.itemName:lower():find(q, 1, true) ~= nil)
			c.Button.Visible = catOk and nameOk
		end
	end

	local tabW = math.floor((PW - 20 - 4 - 8) / #TABS)
	for i, t in ipairs(TABS) do
		local b = mk("TextButton", {
			Text = t.label,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(62, 74, 102),
			BackgroundColor3 = Color3.fromRGB(234, 240, 252),
			BackgroundTransparency = 0,
			AutoButtonColor = false,
			LayoutOrder = i,
			Size = UDim2.new(0, tabW, 1, 0),
		}, tabBar)
		mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		tabButtons[t.key] = b
		addConn(b.Activated:Connect(function()
			currentFilter = t.key
			for kk, btn in pairs(tabButtons) do
				local active = kk == t.key
				tw(btn, 0.14, {
					BackgroundColor3 = active and Color3.fromRGB(52, 110, 236) or Color3.fromRGB(234, 240, 252),
					BackgroundTransparency = 0,
					TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(62, 74, 102),
				})
			end
			applyFilter()
		end))
	end
	-- initial active tab style
	tabButtons.all.BackgroundColor3 = Color3.fromRGB(72, 122, 232)
	tabButtons.all.BackgroundTransparency = 0
	tabButtons.all.TextColor3 = Color3.fromRGB(255, 255, 255)

	-- Item grid
	local scroll = mk("ScrollingFrame", {
		Name = "Grid",
		Position = UDim2.new(0, 8, 0, 60),
		Size = UDim2.new(1, -16, 1, -100),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Color3.fromRGB(120, 140, 186),
		ScrollBarImageTransparency = 0.2,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	}, panel)
	local cols = PW >= 470 and 5 or 4
	local cellW = math.floor((PW - 16 - 8 - 4 - (cols - 1) * 6) / cols)
	mk("UIGridLayout", {
		CellSize = UDim2.new(0, cellW, 0, 88),
		CellPadding = UDim2.new(0, 6, 0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		StartCorner = Enum.StartCorner.TopLeft,
	}, scroll)
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 2),
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 4),
	}, scroll)

	-- Status pill
	local statusPill = mk("Frame", {
		Name = "StatusPill",
		Position = UDim2.new(0, 10, 1, -34),
		Size = UDim2.new(1, -20, 0, 26),
		BackgroundColor3 = Color3.fromRGB(228, 240, 232),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}, panel)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, statusPill)
	mk("UIStroke", { Color = Color3.fromRGB(126, 178, 150), Thickness = 1, Transparency = 0.35 }, statusPill)
	local statusDot = mk("Frame", {
		Size = UDim2.new(0, 6, 0, 6),
		Position = UDim2.new(0, 10, 0.5, -3),
		BackgroundColor3 = Color3.fromRGB(96, 224, 152),
		BorderSizePixel = 0,
	}, statusPill)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, statusDot)
	statusLabel = mk("TextLabel", {
		Name = "Status",
		Position = UDim2.new(0, 22, 0, 0),
		Size = UDim2.new(1, -30, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(22, 102, 62),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "เลือกไอเทมเพื่อดึงเข้ามาใกล้ตัว",
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, statusPill)

	setStatus = function(txt, isError)
		statusLabel.Text = txt
		statusLabel.TextColor3 = isError and Color3.fromRGB(186, 46, 40) or Color3.fromRGB(22, 102, 62)
		statusDot.BackgroundColor3 = isError and Color3.fromRGB(255, 110, 100) or Color3.fromRGB(96, 224, 152)
		_G.GEFItemPullerNotify = txt
	end

	-- Item cards
	for idx, itemName in ipairs(ITEM_ORDER) do
		local cat = CATEGORY[itemName]
		local accent = CAT_COLOR[cat] or Color3.fromRGB(160, 160, 160)
		local card = mk("TextButton", {
			Name = itemName,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderSizePixel = 0,
			LayoutOrder = idx,
		}, scroll)
		mk("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
		mk("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(230, 237, 251)),
			Rotation = 90,
		}, card)
		local stroke = mk("UIStroke", { Color = Color3.fromRGB(158, 174, 208), Thickness = 1.2, Transparency = 0.1 }, card)
		local cardScale = mk("UIScale", { Scale = 1 }, card)

		local vp = mk("ViewportFrame", {
			BackgroundColor3 = Color3.fromRGB(222, 230, 245),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Position = UDim2.new(0.5, -33, 0, 5),
			Size = UDim2.new(0, 66, 0, 56),
		}, card)
		mk("UICorner", { CornerRadius = UDim.new(0, 10) }, vp)
		local vpStroke = mk("UIStroke", { Color = accent, Thickness = 1, Transparency = 0.75 }, vp)
		fillViewport(vp, itemName)

		local nameLabel = mk("TextLabel", {
			Text = itemName,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(26, 33, 52),
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 3, 1, -24),
			Size = UDim2.new(1, -6, 0, 16),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, card)

		mk("Frame", {
			BackgroundColor3 = accent,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Position = UDim2.new(0.5, -12, 1, -4),
			Size = UDim2.new(0, 24, 0, 2),
		}, card)

		local badge = mk("TextLabel", {
			Text = "x0",
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Color3.fromRGB(84, 94, 116),
			BackgroundColor3 = Color3.fromRGB(196, 204, 220),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -31, 0, 4),
			Size = UDim2.new(0, 26, 0, 15),
			ZIndex = 3,
		}, card)
		mk("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)

		cards[itemName] = {
			itemName = itemName, Button = card, vp = vp, nameLabel = nameLabel,
			badge = badge, stroke = stroke, vpStroke = vpStroke, cardScale = cardScale, accent = accent, count = 0,
		}
		addConn(card.MouseEnter:Connect(function()
			tw(cardScale, 0.12, { Scale = 1.045 })
			tw(stroke, 0.12, { Color = accent, Transparency = 0.25 })
		end))
		addConn(card.MouseLeave:Connect(function()
			tw(cardScale, 0.12, { Scale = 1 })
			tw(stroke, 0.12, { Color = Color3.fromRGB(158, 174, 208), Transparency = 0.1 })
		end))
		addConn(card.Activated:Connect(function()
			tw(cardScale, 0.06, { Scale = 0.95 })
			task.delay(0.07, function() tw(cardScale, 0.14, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end)
			openDialog(itemName)
		end))
	end

	-- ToggleSquareBtn is supplied by RainbowBaseUI.

	--========================================================
	-- QUANTITY DIALOG
	--========================================================
	local overlay = mk("Frame", {
		Name = "Overlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 50,
	}, gui)
	local dim = mk("TextButton", {
		Name = "Dim",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 50,
	}, overlay)

	local dialogRoot = mk("Frame", {
		Name = "DialogRoot",
		Size = UDim2.new(0, 320, 0, 332),
		Position = UDim2.new(0.5, -160, 0.5, -166),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 51,
	}, overlay)
	local dlgScale = mk("UIScale", { Scale = 1 }, dialogRoot)

	local dialogShadow = mk("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 10),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 51,
	}, dialogRoot)
	mk("UICorner", { CornerRadius = UDim.new(0, 18) }, dialogShadow)

	local dialog = makeCanvas(dialogRoot, {
		Name = "Dialog",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 52,
	})
	mk("UICorner", { CornerRadius = UDim.new(0, 16) }, dialog)
	mk("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(252, 253, 255), Color3.fromRGB(224, 233, 248)),
		Rotation = 90,
	}, dialog)
  mk("UIStroke", { Color = Color3.fromRGB(124, 145, 192), Thickness = 1.4, Transparency = 0.1 }, dialog)

	local dlgIconWrap = mk("Frame", {
		Size = UDim2.new(0, 96, 0, 96),
		Position = UDim2.new(0.5, -48, 0, 12),
		BackgroundColor3 = Color3.fromRGB(220, 229, 245),
		BorderSizePixel = 0,
		ZIndex = 53,
	}, dialog)
	mk("UICorner", { CornerRadius = UDim.new(0, 16) }, dlgIconWrap)
	local dlgIconStroke = mk("UIStroke", { Color = Color3.fromRGB(110, 134, 198), Thickness = 1.2, Transparency = 0.55 }, dlgIconWrap)
	local dlgIcon = mk("ViewportFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 54,
	}, dlgIconWrap)
	fillViewport(dlgIcon, "Hammer")

	local dlgName = mk("TextLabel", {
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 19,
		TextColor3 = Color3.fromRGB(22, 30, 48),
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 112),
		Size = UDim2.new(1, -20, 0, 24),
		ZIndex = 53,
	}, dialog)
	local dlgCat = mk("TextLabel", {
		Text = "",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(84, 98, 126),
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 136),
		Size = UDim2.new(1, -20, 0, 16),
		ZIndex = 53,
	}, dialog)

	local availPill = mk("Frame", {
		Size = UDim2.new(0, 212, 0, 24),
		Position = UDim2.new(0.5, -106, 0, 155),
		BackgroundColor3 = Color3.fromRGB(210, 244, 222),
		BorderSizePixel = 0,
		ZIndex = 53,
	}, dialog)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, availPill)
	mk("UIStroke", { Color = Color3.fromRGB(70, 180, 122), Thickness = 1, Transparency = 0.3 }, availPill)
	local dlgAvail = mk("TextLabel", {
		Text = "",
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(16, 108, 62),
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 54,
	}, availPill)

	local function styleBtn(b, color, strokeCol)
		mk("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
		if strokeCol then
			mk("UIStroke", { Color = strokeCol, Thickness = 1, Transparency = 0.65 }, b)
		end
		return b
	end

	local minusBtn = mk("TextButton", {
		Text = "−",
		Font = Enum.Font.GothamBold,
		TextSize = 24,
		TextColor3 = Color3.fromRGB(36, 46, 72),
		BackgroundColor3 = Color3.fromRGB(212, 222, 242),
		AutoButtonColor = false,
		Position = UDim2.new(0, 38, 0, 186),
		Size = UDim2.new(0, 44, 0, 40),
		ZIndex = 53,
	}, dialog)
	styleBtn(minusBtn, nil, Color3.fromRGB(140, 158, 196))
	local plusBtn = mk("TextButton", {
		Text = "+",
		Font = Enum.Font.GothamBold,
		TextSize = 23,
		TextColor3 = Color3.fromRGB(36, 46, 72),
		BackgroundColor3 = Color3.fromRGB(212, 222, 242),
		AutoButtonColor = false,
		Position = UDim2.new(0, 238, 0, 186),
		Size = UDim2.new(0, 44, 0, 40),
		ZIndex = 53,
	}, dialog)
	styleBtn(plusBtn, nil, Color3.fromRGB(140, 158, 196))

	local qtyBox = mk("TextBox", {
		Text = "1",
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextColor3 = Color3.fromRGB(20, 28, 45),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 90, 0, 186),
		Size = UDim2.new(0, 140, 0, 40),
		ZIndex = 53,
	}, dialog)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, qtyBox)
	mk("UIStroke", { Color = Color3.fromRGB(140, 158, 196), Thickness = 1, Transparency = 0.2 }, qtyBox)

	local quickDefs = { { "1", 1 }, { "5", 5 }, { "10", 10 }, { "MAX", 0 } }
	local quickBtns = {}
	for i, q in ipairs(quickDefs) do
		local b = mk("TextButton", {
			Text = q[1],
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(40, 52, 78),
			BackgroundColor3 = Color3.fromRGB(218, 227, 244),
			AutoButtonColor = false,
			Position = UDim2.new(0, 38 + (i - 1) * 61, 0, 236),
			Size = UDim2.new(0, 55, 0, 26),
			ZIndex = 53,
		}, dialog)
		styleBtn(b, nil, Color3.fromRGB(140, 158, 196))
		quickBtns[i] = b
	end

	local cancelBtn = mk("TextButton", {
		Text = "ยกเลิก",
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(36, 46, 72),
		BackgroundColor3 = Color3.fromRGB(212, 222, 242),
		AutoButtonColor = false,
		Position = UDim2.new(0, 26, 0, 276),
		Size = UDim2.new(0, 124, 0, 40),
		ZIndex = 53,
	}, dialog)
	styleBtn(cancelBtn, nil, Color3.fromRGB(140, 158, 196))

	local confirmBtn = mk("TextButton", {
		Text = "ยืนยันดึง 1",
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Position = UDim2.new(0, 162, 0, 276),
		Size = UDim2.new(0, 132, 0, 40),
		ZIndex = 53,
	}, dialog)
	mk("UICorner", { CornerRadius = UDim.new(0, 12) }, confirmBtn)
	local confirmGrad = mk("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(56, 196, 124), Color3.fromRGB(32, 150, 92)),
		Rotation = 90,
	}, confirmBtn)
	mk("UIStroke", { Color = Color3.fromRGB(120, 240, 180), Thickness = 1, Transparency = 0.6 }, confirmBtn)

	--========================================================
	-- STATE / LOGIC
	--========================================================
	local dialogOpen = false
	local dialogItem = nil
	local dialogQty = 1
	local panelOpen = true

	local function getChar()
		local char = LP.Character
		if not char then return nil end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then return char, hrp, hum end
		return nil
	end

	local function findCandidates(name)
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local list = {}
		local P = workspace:FindFirstChild("Pickups")
		if not (P and hrp) then return list end
		local hrpPos = hrp.Position
		for _, p in ipairs(P:GetChildren()) do
			if p:IsA("BasePart") and p.Name == name and not attempted[p] then
				local prompt = p:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					local d = (p.Position - hrpPos).Magnitude
					if d > NEAR_DIST then
						table.insert(list, { p = p, d = d, cf = p.CFrame, pos = p.Position, prompt = prompt })
					end
				end
			end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		return list
	end

	local function curAvail()
		if not dialogItem then return 0 end
		return #findCandidates(dialogItem)
	end

	local function paintCard(c)
		local n = c.count or 0
		local on = n > 0
		c.badge.Text = "x" .. n
		c.badge.BackgroundColor3 = on and c.accent or Color3.fromRGB(190, 199, 216)
		c.badge.TextColor3 = on and Color3.fromRGB(15, 18, 22) or Color3.fromRGB(76, 86, 108)
		c.nameLabel.TextTransparency = on and 0 or 0.35
		c.vp.BackgroundTransparency = on and 0 or 0.3
		c.vpStroke.Transparency = on and 0.6 or 0.85
		c.Button.BackgroundTransparency = on and 0 or 0.3
	end

	local function updateCounts()
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local counts = {}
		local P = workspace:FindFirstChild("Pickups")
		if P and hrp then
			local hp = hrp.Position
			for _, p in ipairs(P:GetChildren()) do
				if p:IsA("BasePart") and CATEGORY[p.Name] and not attempted[p] then
					if (p.Position - hp).Magnitude > NEAR_DIST then
						local n = p.Name
						counts[n] = (counts[n] or 0) + 1
					end
				end
			end
		end
		availCounts = counts
		local total = 0
		for _, n in ipairs(ITEM_ORDER) do
			local c = cards[n]
			if c then
				c.count = counts[n] or 0
				if c.count > 0 then total = total + c.count end
				paintCard(c)
			end
		end
		if subTitle then subTitle.Text = string.format("ไอเทมในแมพ • พร้อมดึง %d ชิ้น", total) end
		if dialogOpen and dialogItem then
			dlgAvail.Text = string.format("พร้อมดึง: %d ชิ้น", #findCandidates(dialogItem))
		end
	end

	-- Panel open/close animation
	local function setPanelOpen(open)
		if panelOpen == open then return end
		panelOpen = open
		if open then
			panelRoot.Visible = true
			rootScale.Scale = 0.93
			shadow.BackgroundTransparency = 1
			if panel:IsA("CanvasGroup") then panel.GroupTransparency = 1 end
			tw(rootScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			tw(shadow, 0.18, { BackgroundTransparency = 0.62 })
			if panel:IsA("CanvasGroup") then tw(panel, 0.16, { GroupTransparency = 0 }) end
		else
			tw(rootScale, 0.13, { Scale = 0.93 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw(shadow, 0.13, { BackgroundTransparency = 1 })
			if panel:IsA("CanvasGroup") then tw(panel, 0.13, { GroupTransparency = 1 }) end
			task.delay(0.15, function()
				if not panelOpen then panelRoot.Visible = false end
			end)
		end
	end

	-- Dialog animation helpers
	local function refreshDialog()
		local avail = curAvail()
		dlgAvail.Text = string.format("พร้อมดึง: %d ชิ้น", avail)
		local maxq = math.max(avail, 1)
		if dialogQty > maxq then dialogQty = maxq end
		if dialogQty < 1 then dialogQty = 1 end
		qtyBox.Text = tostring(dialogQty)
		confirmBtn.Text = "ยืนยันดึง " .. dialogQty
		if avail > 0 then
			confirmBtn.BackgroundColor3 = Color3.new(1, 1, 1)
			confirmGrad.Color = ColorSequence.new(Color3.fromRGB(56, 196, 124), Color3.fromRGB(32, 150, 92))
		else
			confirmBtn.BackgroundColor3 = Color3.fromRGB(86, 90, 100)
			confirmGrad.Color = ColorSequence.new(Color3.fromRGB(86, 90, 100), Color3.fromRGB(70, 74, 84))
		end
	end

	local function closeDialog(instant)
		if not dialogOpen and not overlay.Visible then return end
		dialogOpen = false
		dialogItem = nil
		tw(dlgScale, 0.12, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw(dim, 0.12, { BackgroundTransparency = 1 })
		if dialog:IsA("CanvasGroup") then tw(dialog, 0.12, { GroupTransparency = 1 }) end
		task.delay(instant and 0 or 0.14, function()
			if not dialogOpen then
				overlay.Visible = false
				dim.BackgroundTransparency = 1
				if dialog:IsA("CanvasGroup") then dialog.GroupTransparency = 1 end
			end
		end)
	end

	openDialog = function(name)
		local avail = #findCandidates(name)
		if avail <= 0 then
			setStatus(name .. ": ไม่มีไอเทมให้ดึงตอนนี้", true)
			return
		end
		dialogItem = name
		dialogQty = 1
		dialogOpen = true
		overlay.Visible = true
		dim.BackgroundTransparency = 1
		if dialog:IsA("CanvasGroup") then dialog.GroupTransparency = 1 end
		dlgScale.Scale = 0.88
		fillViewport(dlgIcon, name)
		dlgName.Text = name
		dlgCat.Text = CAT_LABEL[CATEGORY[name]] or "ไอเทม"
		local accent = CAT_COLOR[CATEGORY[name]] or Color3.fromRGB(200, 200, 210)
		dlgCat.TextColor3 = accent
		dlgIconStroke.Color = accent
		updateCounts()
		refreshDialog()
		tw(dlgScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		tw(dim, 0.16, { BackgroundTransparency = 0.45 })
		if dialog:IsA("CanvasGroup") then tw(dialog, 0.16, { GroupTransparency = 0 }) end
	end

	--========================================================
	-- PULL LOGIC
	--========================================================
	local OFFSETS = {
		Vector3.new(0, 2.6, 0),
		Vector3.new(0, 1.5, 0),
		Vector3.new(1.8, 2, 0),
		Vector3.new(-1.8, 2, 0),
		Vector3.new(0, 2, 1.8),
		Vector3.new(0, 2, -1.8),
	}

	local function spawnGhost(part, startCF, destPos)
		local g = part:Clone()
		for _, d in ipairs(g:GetDescendants()) do
			if d:IsA("ProximityPrompt") or d:IsA("LuaSourceContainer") or d:IsA("ClickDetector") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("Sound") or d:IsA("SurfaceGui") then
				d:Destroy()
			end
		end
		g.Anchored = true
		g.CanCollide = false
		g.CanTouch = false
		g.CanQuery = false
		g.Massless = true
		g.CFrame = startCF
		g.Parent = workspace.CurrentCamera
		local t = TweenService:Create(g, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(destPos) })
		t:Play()
		task.delay(0.4, function()
			if g and g.Parent then g:Destroy() end
		end)
	end

	local function pullItems(name, wantQty)
		if pulling then
			setStatus("กำลังดึงอยู่ รอสักครู่...", true)
			return
		end
		local list = findCandidates(name)
		local n = math.min(wantQty, #list)
		if n <= 0 then
			setStatus(name .. ": ไม่มีไอเทมให้ดึง (ใกล้ตัว/ดึงแล้ว)", true)
			return
		end
		local char, hrp, hum = getChar()
		if not (char and hrp and hum) then
			setStatus("ตัวละครยังไม่พร้อม", true)
			return
		end
		pulling = true
		setStatus(string.format("กำลังดึง %s จำนวน %d ชิ้น...", name, n))
		local savedCF = hrp.CFrame
		local look = savedCF.LookVector
		local okCount, failCount = 0, 0
		local function restore()
			local _, h = getChar()
			if h then
				h.CFrame = savedCF
				pcall(function()
					h.AssemblyLinearVelocity = Vector3.zero
					h.AssemblyAngularVelocity = Vector3.zero
				end)
			end
		end
		for i = 1, n do
			if stopped or not gui.Parent then break end
			local c = list[i]
			local p = c.p
			if p.Parent then
				attempted[p] = true
				local dest = savedCF.Position + look * 3 + Vector3.new(0, 1, 0)
				pcall(spawnGhost, p, c.cf, dest)
				local picked = false
				for _, off in ipairs(OFFSETS) do
					if not p.Parent then picked = true break end
					local ch, h = getChar()
					if not (ch and h) then break end
					h.CFrame = CFrame.new(c.pos + off)
					task.wait(0.10)
					if p.Parent then pcall(fireproximityprompt, c.prompt) end
					local t0 = os.clock()
					while p.Parent and os.clock() - t0 < 0.28 do
						task.wait(0.04)
					end
					if not p.Parent then picked = true break end
				end
				if picked then okCount = okCount + 1 else failCount = failCount + 1 end
				restore()
				task.wait(0.04)
			end
		end
		restore()
		pulling = false
		updateCounts()
		if okCount > 0 then
			setStatus(string.format("%s: ดึงสำเร็จ %d/%d%s", name, okCount, n, failCount > 0 and (" (พลาด " .. failCount .. ")") or ""))
		else
			setStatus(string.format("%s: ดึงไม่สำเร็จ (%d ชิ้น)", name, failCount), true)
		end
	end

	--========================================================
	-- EVENTS
	--========================================================
	addConn(minimizeBtn.Activated:Connect(function() setPanelOpen(false) end))
	addConn(dim.Activated:Connect(function() closeDialog() end))

	local qtySet = function(v, clampMax)
		if not dialogOpen then return end
		local avail = math.max(curAvail(), 1)
		v = math.floor(v)
		if v ~= v or v == math.huge or v == -math.huge then v = 1 end
		v = math.clamp(v, 1, clampMax and avail or math.max(avail, 1))
		dialogQty = v
		qtyBox.Text = tostring(v)
		confirmBtn.Text = "ยืนยันดึง " .. v
	end

	addConn(minusBtn.Activated:Connect(function() qtySet(dialogQty - 1) end))
	addConn(plusBtn.Activated:Connect(function() qtySet(dialogQty + 1) end))
	addConn(qtyBox.FocusLost:Connect(function()
		local v = tonumber(qtyBox.Text)
		if not v then v = dialogQty end
		qtySet(v)
	end))
	for i, q in ipairs(quickDefs) do
		addConn(quickBtns[i].Activated:Connect(function()
			if not dialogOpen then return end
			if q[2] == 0 then
				qtySet(math.max(curAvail(), 1), true)
			else
				qtySet(q[2])
			end
		end))
	end
	addConn(cancelBtn.Activated:Connect(function() closeDialog() end))

	addConn(confirmBtn.Activated:Connect(function()
		if not dialogOpen or not dialogItem then return end
		local name = dialogItem
		local v = tonumber(qtyBox.Text) or dialogQty
		if not v then v = 1 end
		v = math.floor(v)
		if v ~= v or v == math.huge or v == -math.huge then v = 1 end
		if v < 1 then v = 1 end
		local avail = curAvail()
		if avail <= 0 then
			setStatus(name .. ": ไม่มีไอเทมให้ดึงตอนนี้", true)
			closeDialog()
			return
		end
		if v > avail then
			setStatus(string.format("มีในแมพแค่ %d ชิ้น ดึงให้ %d ชิ้น", avail, avail))
			v = avail
		end
		closeDialog()
		task.spawn(function() pullItems(name, v) end)
	end))

	-- Search
	addConn(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		searchText = searchBox.Text or ""
		applyFilter()
	end))

	-- RainbowBaseUI controls
	addConn(toggle.Activated:Connect(function() setPanelOpen(not panelOpen) end))

	--========================================================
	-- INIT
	--========================================================
	updateCounts()
	applyFilter()
	setStatus("เลือกไอเทมเพื่อดึงเข้ามาใกล้ตัว")
	rootScale.Scale = 1
	if panel:IsA("CanvasGroup") then panel.GroupTransparency = 0 end

	task.spawn(function()
		while not stopped and gui.Parent do
			local ok, err = pcall(updateCounts)
			if not ok then warn("[ItemPuller] " .. tostring(err)) end
			task.wait(0.5)
		end
	end)

	local function hookFolder()
		local P = workspace:FindFirstChild("Pickups")
		if P then
			addConn(P.ChildAdded:Connect(function() task.defer(function() pcall(updateCounts) end) end))
			addConn(P.ChildRemoved:Connect(function() task.defer(function() pcall(updateCounts) end) end))
		end
	end
	hookFolder()
	addConn(workspace.ChildAdded:Connect(function(c)
		if c.Name == "Pickups" then task.wait(0.1); hookFolder() end
	end))

	_G.__GEFItemPullerPull = pullItems
	_G.__GEFItemPullerOpen = openDialog
	print("[GEF Item Puller v2] loaded")
end

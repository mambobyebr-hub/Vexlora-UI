--// Vexlora UI · Luau (ambiente com loadstring)
--// Uso: loadstring(source)()  ->  retorna a tabela Vexlora
--// Vexlora.Destroy() desconecta tudo e remove a interface.

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
while not player do
	task.wait()
	player = Players.LocalPlayer
end
local playerGui = player:WaitForChild("PlayerGui")

-- gethui existe só em alguns executores. Se não existir, usa o PlayerGui.
local guiParent = (typeof(gethui) == "function" and gethui()) or playerGui

-- Remove interfaces de execuções anteriores
for _, name in ipairs({ "VexloraLoader", "VexloraMenu" }) do
	local old = guiParent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local Vexlora = {
	Settings = { quickMode = true, showFps = false, volume = 0.7, sensitivity = 0.5 },
	Connections = {},
	Running = true,
}
local UI = {}

local function track(connection)
	table.insert(Vexlora.Connections, connection)
	return connection
end

local function onClick(button, fn)
	return track(button.MouseButton1Click:Connect(fn))
end

--// Paleta
local C = {
	Window = Color3.fromRGB(10, 11, 15),
	Sidebar = Color3.fromRGB(15, 17, 23),
	Card = Color3.fromRGB(18, 20, 27),
	Input = Color3.fromRGB(24, 27, 36),
	Stroke = Color3.fromRGB(34, 37, 47),
	Text = Color3.fromRGB(242, 243, 248),
	Sub = Color3.fromRGB(139, 144, 168),
	Muted = Color3.fromRGB(107, 112, 136),
	Accent = Color3.fromRGB(123, 131, 224),
	AccentDark = Color3.fromRGB(35, 38, 58),
	Off = Color3.fromRGB(42, 46, 58),
	Knob = Color3.fromRGB(201, 204, 217),
	Error = Color3.fromRGB(230, 110, 110),
}

--// ==================== HELPERS ====================
local function new(className, props, children)
	local obj = Instance.new(className)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	for _, child in ipairs(children or {}) do
		child.Parent = obj
	end
	return obj
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function outline(color, thickness)
	return new("UIStroke", { Color = color or C.Stroke, Thickness = thickness or 1 })
end

local function gradient()
	return new("UIGradient", { Color = ColorSequence.new(C.AccentDark, C.Accent) })
end

local function txt(parent, props)
	props.Parent = parent
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or C.Text
	props.TextSize = props.TextSize or 13
	props.Font = props.Font or Enum.Font.Gotham
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.Size = props.Size or UDim2.new(1, 0, 0, 16)
	return new("TextLabel", props)
end

local function makeIconButton(parent, pos, size, draw)
	local b = new("TextButton", {
		Position = pos, Size = size, BackgroundColor3 = C.Card,
		AutoButtonColor = false, Text = "", Parent = parent,
	}, { corner(8), outline() })
	draw(b)
	return b
end

--// ==================== COMPONENTES ====================
local function card(parent, title, desc, pos, size)
	local f = new("Frame", { Position = pos, Size = size, BackgroundColor3 = C.Card, Parent = parent }, { corner(12), outline() })
	txt(f, { Text = title, TextSize = 14, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 18) })
	txt(f, { Text = desc, TextSize = 11, TextColor3 = C.Muted, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 14) })
	return f
end

local function switch(parent, pos, default, onChange)
	local track_ = new("Frame", {
		Position = pos, Size = UDim2.fromOffset(44, 24),
		BackgroundColor3 = default and Color3.new(1, 1, 1) or C.Off,
		BorderSizePixel = 0, Parent = parent,
	}, { corner(12) })
	local grad = gradient()
	grad.Enabled = default
	grad.Parent = track_
	local knob = new("Frame", {
		Position = default and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = default and C.Text or C.Knob,
		BorderSizePixel = 0, Parent = track_,
	}, { corner(9) })

	local state = default
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = track_ })
	onClick(hit, function()
		state = not state
		grad.Enabled = state
		track_.BackgroundColor3 = state and Color3.new(1, 1, 1) or C.Off
		TweenService:Create(knob, TweenInfo.new(0.15), {
			Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = state and C.Text or C.Knob,
		}):Play()
		onChange(state)
	end)
end

local function toggleRow(parent, y, name, desc, default, onChange)
	txt(parent, { Text = name, TextSize = 13, TextColor3 = C.Sub, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -80, 0, 16) })
	txt(parent, { Text = desc, TextSize = 10, TextColor3 = C.Muted, Position = UDim2.fromOffset(14, y + 18), Size = UDim2.new(1, -80, 0, 14) })
	switch(parent, UDim2.new(1, -58, 0, y + 4), default, onChange)
end

local function slider(parent, y, name, default, onChange)
	txt(parent, { Text = name, TextSize = 13, TextColor3 = C.Sub, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -90, 0, 16) })
	local valueLabel = txt(parent, {
		Text = math.floor(default * 100) .. "%", TextSize = 13, Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -74, 0, y), Size = UDim2.fromOffset(60, 16),
	})

	local track_ = new("Frame", {
		Position = UDim2.fromOffset(14, y + 24), Size = UDim2.new(1, -28, 0, 6),
		BackgroundColor3 = C.Off, BorderSizePixel = 0, Active = true, Parent = parent,
	}, { corner(3) })
	local fill = new("Frame", {
		Size = UDim2.fromScale(default, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = track_,
	}, { corner(3), gradient() })
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(default, 0.5),
		Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.Text, Parent = track_,
	}, { corner(7), outline(C.Accent, 2) })

	local dragging = false
	local function setValue(x)
		local rel = math.clamp((x - track_.AbsolutePosition.X) / track_.AbsoluteSize.X, 0, 1)
		fill.Size = UDim2.fromScale(rel, 1)
		knob.Position = UDim2.fromScale(rel, 0.5)
		valueLabel.Text = math.floor(rel * 100) .. "%"
		onChange(rel)
	end

	track(track_.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setValue(input.Position.X)
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setValue(input.Position.X)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

local function statusRow(parent, y, name, value)
	new("Frame", {
		Position = UDim2.fromOffset(14, y + 4), Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = parent,
	}, { corner(4) })
	txt(parent, { Text = name, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(30, y), Size = UDim2.new(0.5, 0, 0, 16) })
	return txt(parent, {
		Text = value, TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -134, 0, y), Size = UDim2.fromOffset(120, 16),
	})
end

--// ==================== TELA DE CARREGAMENTO ====================
local function buildLoader()
	UI.loader = new("ScreenGui", { Name = "VexloraLoader", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = guiParent })
	local box = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(320, 300), BackgroundColor3 = C.Window, Parent = UI.loader,
	}, { corner(16), outline() })

	local spinner = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 58),
		Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, Parent = box,
	})
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(9, 9), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = spinner,
	}, { corner(5) })
	local spin = TweenService:Create(spinner, TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
	spin:Play()
	Vexlora.Spinner = spin

	txt(box, {
		Text = "Vexlora", TextSize = 32, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0, 100), Size = UDim2.new(1, 0, 0, 36),
	})
	txt(box, {
		Text = "UI Kit · v1.2.0", TextSize = 12, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0, 136), Size = UDim2.new(1, 0, 0, 16),
	})

	local barTrack = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 176),
		Size = UDim2.fromOffset(240, 8), BackgroundColor3 = C.Off, BorderSizePixel = 0, Parent = box,
	}, { corner(4) })
	UI.barFill = new("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = barTrack,
	}, { corner(4), gradient() })

	UI.percentLabel = txt(box, {
		Text = "0%", TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0, 192), Size = UDim2.new(1, 0, 0, 18),
	})
	UI.statusLabel = txt(box, {
		Text = "Preparando...", TextSize = 12, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0, 214), Size = UDim2.new(1, 0, 0, 16),
	})
	UI.stepsLabel = txt(box, {
		Text = "", TextSize = 11, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true,
		Position = UDim2.new(0, 16, 0, 246), Size = UDim2.new(1, -32, 0, 34),
	})
end

--// ==================== MENU ====================
local WIN_W, WIN_H, HEAD_H = 760, 480, 56
local TAB_NAMES = { "Main", "Combate", "Visual", "Teclas", "Sobre" }

local function buildMenu()
	UI.menu = new("ScreenGui", { Name = "VexloraMenu", ResetOnSpawn = false, Enabled = false, Parent = guiParent })

	local window = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIN_W, WIN_H), BackgroundColor3 = C.Window,
		ClipsDescendants = true, Parent = UI.menu,
	}, { corner(16), outline() })

	-- Lateral
	local sidebar = new("Frame", { Size = UDim2.new(0, 200, 1, 0), BackgroundColor3 = C.Sidebar, BorderSizePixel = 0, Parent = window })
	new("Frame", { Position = UDim2.new(0, 200, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = window })
	new("Frame", { Position = UDim2.new(0, 201, 0, HEAD_H), Size = UDim2.new(1, -201, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = window })

	txt(sidebar, { Text = "Vexlora", TextSize = 20, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 26) })
	txt(sidebar, { Text = "UI Kit · v1.2.0", TextSize = 11, TextColor3 = C.Muted, Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 0, 14) })

	-- Pesquisa
	local searchBox = new("Frame", {
		Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 0, 34),
		BackgroundColor3 = C.Input, Parent = sidebar,
	}, { corner(10), outline() })
	new("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(11, 11), BackgroundTransparency = 1, Parent = searchBox }, { corner(6), outline(C.Sub, 1.5) })
	new("Frame", { Position = UDim2.fromOffset(20, 21), Size = UDim2.fromOffset(6, 2), Rotation = 45, BackgroundColor3 = C.Sub, BorderSizePixel = 0, Parent = searchBox })
	UI.searchInput = new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -40, 1, 0),
		Text = "", PlaceholderText = "Pesquisar", PlaceholderColor3 = C.Muted, TextColor3 = C.Text,
		TextSize = 13, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false, Parent = searchBox,
	})

	-- Cabeçalho
	local headerTitle = txt(window, { Text = "Main", TextSize = 18, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(216, 10), Size = UDim2.new(0, 300, 0, 24) })
	txt(window, { Text = "Painel principal", TextSize = 12, TextColor3 = C.Muted, Position = UDim2.fromOffset(216, 32), Size = UDim2.new(0, 300, 0, 16) })

	local searchBtn = makeIconButton(window, UDim2.new(1, -258, 0, 12), UDim2.fromOffset(32, 32), function(b)
		new("Frame", { Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(11, 11), BackgroundTransparency = 1, Parent = b }, { corner(6), outline(C.Knob, 1.6) })
		new("Frame", { Position = UDim2.fromOffset(18, 17), Size = UDim2.fromOffset(7, 2), Rotation = 45, BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = b })
	end)

	local saveBtn = makeIconButton(window, UDim2.new(1, -220, 0, 12), UDim2.fromOffset(96, 32), function(b)
		new("Frame", { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Parent = b }, { corner(2), outline(C.Knob, 1.6) })
		new("Frame", { Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(8, 5), BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = b })
	end)
	local saveText = txt(saveBtn, { Text = "Salvar", TextSize = 13, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -34, 1, 0) })

	local configBtn = makeIconButton(window, UDim2.new(1, -120, 0, 12), UDim2.fromOffset(32, 32), function(b)
		new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Parent = b }, { corner(8), outline(C.Knob, 2) })
		new("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = b }, { corner(4) })
	end)

	local minimizeBtn = makeIconButton(window, UDim2.new(1, -82, 0, 12), UDim2.fromOffset(32, 32), function(b)
		new("Frame", { Position = UDim2.fromOffset(11, 15), Size = UDim2.fromOffset(10, 2), BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = b })
	end)

	local closeBtn = makeIconButton(window, UDim2.new(1, -44, 0, 12), UDim2.fromOffset(32, 32), function(b)
		new("Frame", { Position = UDim2.fromOffset(9, 15), Size = UDim2.fromOffset(14, 2), Rotation = 45, BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = b })
		new("Frame", { Position = UDim2.fromOffset(9, 15), Size = UDim2.fromOffset(14, 2), Rotation = -45, BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = b })
	end)

	-- Conteúdo e abas
	local content = new("Frame", {
		Position = UDim2.fromOffset(216, HEAD_H + 16), Size = UDim2.new(1, -232, 1, -(HEAD_H + 32)),
		BackgroundTransparency = 1, Parent = window,
	})

	local tabButtons, tabGradients, pages = {}, {}, {}
	for _, name in ipairs(TAB_NAMES) do
		pages[name] = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = content })
	end

	local function setTab(name)
		for tabName, btn in pairs(tabButtons) do
			local active = tabName == name
			btn.BackgroundTransparency = active and 0 or 1
			btn.TextColor3 = active and C.Text or C.Sub
			tabGradients[tabName].Enabled = active
			pages[tabName].Visible = active
		end
		headerTitle.Text = name
	end

	for i, name in ipairs(TAB_NAMES) do
		local btn = new("TextButton", {
			Position = UDim2.fromOffset(16, 116 + (i - 1) * 46), Size = UDim2.new(1, -32, 0, 38),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, AutoButtonColor = false,
			Text = name, TextSize = 14, Font = Enum.Font.GothamMedium, TextColor3 = C.Sub,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = sidebar,
		}, { corner(10), new("UIPadding", { PaddingLeft = UDim.new(0, 14) }) })
		local grad = gradient()
		grad.Enabled = false
		grad.Parent = btn
		tabButtons[name] = btn
		tabGradients[name] = grad
		onClick(btn, function()
			setTab(name)
		end)
	end

	-- Bloco do servidor (rodapé da lateral)
	local serverBox = new("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.new(1, -32, 0, 100), BackgroundColor3 = C.Card, Parent = sidebar,
	}, { corner(12), outline() })
	txt(serverBox, { Text = "Servidor", TextSize = 13, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 18) })
	new("Frame", { Position = UDim2.fromOffset(14, 38), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = serverBox }, { corner(4) })
	txt(serverBox, { Text = "Online · Região Brasil", TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(28, 34), Size = UDim2.new(1, -40, 0, 16) })
	local serverPlayers = txt(serverBox, { Text = "", TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(14, 58), Size = UDim2.new(1, -28, 0, 16) })
	txt(serverBox, { Text = "Build estável · v1.2.0", TextSize = 11, TextColor3 = C.Muted, Position = UDim2.fromOffset(14, 78), Size = UDim2.new(1, -28, 0, 16) })

	-- Ações do cabeçalho
	onClick(searchBtn, function()
		UI.searchInput:CaptureFocus()
	end)

	onClick(saveBtn, function()
		-- Salvar Vexlora.Settings no seu sistema de dados (DataStore ou outro) fica a seu critério.
		saveText.Text = "Salvo ✓"
		task.delay(1.2, function()
			saveText.Text = "Salvar"
		end)
	end)

	onClick(configBtn, function()
		-- Abrir painel completo de configurações (a implementar)
	end)

	local minimized = false
	onClick(minimizeBtn, function()
		minimized = not minimized
		window.Size = UDim2.fromOffset(WIN_W, minimized and HEAD_H or WIN_H)
		sidebar.Visible = not minimized
		content.Visible = not minimized
	end)

	onClick(closeBtn, function()
		UI.menu.Enabled = false
	end)

	-- Página Main
	local main = pages.Main
	local leftCol = new("Frame", { Size = UDim2.new(0, 258, 1, 0), BackgroundTransparency = 1, Parent = main })
	local rightCol = new("Frame", { Position = UDim2.new(0, 270, 0, 0), Size = UDim2.new(0, 258, 1, 0), BackgroundTransparency = 1, Parent = main })

	-- Welcome: perfil com nome oculto
	local welcome = card(leftCol, "Welcome", "Bem-vindo de volta.", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 130))

	local avatar = new("Frame", { Position = UDim2.fromOffset(14, 56), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = C.Input, Parent = welcome }, { corner(20), outline(C.Accent, 2) })
	new("Frame", { Position = UDim2.fromOffset(13, 8), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.Off, BorderSizePixel = 0, Parent = avatar }, { corner(7) })
	new("Frame", { Position = UDim2.fromOffset(9, 24), Size = UDim2.fromOffset(22, 12), BackgroundColor3 = C.Off, BorderSizePixel = 0, Parent = avatar }, { corner(6) })

	local nameLabel = txt(welcome, { Text = "***", TextSize = 16, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(66, 54), Size = UDim2.new(1, -120, 0, 20) })
	local subLabel = txt(welcome, { Text = "Roblox · nome oculto", TextSize = 11, TextColor3 = C.Muted, Position = UDim2.fromOffset(66, 76), Size = UDim2.new(1, -120, 0, 14) })

	local eyeBtn = new("TextButton", {
		Position = UDim2.new(1, -42, 0, 56), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.Input,
		AutoButtonColor = false, Text = "", Parent = welcome,
	}, { corner(8), outline() })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 10), BackgroundTransparency = 1, Parent = eyeBtn }, { corner(6), outline(C.Knob, 1.5) })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = eyeBtn }, { corner(2) })
	local slash = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 2), Rotation = -35, BackgroundColor3 = C.Knob, BorderSizePixel = 0, Parent = eyeBtn })

	local revealed = false
	onClick(eyeBtn, function()
		revealed = not revealed
		slash.Visible = not revealed
		nameLabel.Text = revealed and player.DisplayName or "***"
		subLabel.Text = revealed and ("Roblox · @" .. player.Name) or "Roblox · nome oculto"
	end)

	new("Frame", { Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = welcome })
	txt(welcome, { Text = "Players no server", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(14, 108), Size = UDim2.new(0.6, 0, 0, 16) })
	local playersLabel = txt(welcome, { Text = "", TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -114, 0, 108), Size = UDim2.fromOffset(100, 16) })

	local function updatePlayers()
		local text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
		playersLabel.Text = text
		serverPlayers.Text = "Jogadores: " .. text
	end
	track(Players.PlayerAdded:Connect(updatePlayers))
	track(Players.PlayerRemoving:Connect(updatePlayers))
	updatePlayers()

	-- Status
	local status = card(leftCol, "Status", "Resumo da sua conexão.", UDim2.fromOffset(0, 142), UDim2.new(1, 0, 0, 116))
	local connectionLabel = statusRow(status, 50, "Conexão", "Estável")
	statusRow(status, 70, "Servidor", "Online")
	statusRow(status, 90, "Região", "Brasil")

	-- Desempenho
	local perf = card(leftCol, "Desempenho", "Medições ao vivo.", UDim2.fromOffset(0, 270), UDim2.new(1, 0, 0, 114))
	txt(perf, { Text = "FPS", TextSize = 11, TextColor3 = C.Muted, Position = UDim2.fromOffset(14, 48), Size = UDim2.fromOffset(60, 14) })
	local fpsLabel = txt(perf, { Text = "--", TextSize = 20, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(100, 24) })
	txt(perf, { Text = "Ping", TextSize = 11, TextColor3 = C.Muted, Position = UDim2.fromOffset(130, 48), Size = UDim2.fromOffset(60, 14) })
	local pingLabel = txt(perf, { Text = "--", TextSize = 20, Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(130, 62), Size = UDim2.fromOffset(100, 24) })

	local graph = new("Frame", { Position = UDim2.fromOffset(14, 92), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1, Parent = perf })
	local bars = {}
	for i = 1, 30 do
		bars[i] = new("Frame", {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, (i - 1) * 7.5, 1, 0),
			Size = UDim2.fromOffset(5, 2), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = graph,
		}, { corner(2) })
	end

	-- Função rápida
	local rightCard = card(rightCol, "Função rápida", "Ajustes usados com frequência.", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, 0))

	local fpsOverlay = txt(UI.menu, {
		Text = "0 FPS", TextSize = 12, Font = Enum.Font.GothamBold,
		Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(80, 18), Visible = Vexlora.Settings.showFps,
	})

	toggleRow(rightCard, 56, "Modo rápido", "Reduz efeitos visuais para ganhar desempenho.", Vexlora.Settings.quickMode, function(on)
		Vexlora.Settings.quickMode = on
	end)
	toggleRow(rightCard, 110, "Mostrar FPS", "Exibe o contador de quadros no canto da tela.", Vexlora.Settings.showFps, function(on)
		Vexlora.Settings.showFps = on
		fpsOverlay.Visible = on
	end)

	new("Frame", { Position = UDim2.fromOffset(14, 152), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = rightCard })

	slider(rightCard, 172, "Volume", Vexlora.Settings.volume, function(v)
		Vexlora.Settings.volume = v
	end)
	slider(rightCard, 232, "Sensibilidade", Vexlora.Settings.sensitivity, function(v)
		Vexlora.Settings.sensitivity = v
	end)

	local applyHint = txt(rightCard, {
		Text = "As alterações são salvas automaticamente.", TextSize = 10, TextColor3 = C.Muted,
		Position = UDim2.new(0, 14, 1, -62), Size = UDim2.new(1, -28, 0, 14),
	})
	local applyBtn = new("TextButton", {
		Position = UDim2.new(1, -110, 1, -42), Size = UDim2.fromOffset(96, 30),
		BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "Aplicar",
		TextColor3 = C.Text, TextSize = 13, Font = Enum.Font.GothamBold, Parent = rightCard,
	}, { corner(10), gradient() })
	onClick(applyBtn, function()
		-- Aplicar Vexlora.Settings aos módulos do kit (a implementar)
		applyHint.Text = "Configurações aplicadas."
	end)

	-- FPS, ping e gráfico (atualiza a cada segundo)
	local frameCount = 0
	track(RunService.RenderStepped:Connect(function()
		frameCount += 1
	end))

	task.spawn(function()
		local history = {}
		while Vexlora.Running do
			task.wait(1)
			local fps = frameCount
			frameCount = 0

			table.insert(history, fps)
			if #history > 30 then
				table.remove(history, 1)
			end

			fpsLabel.Text = tostring(fps)
			fpsOverlay.Text = fps .. " FPS"

			local ping = math.floor(player:GetNetworkPing() * 1000)
			pingLabel.Text = ping .. " ms"
			connectionLabel.Text = ping < 150 and "Estável" or "Instável"

			for i, bar in ipairs(bars) do
				local v = history[i] or 0
				bar.Size = UDim2.fromOffset(5, math.max(2, math.min(16, v / 60 * 16)))
			end
		end
	end)

	setTab("Main")
end

--// ==================== ETAPAS DE CARREGAMENTO ====================
-- Cada etapa executa trabalho real. Se uma falhar, o menu não é exibido.
local Steps = {
	{
		name = "Temas",
		run = function()
			for key, value in pairs(C) do
				assert(typeof(value) == "Color3", "cor inválida: " .. key)
			end
		end,
	},
	{
		name = "Componentes",
		run = function()
			assert(type(card) == "function" and type(switch) == "function" and type(slider) == "function", "componentes ausentes")
		end,
	},
	{
		name = "Configurações",
		run = function()
			local defaults = { quickMode = true, showFps = false, volume = 0.7, sensitivity = 0.5 }
			for key, value in pairs(defaults) do
				if Vexlora.Settings[key] == nil then
					Vexlora.Settings[key] = value
				end
			end
		end,
	},
	{
		name = "Main",
		run = buildMenu,
	},
}

local function renderSteps(done)
	local parts = {}
	for i, step in ipairs(Steps) do
		table.insert(parts, (i <= done and "✓ " or "") .. step.name)
	end
	UI.stepsLabel.Text = table.concat(parts, "   ")
end

buildLoader()
renderSteps(0)

task.spawn(function()
	local total = #Steps
	for i, step in ipairs(Steps) do
		UI.statusLabel.Text = "Carregando " .. step.name .. "..."
		local ok, err = pcall(step.run)
		if not ok then
			UI.statusLabel.Text = "Erro em " .. step.name
			UI.statusLabel.TextColor3 = C.Error
			warn("[Vexlora] " .. tostring(err))
			return
		end
		TweenService:Create(UI.barFill, TweenInfo.new(0.35), { Size = UDim2.fromScale(i / total, 1) }):Play()
		UI.percentLabel.Text = math.floor(i / total * 100) .. "%"
		renderSteps(i)
		task.wait(0.2)
	end

	-- Só chega aqui quando todas as etapas terminaram
	UI.percentLabel.Text = "100%"
	UI.statusLabel.Text = "Tudo carregado"
	task.wait(0.4)
	UI.loader:Destroy()
	UI.menu.Enabled = true
end)

--// ==================== API ====================
function Vexlora.Destroy()
	Vexlora.Running = false
	for _, connection in ipairs(Vexlora.Connections) do
		connection:Disconnect()
	end
	table.clear(Vexlora.Connections)
	if UI.loader then
		UI.loader:Destroy()
	end
	if UI.menu then
		UI.menu:Destroy()
	end
end

return Vexlora

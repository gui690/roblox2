-- OptionsMenu: tela de OPÇÕES (tecla N ou botão ⚙). As opções ficam em src/shared/Options.luau.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Options = require(Shared:WaitForChild("Options"))
local Net = require(Shared:WaitForChild("Net"))
local UI = require(script.Parent:WaitForChild("UI"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local make, corner, stroke = UI.make, UI.corner, UI.stroke
local FONT = UI.FONT
local player = Players.LocalPlayer
local SetOption = Net.Get("SetOption")

local ON = Color3.fromRGB(80, 200, 110)
local OFF = Color3.fromRGB(70, 70, 85)
local ROW_HEIGHT = 70

local OptionsMenu = {}

local window = make("Frame", {
	Name = "Opcoes",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(520, 80 + #Options.Order * (ROW_HEIGHT + 8) + 12),
	BackgroundColor3 = Color3.fromRGB(14, 14, 22),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 10,
	Parent = Hud.Gui,
}, {
	corner(16),
	stroke(Color3.fromRGB(180, 180, 200), 2),
})
local uiScale = make("UIScale", { Parent = window })

make("TextLabel", {
	Position = UDim2.fromOffset(24, 12),
	Size = UDim2.new(1, -100, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "⚙ OPÇÕES",
	ZIndex = 11,
	Parent = window,
})

local closeButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 12),
	Size = UDim2.fromOffset(40, 40),
	BackgroundColor3 = Color3.fromRGB(60, 30, 40),
	Font = FONT,
	TextSize = 20,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "X",
	ZIndex = 11,
	Parent = window,
}, { corner(10) })

-- Uma linha com interruptor para cada opção
local switches: { [string]: TextButton } = {}
for i, id in Options.Order do
	local def = Options.List[id]
	local row = make("Frame", {
		Position = UDim2.fromOffset(20, 64 + (i - 1) * (ROW_HEIGHT + 8)),
		Size = UDim2.new(1, -40, 0, ROW_HEIGHT),
		BackgroundColor3 = Color3.fromRGB(26, 26, 38),
		ZIndex = 11,
		Parent = window,
	}, { corner(10) })
	make("TextLabel", {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -130, 0, 22),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.new(1, 1, 1),
		Text = def.Label,
		ZIndex = 12,
		Parent = row,
	})
	make("TextLabel", {
		Position = UDim2.fromOffset(14, 36),
		Size = UDim2.new(1, -130, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(170, 170, 190),
		Text = def.Description,
		ZIndex = 12,
		Parent = row,
	})
	local switch = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = OFF,
		Font = FONT,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		ZIndex = 12,
		Parent = row,
	}, { corner(18) })
	switch.Activated:Connect(function()
		Effects.Play("Clique")
		SetOption:FireServer(id, not Options.Get(player, id))
	end)
	switches[id] = switch
end

local function refresh()
	for id, switch in switches do
		local on = Options.Get(player, id)
		switch.Text = if on then "LIGADO" else "DESLIGADO"
		switch.BackgroundColor3 = if on then ON else OFF
	end
end
for _, id in Options.Order do
	player:GetAttributeChangedSignal("Opt_" .. id):Connect(refresh)
end
refresh()

-- Botão no canto da tela
local openButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 208),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = Color3.fromRGB(35, 35, 45),
	BackgroundTransparency = 0.1,
	Font = FONT,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(220, 220, 235),
	Text = "⚙ Opções (N)",
	Parent = Hud.Gui,
}, { corner(10), stroke(Color3.fromRGB(180, 180, 200)) })

closeButton.Activated:Connect(function()
	window.Visible = false
end)

-- Ajusta o tamanho em telas pequenas (celular)
local function rescale()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local scale = math.min(1, (viewport.X - 20) / window.Size.X.Offset, (viewport.Y - 20) / window.Size.Y.Offset)
	uiScale.Scale = math.max(0.3, scale)
end
rescale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
end

-- API (igual às outras telas)
local onOpen: (() -> ())? = nil

function OptionsMenu.SetVisible(visible: boolean)
	window.Visible = visible
	if visible and onOpen then
		onOpen()
	end
end

function OptionsMenu.IsVisible(): boolean
	return window.Visible
end

function OptionsMenu.Toggle()
	OptionsMenu.SetVisible(not window.Visible)
end

function OptionsMenu.OnOpen(callback: () -> ())
	onOpen = callback
end

openButton.Activated:Connect(function()
	Effects.Play("Clique")
	OptionsMenu.Toggle()
end)

return OptionsMenu

-- ShopMenu: tela da LOJA (Game Passes e pacotes de giros). Abre com L ou com o botão 🛒.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Shop = require(Shared:WaitForChild("Shop"))
local Net = require(Shared:WaitForChild("Net"))
local UI = require(script.Parent:WaitForChild("UI"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local make, corner, stroke = UI.make, UI.corner, UI.stroke
local FONT = UI.FONT
local player = Players.LocalPlayer
local Buy = Net.Get("Buy")
local IS_STUDIO = RunService:IsStudio()

local ShopMenu = {}

---------------------------------------------------------------------------
-- Janela

local window = make("Frame", {
	Name = "Loja",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(760, 530),
	BackgroundColor3 = Color3.fromRGB(14, 14, 22),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 10,
	Parent = Hud.Gui,
}, {
	corner(16),
	stroke(Color3.fromRGB(255, 200, 60), 2),
})
local uiScale = make("UIScale", { Parent = window })

make("TextLabel", {
	Position = UDim2.fromOffset(24, 12),
	Size = UDim2.new(1, -100, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "🛒 LOJA",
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

local function sectionTitle(text: string, y: number)
	make("TextLabel", {
		Position = UDim2.fromOffset(24, y),
		Size = UDim2.new(1, -48, 0, 24),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(220, 220, 235),
		Text = text,
		ZIndex = 11,
		Parent = window,
	})
end

local function row(y: number, height: number): Frame
	return make("Frame", {
		Position = UDim2.fromOffset(20, y),
		Size = UDim2.new(1, -40, 0, height),
		BackgroundTransparency = 1,
		ZIndex = 11,
		Parent = window,
	}, {
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

sectionTitle("GAME PASSES  •  compre uma vez, vale para sempre", 58)
local passRow = row(88, 220)
sectionTitle("GIROS DA ROLETA", 322)
local productRow = row(352, 160)

---------------------------------------------------------------------------
-- Cards

type Card = { Frame: Frame, Button: TextButton, Price: string? }
local passCards: { [string]: Card } = {}

local function makeCard(item, order: number, width: number, height: number, parent: Instance, onClick: () -> ()): Card
	local frame = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Color3.fromRGB(28, 28, 40),
		ZIndex = 12,
		Parent = parent,
	}, { corner(12), stroke(item.Color, 2) })
	make("TextLabel", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 40),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		Text = item.Icon,
		ZIndex = 13,
		Parent = frame,
	})
	make("TextLabel", {
		Position = UDim2.fromOffset(8, 50),
		Size = UDim2.new(1, -16, 0, 24),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = item.Color,
		Text = item.Name,
		ZIndex = 13,
		Parent = frame,
	})
	make("TextLabel", {
		Position = UDim2.fromOffset(10, 78),
		Size = UDim2.new(1, -20, 1, -128),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromRGB(210, 210, 225),
		Text = item.Description,
		ZIndex = 13,
		Parent = frame,
	})
	local button = make("TextButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 38),
		BackgroundColor3 = Color3.fromRGB(40, 150, 70),
		Font = FONT,
		TextSize = 16,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "Comprar",
		ZIndex = 13,
		Parent = frame,
	}, { corner(8) })
	button.Activated:Connect(function()
		if button.Active then
			Effects.Play("Clique")
			onClick()
		end
	end)
	return { Frame = frame, Button = button, Price = nil }
end

-- Busca o preço no Roblox (em segundo plano)
local function loadPrice(card: Card, id: number, infoType: Enum.InfoType, onLoaded: () -> ())
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(id, infoType)
		end)
		if ok and info and info.PriceInRobux then
			card.Price = "R$ " .. tostring(info.PriceInRobux)
		end
		onLoaded()
	end)
end

local function setUnconfigured(card: Card)
	-- No Studio mostramos o card para você lembrar de configurar; no jogo publicado ele some
	card.Frame.Visible = IS_STUDIO
	card.Button.Active = false
	card.Button.AutoButtonColor = false
	card.Button.BackgroundColor3 = Color3.fromRGB(70, 70, 85)
	card.Button.TextSize = 13
	card.Button.Text = "ID não configurado"
end

local function refreshPass(key: string)
	local card = passCards[key]
	local pass = Shop.Passes[key]
	if pass.Id == 0 then
		setUnconfigured(card)
		return
	end
	if player:GetAttribute("Pass_" .. key) then
		card.Button.Active = false
		card.Button.AutoButtonColor = false
		card.Button.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
		card.Button.Text = "✔ Comprado"
	else
		card.Button.Active = true
		card.Button.AutoButtonColor = true
		card.Button.BackgroundColor3 = Color3.fromRGB(40, 150, 70)
		card.Button.Text = card.Price or "Comprar"
	end
end

for i, key in Shop.PassOrder do
	local pass = Shop.Passes[key]
	local card = makeCard(pass, i, 170, 220, passRow, function()
		Buy:FireServer("Pass", key)
	end)
	passCards[key] = card
	player:GetAttributeChangedSignal("Pass_" .. key):Connect(function()
		refreshPass(key)
	end)
	refreshPass(key)
	if pass.Id ~= 0 then
		loadPrice(card, pass.Id, Enum.InfoType.GamePass, function()
			refreshPass(key)
		end)
	end
end

local productCards: { [string]: Card } = {}
for i, key in Shop.ProductOrder do
	local product = Shop.Products[key]
	local card = makeCard(product, i, 345, 160, productRow, function()
		Buy:FireServer("Product", key)
	end)
	productCards[key] = card
	if product.Id == 0 then
		setUnconfigured(card)
	else
		loadPrice(card, product.Id, Enum.InfoType.Product, function()
			card.Button.Text = card.Price or "Comprar"
		end)
	end
end

-- Esconde itens de sorte/giros onde o Roblox proíbe vender itens aleatórios
task.spawn(function()
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local restricted = not ok or info.ArePaidRandomItemsRestricted
	if not restricted then
		return
	end
	for key, card in passCards do
		if Shop.Passes[key].RandomItems then
			card.Frame.Visible = false
		end
	end
	for key, card in productCards do
		if Shop.Products[key].RandomItems then
			card.Frame.Visible = false
		end
	end
end)

---------------------------------------------------------------------------
-- Botão no canto da tela

local openButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 64),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = Color3.fromRGB(60, 45, 10),
	BackgroundTransparency = 0.1,
	Font = FONT,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(255, 215, 80),
	Text = "🛒 Loja (L)",
	Parent = Hud.Gui,
}, { corner(10), stroke(Color3.fromRGB(255, 200, 60)) })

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

---------------------------------------------------------------------------
-- API

local onOpen: (() -> ())? = nil

function ShopMenu.SetVisible(visible: boolean)
	window.Visible = visible
	if visible and onOpen then
		onOpen()
	end
end

function ShopMenu.IsVisible(): boolean
	return window.Visible
end

function ShopMenu.Toggle()
	ShopMenu.SetVisible(not window.Visible)
end

-- Chamado quando a loja abre (usado para fechar a tela de Poderes)
function ShopMenu.OnOpen(callback: () -> ())
	onOpen = callback
end

openButton.Activated:Connect(function()
	Effects.Play("Clique")
	ShopMenu.Toggle()
end)

return ShopMenu

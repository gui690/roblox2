-- PowerMenu: tela de PODERES com a roleta (girar) e a coleção (equipar).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Shop = require(Shared:WaitForChild("Shop"))
local Net = require(Shared:WaitForChild("Net"))
local UI = require(script.Parent:WaitForChild("UI"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Effects = require(script.Parent:WaitForChild("Effects"))

-- Som do resultado de cada raridade
local RESULT_SOUND = {
	["Comum"] = "Acerto",
	["Raro"] = "Choque",
	["Épico"] = "Escudo",
	["Lendário"] = "Vitoria",
}

local make, corner, stroke = UI.make, UI.corner, UI.stroke
local FONT = UI.FONT
local player = Players.LocalPlayer

local SpinRemote = Net.Get("Spin")
local SelectPower = Net.Get("SelectPower")

local ROULETTE_TIME = 2.3 -- segundos (o servidor espera 2.5s entre giros)

local PowerMenu = {}

local function rarityOf(id: string)
	return Powers.Rarities[Powers.List[id].Rarity]
end

-- Chance de tirar este poder específico (chance da raridade dividida entre os poderes dela)
local function chanceText(id: string): string
	local rarityName = Powers.List[id].Rarity
	local count = 0
	for _, other in Powers.Order do
		if Powers.List[other].Rarity == rarityName then
			count += 1
		end
	end
	local chances = Powers.GetChances(Shop.LuckMultiplier(player)) -- com o passe de sorte, se tiver
	local chance = chances[rarityName] / math.max(1, count)
	return (string.format("%.2f", chance):gsub("%.?0+$", ""):gsub("%.", ","))
end

---------------------------------------------------------------------------
-- Janela

local window = make("Frame", {
	Name = "Poderes",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(920, 500),
	BackgroundColor3 = Color3.fromRGB(14, 14, 22),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 10,
	Parent = Hud.Gui,
}, {
	corner(16),
	stroke(Color3.fromRGB(160, 120, 255), 2),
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
	Text = "🎲 PODERES",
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

-- Lado esquerdo: roleta ---------------------------------------------------

local left = make("Frame", {
	Position = UDim2.fromOffset(20, 60),
	Size = UDim2.fromOffset(320, 420),
	BackgroundColor3 = Color3.fromRGB(24, 24, 36),
	ZIndex = 11,
	Parent = window,
}, { corner(12) })

local rouletteBox = make("Frame", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.new(1, -20, 0, 120),
	BackgroundColor3 = Color3.fromRGB(10, 10, 16),
	ZIndex = 12,
	Parent = left,
}, { corner(10) })
local rouletteStroke = make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(80, 80, 100), Parent = rouletteBox })
local rouletteScale = make("UIScale", { Parent = rouletteBox })

local rouletteName = make("TextLabel", {
	Position = UDim2.fromOffset(8, 14),
	Size = UDim2.new(1, -16, 0, 50),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "???",
	ZIndex = 13,
	Parent = rouletteBox,
})
local rouletteRarity = make("TextLabel", {
	Position = UDim2.fromOffset(8, 64),
	Size = UDim2.new(1, -16, 0, 22),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 18,
	TextColor3 = Color3.fromRGB(180, 180, 190),
	Text = "Gire para ganhar um poder!",
	ZIndex = 13,
	Parent = rouletteBox,
})
local rouletteInfo = make("TextLabel", {
	Position = UDim2.fromOffset(8, 88),
	Size = UDim2.new(1, -16, 0, 22),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 16,
	TextColor3 = Color3.fromRGB(120, 255, 140),
	Text = "",
	ZIndex = 13,
	Parent = rouletteBox,
})

local spinButton = make("TextButton", {
	Position = UDim2.fromOffset(10, 140),
	Size = UDim2.new(1, -20, 0, 56),
	BackgroundColor3 = Color3.fromRGB(120, 70, 255),
	Font = Enum.Font.GothamBlack,
	TextSize = 24,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "GIRAR",
	ZIndex = 12,
	Parent = left,
}, { corner(10) })

local function infoLine(y: number): TextLabel
	return make("TextLabel", {
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.new(1, -28, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(210, 210, 225),
		ZIndex = 12,
		Parent = left,
	})
end
local pityLabel = infoLine(204)
local freeLabel = infoLine(226)

-- Chances de cada raridade (o Roblox exige mostrar isso se vender giros)
local oddsTitle: TextLabel = make("TextLabel", {
	Position = UDim2.fromOffset(14, 254),
	Size = UDim2.new(1, -28, 0, 20),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Chances:",
	ZIndex = 12,
	Parent = left,
})
local oddsLabels: { [string]: TextLabel } = {}
for i, rarityName in Powers.RarityOrder do
	local label = infoLine(254 + i * 20)
	label.Font = FONT
	label.TextColor3 = Powers.Rarities[rarityName].Color
	oddsLabels[rarityName] = label
end

local function percent(value: number): string
	return (string.format("%.1f", value):gsub("%.0$", ""):gsub("%.", ","))
end

-- Mostra as chances reais deste jogador (o Roblox exige mostrar as chances de itens aleatórios)
local function refreshOdds()
	local luck = Shop.LuckMultiplier(player)
	local chances = Powers.GetChances(luck)
	for rarityName, label in oddsLabels do
		label.Text = ("  %s — %s%%"):format(rarityName, percent(chances[rarityName]))
	end
	oddsTitle.Text = if luck > 1 then "Chances (🍀 Sorte ativa):" else "Chances:"
end
refreshOdds()

local buyButton = make("TextButton", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -10),
	Size = UDim2.new(1, -20, 0, 40),
	BackgroundColor3 = Color3.fromRGB(40, 150, 70),
	Font = FONT,
	TextSize = 16,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "🛒 Mais giros e passes na Loja",
	ZIndex = 12,
	Parent = left,
}, { corner(10) })

-- Lado direito: coleção ---------------------------------------------------

local collectionTitle = make("TextLabel", {
	Position = UDim2.fromOffset(360, 60),
	Size = UDim2.fromOffset(540, 26),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "COLEÇÃO",
	ZIndex = 11,
	Parent = window,
})

local grid = make("ScrollingFrame", {
	Position = UDim2.fromOffset(360, 92),
	Size = UDim2.fromOffset(540, 388),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 11,
	Parent = window,
}, {
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(170, 186),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

type Card = { Frame: Frame, Button: TextButton, Lock: TextLabel }
local cards: { [string]: Card } = {}

for i, id in Powers.Order do
	local power = Powers.List[id]
	local rarity = rarityOf(id)
	local frame = make("Frame", {
		LayoutOrder = i,
		BackgroundColor3 = Color3.fromRGB(28, 28, 40),
		ZIndex = 12,
		Parent = grid,
	}, { corner(10) })
	make("UIStroke", { Name = "Borda", Thickness = 2, Color = rarity.Color, Parent = frame })
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = rarity.Color,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = frame,
	}, { corner(3) })
	make("TextLabel", {
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(1, -16, 0, 20),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 16,
		TextColor3 = power.Color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = power.Name,
		TextScaled = true,
		ZIndex = 13,
		Parent = frame,
	})
	make("TextLabel", {
		Position = UDim2.fromOffset(8, 30),
		Size = UDim2.new(1, -16, 0, 16),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 13,
		TextColor3 = rarity.Color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = ("%s • %s%%"):format(power.Rarity, chanceText(id)),
		Name = "Chance",
		ZIndex = 13,
		Parent = frame,
	})
	local lines = {}
	for _, key in Powers.Keys do
		table.insert(lines, ("[%s] %s"):format(key, power.Abilities[key].Name))
	end
	make("TextLabel", {
		Position = UDim2.fromOffset(8, 50),
		Size = UDim2.new(1, -16, 0, 80),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromRGB(210, 210, 225),
		Text = power.Description .. "\n" .. table.concat(lines, "\n"),
		ZIndex = 13,
		Parent = frame,
	})
	local button = make("TextButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 34),
		BackgroundColor3 = Color3.fromRGB(70, 70, 95),
		Font = FONT,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "Equipar",
		ZIndex = 13,
		Parent = frame,
	}, { corner(8) })
	-- Cobre o card quando o poder ainda não foi conquistado
	local lock = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(200, 200, 210),
		Text = "🔒",
		ZIndex = 14,
		Parent = frame,
	}, { corner(10) })

	button.Activated:Connect(function()
		if button.Active then
			Effects.Play("Clique")
		end
		SelectPower:FireServer(id)
	end)
	cards[id] = { Frame = frame, Button = button, Lock = lock }
end

---------------------------------------------------------------------------
-- Atualização

local spinning = false
local waitingServer = false -- pediu um giro e ainda não recebeu resposta
local requestNumber = 0

local function refresh()
	local owned = Powers.ParseOwned(player:GetAttribute("Owned"))
	local equipped = player:GetAttribute("Power")
	local count = 0
	for id, card in cards do
		local has = owned[id] == true
		if has then
			count += 1
		end
		card.Lock.Visible = not has
		card.Button.Active = has and id ~= equipped
		card.Button.AutoButtonColor = card.Button.Active
		if id == equipped then
			card.Button.Text = "✔ Equipado"
			card.Button.BackgroundColor3 = Color3.fromRGB(40, 140, 70)
		else
			card.Button.Text = "Equipar"
			card.Button.BackgroundColor3 = Color3.fromRGB(70, 70, 95)
		end
	end
	collectionTitle.Text = ("COLEÇÃO  (%d / %d)"):format(count, #Powers.Order)

	local spins = player:GetAttribute("Spins") or 0
	if not spinning then
		spinButton.Text = ("GIRAR  (%d)"):format(spins)
		spinButton.BackgroundColor3 = if spins > 0 then Color3.fromRGB(120, 70, 255) else Color3.fromRGB(60, 60, 75)
	end
	local pity = player:GetAttribute("Pity") or 0
	pityLabel.Text = ("⭐ Lendário garantido em %d giros"):format(math.max(1, Powers.Spin.PityLimit - pity))
end

for _, attribute in { "Owned", "Power", "Spins", "Pity" } do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
refresh()

-- Contagem do giro grátis
RunService.Heartbeat:Connect(function()
	if not window.Visible then
		return
	end
	local at = player:GetAttribute("FreeSpinAt")
	if at then
		local remaining = math.max(0, at - workspace:GetServerTimeNow())
		freeLabel.Text = ("🎁 Giro grátis em %d:%02d"):format(math.floor(remaining / 60), math.floor(remaining % 60))
	else
		freeLabel.Text = ""
	end
end)

local function showPower(id: string)
	local power = Powers.List[id]
	local rarity = rarityOf(id)
	rouletteName.Text = power.Name
	rouletteName.TextColor3 = power.Color
	rouletteRarity.Text = power.Rarity
	rouletteRarity.TextColor3 = rarity.Color
	rouletteStroke.Color = rarity.Color
end

-- Animação: os nomes passam rápido e vão desacelerando até parar no resultado
local function playRoulette(resultId: string, isNew: boolean, autoEquipped: boolean)
	rouletteInfo.Text = ""
	local steps = 22
	local elapsed = 0
	for i = 1, steps do
		local t = i / steps
		local delay = 0.03 + 0.17 * t * t -- começa rápido, termina devagar
		elapsed += delay
		showPower(if i == steps then resultId else Powers.Order[math.random(1, #Powers.Order)])
		Effects.Play("Tique", 0.8 + t * 0.6) -- fica mais agudo perto do fim
		task.wait(delay)
	end
	if elapsed < ROULETTE_TIME then
		task.wait(ROULETTE_TIME - elapsed)
	end

	showPower(resultId)
	rouletteScale.Scale = 1.15
	TweenService:Create(rouletteScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	local rarity = rarityOf(resultId)
	local rarityName = Powers.List[resultId].Rarity
	Effects.Play(RESULT_SOUND[rarityName] or "Acerto")
	if rarityName == "Épico" or rarityName == "Lendário" then
		-- brilho na roleta e na tela
		local flash = make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = rarity.Color,
			BackgroundTransparency = 0.2,
			ZIndex = 20,
			Parent = rouletteBox,
		}, { corner(10) })
		TweenService:Create(flash, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		task.delay(0.9, function()
			flash:Destroy()
		end)
		Effects.Shake(if rarityName == "Lendário" then 1.2 else 0.5)
	end
	if isNew then
		rouletteInfo.Text = if autoEquipped then "NOVO! (equipado)" else "NOVO! Equipe na coleção →"
		rouletteInfo.TextColor3 = Color3.fromRGB(120, 255, 140)
		local card = cards[resultId]
		if card then
			local border = card.Frame:FindFirstChild("Borda") :: UIStroke
			border.Thickness = 5
			task.delay(2, function()
				border.Thickness = 2
			end)
		end
	else
		rouletteInfo.Text = ("Repetido: +%d XP"):format(rarity.DuplicateXP)
		rouletteInfo.TextColor3 = Color3.fromRGB(255, 220, 80)
	end
end

Net.Get("SpinResult").OnClientEvent:Connect(function(id, isNew, autoEquipped)
	if not Powers.List[id] then
		return
	end
	waitingServer = false
	spinning = true
	spinButton.Text = "GIRANDO..."
	playRoulette(id, isNew, autoEquipped)
	spinning = false
	refresh()
end)

spinButton.Activated:Connect(function()
	if spinning then
		return
	end
	if (player:GetAttribute("Spins") or 0) <= 0 then
		Hud.Notify("Sem giros! Suba de nível, derrote o chefe ou espere o giro grátis.", Color3.fromRGB(200, 200, 200))
		return
	end
	Effects.Play("Clique")
	spinning = true
	waitingServer = true
	requestNumber += 1
	local thisRequest = requestNumber
	spinButton.Text = "GIRANDO..."
	SpinRemote:FireServer()
	-- Se o servidor recusar (ex.: clicou rápido demais), libera o botão
	task.delay(2, function()
		if waitingServer and requestNumber == thisRequest then
			waitingServer = false
			spinning = false
			refresh()
		end
	end)
end)

local onShopRequested: (() -> ())? = nil
buyButton.Activated:Connect(function()
	Effects.Play("Clique")
	if onShopRequested then
		onShopRequested()
	end
end)

-- Quando comprar o passe de sorte, atualiza as chances na tela
player:GetAttributeChangedSignal("Pass_Sorte"):Connect(function()
	refreshOdds()
	for id, card in cards do
		local label = card.Frame:FindFirstChild("Chance") :: TextLabel?
		if label then
			label.Text = ("%s • %s%%"):format(Powers.List[id].Rarity, chanceText(id))
		end
	end
end)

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

function PowerMenu.SetVisible(visible: boolean)
	window.Visible = visible
end

function PowerMenu.IsVisible(): boolean
	return window.Visible
end

-- Chamado quando o jogador clica para ir à loja
function PowerMenu.OnShopRequested(callback: () -> ())
	onShopRequested = callback
end

function PowerMenu.Toggle()
	window.Visible = not window.Visible
end

return PowerMenu

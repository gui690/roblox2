-- AchievementMenu: tela de CONQUISTAS e TÍTULOS. Abre com K ou com o botão 🏅.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Achievements = require(Shared:WaitForChild("Achievements"))
local Net = require(Shared:WaitForChild("Net"))
local UI = require(script.Parent:WaitForChild("UI"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local make, corner, stroke = UI.make, UI.corner, UI.stroke
local FONT = UI.FONT
local player = Players.LocalPlayer
local EquipTitle = Net.Get("EquipTitle")

local GREY = Color3.fromRGB(70, 70, 85)
local GOLD = Color3.fromRGB(255, 205, 60)

local AchievementMenu = {}

---------------------------------------------------------------------------
-- Janela

local window = make("Frame", {
	Name = "Conquistas",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(660, 520),
	BackgroundColor3 = Color3.fromRGB(14, 14, 22),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 10,
	Parent = Hud.Gui,
}, {
	corner(16),
	stroke(GOLD, 2),
})
local uiScale = make("UIScale", { Parent = window })

local header = make("TextLabel", {
	Position = UDim2.fromOffset(24, 12),
	Size = UDim2.new(1, -100, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "🏅 CONQUISTAS",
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

-- Título atual + botão para tirar
local titleBar = make("Frame", {
	Position = UDim2.fromOffset(20, 56),
	Size = UDim2.new(1, -40, 0, 40),
	BackgroundColor3 = Color3.fromRGB(30, 28, 40),
	ZIndex = 11,
	Parent = window,
}, { corner(10) })
local currentTitle = make("TextLabel", {
	Position = UDim2.fromOffset(14, 0),
	Size = UDim2.new(1, -160, 1, 0),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "",
	ZIndex = 12,
	Parent = titleBar,
})
local removeButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(130, 30),
	BackgroundColor3 = Color3.fromRGB(90, 40, 50),
	Font = FONT,
	TextSize = 13,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Tirar título",
	ZIndex = 12,
	Parent = titleBar,
}, { corner(8) })
removeButton.Activated:Connect(function()
	Effects.Play("Clique")
	EquipTitle:FireServer("")
end)

local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(20, 106),
	Size = UDim2.new(1, -40, 1, -120),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 11,
	Parent = window,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	make("UIPadding", { PaddingRight = UDim.new(0, 10) }),
})

---------------------------------------------------------------------------
-- Linhas

type Row = {
	Frame: Frame,
	Strip: Frame,
	Name: TextLabel,
	Desc: TextLabel,
	Fill: Frame,
	BarText: TextLabel,
	Status: TextLabel,
	Button: TextButton,
}
local rows: { [string]: Row } = {}

for i, id in Achievements.Order do
	local def = Achievements.List[id]
	local tierColor = Achievements.Tiers[def.Tier]
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, 78),
		BackgroundColor3 = Color3.fromRGB(26, 26, 38),
		LayoutOrder = i,
		ZIndex = 12,
		Parent = list,
	}, { corner(10) })
	local strip = make("Frame", {
		Size = UDim2.new(0, 6, 1, 0),
		BackgroundColor3 = tierColor,
		ZIndex = 13,
		Parent = frame,
	}, { corner(3) })

	local reward = {}
	if def.XP > 0 then
		table.insert(reward, ("+%d XP"):format(def.XP))
	end
	if def.Spins > 0 then
		table.insert(reward, ("+%d giro%s"):format(def.Spins, if def.Spins == 1 then "" else "s"))
	end
	if def.Title then
		local auraText = if def.Tier == "Mítico" then " + aura e auréola ✨" elseif def.Tier == "Ouro" then " + brilho ✨" else ""
		table.insert(reward, ("título «%s»%s"):format(def.Title, auraText))
	end

	local nameLabel = make("TextLabel", {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -190, 0, 20),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = tierColor,
		Text = ("%s  •  %s"):format(def.Name, def.Tier),
		ZIndex = 13,
		Parent = frame,
	})
	local desc = make("TextLabel", {
		Position = UDim2.fromOffset(18, 27),
		Size = UDim2.new(1, -190, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = Color3.fromRGB(210, 210, 225),
		Text = Achievements.Describe(id) .. "   (" .. table.concat(reward, ", ") .. ")",
		ZIndex = 13,
		Parent = frame,
	})
	local bar = make("Frame", {
		Position = UDim2.fromOffset(18, 50),
		Size = UDim2.new(1, -190, 0, 16),
		BackgroundColor3 = Color3.fromRGB(45, 45, 60),
		ZIndex = 13,
		Parent = frame,
	}, { corner(8) })
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = tierColor,
		ZIndex = 14,
		Parent = bar,
	}, { corner(8) })
	local barText = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 11,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.4,
		Text = "",
		ZIndex = 15,
		Parent = bar,
	})
	local status = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(150, 20),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.fromRGB(170, 170, 190),
		Text = "",
		ZIndex = 13,
		Parent = frame,
	})
	local button = make("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -8),
		Size = UDim2.fromOffset(150, 32),
		BackgroundColor3 = GREY,
		Font = FONT,
		TextSize = 13,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		Visible = false,
		ZIndex = 13,
		Parent = frame,
	}, { corner(8) })
	button.Activated:Connect(function()
		Effects.Play("Clique")
		EquipTitle:FireServer(id)
	end)

	rows[id] = {
		Frame = frame,
		Strip = strip,
		Name = nameLabel,
		Desc = desc,
		Fill = fill,
		BarText = barText,
		Status = status,
		Button = button,
	}
end

---------------------------------------------------------------------------
-- Botão no canto da tela

local openButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 160),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = Color3.fromRGB(55, 45, 15),
	BackgroundTransparency = 0.1,
	Font = FONT,
	TextSize = 15,
	TextColor3 = GOLD,
	Text = "🏅 Conquistas (K)",
	Parent = Hud.Gui,
}, { corner(10), stroke(GOLD) })

---------------------------------------------------------------------------
-- Atualização

local function refresh()
	local unlocked = Achievements.ParseUnlocked(player:GetAttribute("Achievements"))
	local equipped = player:GetAttribute("Title") or ""
	local done = 0
	for _, id in Achievements.Order do
		local def = Achievements.List[id]
		local row = rows[id]
		local progress = math.min(Achievements.Progress(player, id), def.Goal)
		local isUnlocked = unlocked[id] == true
		if isUnlocked then
			done += 1
			progress = def.Goal
		end
		row.Fill.Size = UDim2.fromScale(progress / def.Goal, 1)
		row.BarText.Text = ("%d / %d"):format(math.floor(progress), def.Goal)
		row.Frame.BackgroundColor3 = if isUnlocked then Color3.fromRGB(34, 34, 48) else Color3.fromRGB(24, 24, 34)
		row.Status.Text = if isUnlocked then "✔ Desbloqueada" else "🔒 Bloqueada"
		row.Status.TextColor3 = if isUnlocked then Color3.fromRGB(120, 255, 140) else Color3.fromRGB(150, 150, 170)

		row.Button.Visible = isUnlocked and def.Title ~= nil
		if row.Button.Visible then
			local inUse = equipped == id
			row.Button.Text = if inUse then "✔ Em uso" else "Usar título"
			row.Button.BackgroundColor3 = if inUse then GREY else Color3.fromRGB(160, 120, 30)
			row.Button.Active = not inUse
			row.Button.AutoButtonColor = not inUse
		end
	end
	header.Text = ("🏅 CONQUISTAS  (%d / %d)"):format(done, #Achievements.Order)

	local title, color = Achievements.GetTitle(player)
	if title then
		local aura = Achievements.GetAura(player)
		local auraText = if aura and aura.Halo then "  ✨ com aura" elseif aura then "  ✨ com brilho" else ""
		currentTitle.Text = ("Título em uso: «%s»%s"):format(title, auraText)
		currentTitle.TextColor3 = color or Color3.new(1, 1, 1)
	else
		currentTitle.Text = "Sem título. Desbloqueie conquistas para ganhar títulos!"
		currentTitle.TextColor3 = Color3.fromRGB(170, 170, 190)
	end
	removeButton.Visible = title ~= nil
end

local watched = table.clone(Achievements.WatchAttributes)
table.insert(watched, "Achievements")
table.insert(watched, "Title")
local queued = false
for _, attribute in watched do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		-- várias mudanças seguidas (ex.: ao entrar) viram uma atualização só
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				refresh()
			end)
		end
	end)
end
refresh()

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

function AchievementMenu.SetVisible(visible: boolean)
	window.Visible = visible
	if visible and onOpen then
		onOpen()
	end
end

function AchievementMenu.IsVisible(): boolean
	return window.Visible
end

function AchievementMenu.Toggle()
	AchievementMenu.SetVisible(not window.Visible)
end

-- Chamado quando a tela abre (usado para fechar as outras)
function AchievementMenu.OnOpen(callback: () -> ())
	onOpen = callback
end

openButton.Activated:Connect(function()
	Effects.Play("Clique")
	AchievementMenu.Toggle()
end)

return AchievementMenu

-- QuestMenu: tela das MISSÕES DIÁRIAS. Abre com M ou com o botão 📜.
-- Lê o Attribute "Quests" (JSON) que o QuestService atualiza.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Quests = require(Shared:WaitForChild("Quests"))
local Net = require(Shared:WaitForChild("Net"))
local UI = require(script.Parent:WaitForChild("UI"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local make, corner, stroke = UI.make, UI.corner, UI.stroke
local FONT = UI.FONT
local player = Players.LocalPlayer
local ClaimQuest = Net.Get("ClaimQuest")
local ClaimQuestBonus = Net.Get("ClaimQuestBonus")

local GOLD = Color3.fromRGB(255, 215, 80)
local GREEN = Color3.fromRGB(90, 200, 110)
local GREY = Color3.fromRGB(70, 70, 85)

local QuestMenu = {}

type QuestState = {
	Day: number,
	List: { { Id: string, Progress: number, Claimed: boolean } },
	BonusClaimed: boolean,
	Streak: number,
	ResetAt: number,
}
local state: QuestState? = nil

---------------------------------------------------------------------------
-- Janela

local window = make("Frame", {
	Name = "Missoes",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(560, 470),
	BackgroundColor3 = Color3.fromRGB(14, 14, 22),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 10,
	Parent = Hud.Gui,
}, {
	corner(16),
	stroke(Color3.fromRGB(120, 220, 140), 2),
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
	Text = "📜 MISSÕES DIÁRIAS",
	ZIndex = 11,
	Parent = window,
})

local timerLabel = make("TextLabel", {
	Position = UDim2.fromOffset(24, 48),
	Size = UDim2.new(1, -48, 0, 20),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(170, 170, 190),
	Text = "",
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

---------------------------------------------------------------------------
-- Linhas das missões

type Row = {
	Frame: Frame,
	Title: TextLabel,
	Reward: TextLabel,
	Fill: Frame,
	BarText: TextLabel,
	Button: TextButton,
}
local rows: { Row } = {}

local function makeButton(parent: Instance): TextButton
	return make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(120, 40),
		BackgroundColor3 = GREY,
		AutoButtonColor = true,
		Font = FONT,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		ZIndex = 12,
		Parent = parent,
	}, { corner(10) })
end

for i = 1, Quests.PerDay do
	local frame = make("Frame", {
		Position = UDim2.fromOffset(20, 78 + (i - 1) * 96),
		Size = UDim2.new(1, -40, 0, 86),
		BackgroundColor3 = Color3.fromRGB(26, 26, 38),
		ZIndex = 11,
		Parent = window,
	}, { corner(12), stroke(Color3.fromRGB(90, 90, 120)) })

	local title = make("TextLabel", {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -160, 0, 22),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		ZIndex = 12,
		Parent = frame,
	})
	local reward = make("TextLabel", {
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -160, 0, 18),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = GOLD,
		Text = "",
		ZIndex = 12,
		Parent = frame,
	})
	local bar = make("Frame", {
		Position = UDim2.fromOffset(14, 56),
		Size = UDim2.new(1, -160, 0, 18),
		BackgroundColor3 = Color3.fromRGB(45, 45, 60),
		ZIndex = 12,
		Parent = frame,
	}, { corner(9) })
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = GREEN,
		ZIndex = 13,
		Parent = bar,
	}, { corner(9) })
	local barText = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.5,
		Text = "",
		ZIndex = 14,
		Parent = bar,
	})
	local button = makeButton(frame)
	button.Activated:Connect(function()
		Effects.Play("Clique")
		ClaimQuest:FireServer(i)
	end)

	rows[i] = { Frame = frame, Title = title, Reward = reward, Fill = fill, BarText = barText, Button = button }
end

-- Bônus por completar todas
local bonusFrame = make("Frame", {
	Position = UDim2.fromOffset(20, 78 + Quests.PerDay * 96 + 4),
	Size = UDim2.new(1, -40, 0, 86),
	BackgroundColor3 = Color3.fromRGB(40, 32, 12),
	ZIndex = 11,
	Parent = window,
}, { corner(12), stroke(GOLD) })
local bonusTitle = make("TextLabel", {
	Position = UDim2.fromOffset(14, 10),
	Size = UDim2.new(1, -160, 0, 22),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = GOLD,
	Text = "🎁 Bônus: complete todas as missões",
	ZIndex = 12,
	Parent = bonusFrame,
})
local bonusInfo = make("TextLabel", {
	Position = UDim2.fromOffset(14, 34),
	Size = UDim2.new(1, -160, 0, 40),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 13,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextColor3 = Color3.fromRGB(230, 220, 190),
	Text = "",
	ZIndex = 12,
	Parent = bonusFrame,
})
local bonusButton = makeButton(bonusFrame)
bonusButton.Activated:Connect(function()
	Effects.Play("Clique")
	ClaimQuestBonus:FireServer()
end)

---------------------------------------------------------------------------
-- Botão no canto da tela (com aviso "!" quando há recompensa)

local openButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 112),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = Color3.fromRGB(20, 55, 30),
	BackgroundTransparency = 0.1,
	Font = FONT,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(150, 255, 170),
	Text = "📜 Missões (M)",
	Parent = Hud.Gui,
}, { corner(10), stroke(Color3.fromRGB(120, 220, 140)) })

local badge = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(2, 2),
	Size = UDim2.fromOffset(22, 22),
	BackgroundColor3 = Color3.fromRGB(230, 50, 60),
	Font = Enum.Font.GothamBlack,
	TextSize = 15,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "!",
	Visible = false,
	ZIndex = 3,
	Parent = openButton,
}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })

---------------------------------------------------------------------------
-- Atualização

local function setButton(button: TextButton, text: string, color: Color3, active: boolean)
	button.Text = text
	button.BackgroundColor3 = color
	button.Active = active
	button.AutoButtonColor = active
end

local function allClaimed(s: QuestState): boolean
	for _, quest in s.List do
		if not quest.Claimed then
			return false
		end
	end
	return #s.List > 0
end

local function bonusSpins(streak: number): number
	return Quests.Bonus.Spins + math.min(math.max(streak - 1, 0), Quests.Bonus.StreakMax)
end

local function refresh()
	local s = state
	local claimable = false
	for i, row in rows do
		local quest = s and s.List[i]
		local def = quest and Quests.Pool[quest.Id]
		row.Frame.Visible = def ~= nil
		if quest and def then
			local progress = math.min(quest.Progress, def.Goal)
			row.Title.Text = Quests.Describe(quest.Id)
			row.Reward.Text = Quests.RewardText(def.XP, def.Spins)
			row.Fill.Size = UDim2.fromScale(progress / def.Goal, 1)
			row.BarText.Text = ("%d / %d"):format(math.floor(progress), def.Goal)
			if quest.Claimed then
				setButton(row.Button, "✔ Feita", GREY, false)
				row.Fill.BackgroundColor3 = Color3.fromRGB(80, 110, 90)
			elseif progress >= def.Goal then
				setButton(row.Button, "Resgatar", GREEN, true)
				row.Fill.BackgroundColor3 = GREEN
				claimable = true
			else
				setButton(row.Button, "Em andamento", GREY, false)
				row.Fill.BackgroundColor3 = Color3.fromRGB(70, 150, 220)
			end
		end
	end

	if s then
		local streak = s.Streak or 0
		-- Se resgatar hoje, a sequência continua (o servidor confere de verdade)
		local nextStreak = if s.BonusClaimed then streak else streak + 1
		bonusInfo.Text = ("%s\n🔥 Sequência: %d dia%s (+1 giro por dia seguido, até +%d)"):format(
			Quests.RewardText(Quests.Bonus.XP, bonusSpins(if s.BonusClaimed then streak else nextStreak)),
			streak,
			if streak == 1 then "" else "s",
			Quests.Bonus.StreakMax
		)
		if s.BonusClaimed then
			setButton(bonusButton, "✔ Resgatado", GREY, false)
		elseif allClaimed(s) then
			setButton(bonusButton, "Resgatar", Color3.fromRGB(200, 150, 30), true)
			claimable = true
		else
			setButton(bonusButton, "Bloqueado", GREY, false)
		end
	else
		bonusInfo.Text = "Carregando..."
		setButton(bonusButton, "...", GREY, false)
	end
	bonusTitle.Text = "🎁 Bônus: complete todas as missões"
	badge.Visible = claimable
end

local function decode()
	local raw = player:GetAttribute("Quests")
	if typeof(raw) ~= "string" then
		state = nil
	else
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
		state = if ok and typeof(decoded) == "table" then decoded else nil
	end
	refresh()
end
player:GetAttributeChangedSignal("Quests"):Connect(decode)
decode()

-- Contagem regressiva até as novas missões
task.spawn(function()
	while true do
		local s = state
		if s and s.ResetAt then
			local left = math.max(0, math.floor(s.ResetAt - workspace:GetServerTimeNow()))
			timerLabel.Text = ("Novas missões em %02d:%02d:%02d"):format(left // 3600, (left % 3600) // 60, left % 60)
		else
			timerLabel.Text = ""
		end
		task.wait(1)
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

local onOpen: (() -> ())? = nil

function QuestMenu.SetVisible(visible: boolean)
	window.Visible = visible
	if visible and onOpen then
		onOpen()
	end
end

function QuestMenu.IsVisible(): boolean
	return window.Visible
end

function QuestMenu.Toggle()
	QuestMenu.SetVisible(not window.Visible)
end

-- Chamado quando a tela abre (usado para fechar as outras)
function QuestMenu.OnOpen(callback: () -> ())
	onOpen = callback
end

openButton.Activated:Connect(function()
	Effects.Play("Clique")
	QuestMenu.Toggle()
end)

return QuestMenu

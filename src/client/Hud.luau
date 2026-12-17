-- Hud: toda a interface criada por código (barra de energia, nível, habilidades,
-- tela de escolha de poder, avisos e números de dano).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))

local player = Players.LocalPlayer

local Hud = {}

local FONT = Enum.Font.GothamBold
local DARK = Color3.fromRGB(20, 20, 30)

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(radius: number?): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

local function stroke(color: Color3?, thickness: number?): UIStroke
	return make("UIStroke", { Color = color or Color3.new(1, 1, 1), Thickness = thickness or 1.5, Transparency = 0.6 })
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

---------------------------------------------------------------------------
-- Construção

local gui = make("ScreenGui", {
	Name = "PoderesHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Painel de status (canto superior esquerdo)
local status = make("Frame", {
	Name = "Status",
	Position = UDim2.fromOffset(16, 16),
	Size = UDim2.fromOffset(280, 92),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { corner(10), stroke() })

local powerLabel = make("TextLabel", {
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -24, 0, 22),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Sem poder",
	Parent = status,
})

local levelLabel = make("TextLabel", {
	Position = UDim2.fromOffset(12, 28),
	Size = UDim2.new(1, -24, 0, 16),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(200, 200, 220),
	Text = "Nível 1",
	Parent = status,
})

local function bar(y: number, color: Color3): (Frame, TextLabel)
	local back = make("Frame", {
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.new(1, -24, 0, 14),
		BackgroundColor3 = Color3.fromRGB(45, 45, 60),
		Parent = status,
	}, { corner(7) })
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		Parent = back,
	}, { corner(7) })
	local text = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 11,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.5,
		ZIndex = 2,
		Parent = back,
	})
	return fill, text
end

local energyFill, energyText = bar(50, Color3.fromRGB(80, 170, 255))
local xpFill, xpText = bar(70, Color3.fromRGB(255, 200, 60))

-- Botão para trocar de poder
local changeButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.2,
	Font = FONT,
	TextSize = 15,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Trocar Poder (P)",
	Parent = gui,
}, { corner(10), stroke() })

-- Barra de habilidades (embaixo, centro)
local hotbar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(4 * 92 + 3 * 10, 92),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

type Slot = { Button: TextButton, Name: TextLabel, Overlay: Frame, Timer: TextLabel, Key: string }
local slots: { Slot } = {}

local function makeSlot(key: string, order: number): Slot
	local button = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(92, 92),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.15,
		AutoButtonColor = true,
		Text = "",
		Parent = hotbar,
	}, { corner(12) })
	make("UIStroke", { Name = "Borda", Thickness = 2, Color = Color3.new(1, 1, 1), Parent = button })
	make("TextLabel", {
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.fromOffset(24, 20),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = key,
		ZIndex = 3,
		Parent = button,
	})
	local name = make("TextLabel", {
		Position = UDim2.new(0, 4, 0, 26),
		Size = UDim2.new(1, -8, 1, -30),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "-",
		ZIndex = 3,
		Parent = button,
	})
	local overlay = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		ZIndex = 4,
		Parent = button,
	}, { corner(12) })
	local timer = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 26,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
		Text = "",
		ZIndex = 5,
		Parent = button,
	})
	return { Button = button, Name = name, Overlay = overlay, Timer = timer, Key = key }
end

for i, key in Powers.Keys do
	table.insert(slots, makeSlot(key, i))
end
local awakenSlot = makeSlot(Powers.Awakening.Key, #Powers.Keys + 1)
awakenSlot.Name.Text = "Despertar"

-- Avisos (centro superior)
local notices = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 90),
	Size = UDim2.fromOffset(500, 200),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

-- Barra de vida do chefão (topo, centro). Aparece quando você está perto da arena.
local bossFrame = make("Frame", {
	Name = "Chefe",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(460, 60),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
local bossName = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 22,
	TextColor3 = Color3.fromRGB(255, 90, 110),
	TextStrokeTransparency = 0.3,
	Text = "Chefe",
	Parent = bossFrame,
})
local bossBack = make("Frame", {
	Position = UDim2.fromOffset(0, 30),
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundColor3 = Color3.fromRGB(40, 15, 20),
	Parent = bossFrame,
}, { corner(6), stroke(Color3.fromRGB(255, 90, 110), 2) })
local bossFill = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(220, 30, 60),
	Parent = bossBack,
}, { corner(6) })
local bossText = make("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 13,
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.4,
	ZIndex = 2,
	Parent = bossBack,
})
local bossState = game:GetService("ReplicatedStorage"):WaitForChild("Chefe", 30)

local function updateBossBar()
	if not bossState or not bossState:GetAttribute("Active") then
		bossFrame.Visible = false
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local center = bossState:GetAttribute("ArenaCenter") :: Vector3?
	local radius = bossState:GetAttribute("ArenaRadius") or 60
	local near = root ~= nil and center ~= nil and (root.Position - center).Magnitude <= radius * 2
	bossFrame.Visible = near
	if not near then
		return
	end
	local health = bossState:GetAttribute("Health") or 0
	local maxHealth = math.max(1, bossState:GetAttribute("MaxHealth") or 1)
	local enraged = bossState:GetAttribute("Enraged")
	bossName.Text = (bossState:GetAttribute("Name") or "Chefe") .. (if enraged then "  [FURIOSO]" else "")
	bossFill.Size = UDim2.fromScale(math.clamp(health / maxHealth, 0, 1), 1)
	bossFill.BackgroundColor3 = if enraged then Color3.fromRGB(255, 120, 20) else Color3.fromRGB(220, 30, 60)
	bossText.Text = ("%d / %d"):format(math.ceil(health), maxHealth)
end

-- Tela de escolha de poder
local picker = make("Frame", {
	Name = "EscolherPoder",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(4 * 190 + 3 * 14 + 40, 330),
	BackgroundColor3 = Color3.fromRGB(14, 14, 22),
	BackgroundTransparency = 0.08,
	Visible = false,
	ZIndex = 10,
	Parent = gui,
}, {
	corner(16),
	stroke(Color3.fromRGB(160, 120, 255), 2),
	make("UIScale", { Name = "Escala" }),
})

make("TextLabel", {
	Position = UDim2.fromOffset(0, 14),
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 28,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "ESCOLHA SEU PODER",
	ZIndex = 11,
	Parent = picker,
})

local cardsHolder = make("Frame", {
	Position = UDim2.fromOffset(20, 64),
	Size = UDim2.new(1, -40, 1, -84),
	BackgroundTransparency = 1,
	ZIndex = 11,
	Parent = picker,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local onPick: ((string) -> ())? = nil

for i, id in Powers.Order do
	local power = Powers.List[id]
	local card = make("TextButton", {
		LayoutOrder = i,
		Size = UDim2.new(0, 190, 1, 0),
		BackgroundColor3 = Color3.fromRGB(28, 28, 40),
		AutoButtonColor = true,
		Text = "",
		ZIndex = 12,
		Parent = cardsHolder,
	}, { corner(12), stroke(power.Color, 2) })
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = power.Color,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = card,
	}, { corner(4) })
	make("TextLabel", {
		Position = UDim2.fromOffset(10, 16),
		Size = UDim2.new(1, -20, 0, 26),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 19,
		TextColor3 = power.Color,
		Text = power.Name,
		TextWrapped = true,
		ZIndex = 13,
		Parent = card,
	})
	local lines = { power.Description, "" }
	for _, key in Powers.Keys do
		table.insert(lines, ("[%s] %s"):format(key, power.Abilities[key].Name))
	end
	make("TextLabel", {
		Position = UDim2.fromOffset(10, 48),
		Size = UDim2.new(1, -20, 1, -58),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(220, 220, 235),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = table.concat(lines, "\n"),
		ZIndex = 13,
		Parent = card,
	})
	card.Activated:Connect(function()
		if onPick then
			onPick(id)
		end
	end)
end

-- Ajusta o tamanho da tela de escolha em telas pequenas (celular)
local function rescalePicker()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local scale = math.min(1, (viewport.X - 20) / picker.Size.X.Offset, (viewport.Y - 20) / picker.Size.Y.Offset)
	local uiScale = picker:FindFirstChild("Escala") :: UIScale
	uiScale.Scale = math.max(0.3, scale)
end
rescalePicker()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescalePicker)
end

---------------------------------------------------------------------------
-- API

function Hud.SetPickerVisible(visible: boolean)
	picker.Visible = visible
end

function Hud.IsPickerVisible(): boolean
	return picker.Visible
end

function Hud.OnPowerPicked(callback: (string) -> ())
	onPick = callback
end

function Hud.OnChangePowerClicked(callback: () -> ())
	changeButton.Activated:Connect(callback)
end

function Hud.OnSlotClicked(callback: (string) -> ())
	for _, slot in slots do
		slot.Button.Activated:Connect(function()
			callback(slot.Key)
		end)
	end
	awakenSlot.Button.Activated:Connect(function()
		callback(awakenSlot.Key)
	end)
end

function Hud.Notify(text: string, color: Color3?)
	local label = make("TextLabel", {
		Size = UDim2.fromOffset(500, 30),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 22,
		TextColor3 = color or Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
		Text = text,
		Parent = notices,
	})
	task.delay(2.5, function()
		TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		Debris:AddItem(label, 0.6)
	end)
end

function Hud.DamageNumber(position: Vector3, amount: number, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.Position = position + Vector3.new(math.random() * 2 - 1, 0, math.random() * 2 - 1)
	anchor.Parent = workspace

	local billboard = make("BillboardGui", {
		Size = UDim2.fromOffset(120, 50),
		AlwaysOnTop = true,
		Parent = anchor,
	})
	local label = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = color,
		TextStrokeTransparency = 0,
		Text = tostring(amount),
		Parent = billboard,
	})
	TweenService:Create(anchor, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Position = anchor.Position + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.9)
end

-- Atualiza textos quando o poder muda
local function refreshPower()
	local power = Powers.List[player:GetAttribute("Power") or ""]
	if not power then
		powerLabel.Text = "Sem poder"
		powerLabel.TextColor3 = Color3.new(1, 1, 1)
		for _, slot in slots do
			slot.Name.Text = "-"
		end
		return
	end
	powerLabel.Text = power.Name
	powerLabel.TextColor3 = power.Color
	for _, slot in slots do
		local ability = power.Abilities[slot.Key]
		slot.Name.Text = ability.Name
		local border = slot.Button:FindFirstChild("Borda") :: UIStroke
		border.Color = power.Color
	end
	local border = awakenSlot.Button:FindFirstChild("Borda") :: UIStroke
	border.Color = power.Color
end
player:GetAttributeChangedSignal("Power"):Connect(refreshPower)
refreshPower()

local function updateSlotCooldown(slot: Slot, total: number)
	local remaining = (player:GetAttribute("CD_" .. slot.Key) or 0) - serverNow()
	if remaining > 0 then
		slot.Overlay.Size = UDim2.fromScale(1, math.clamp(remaining / total, 0, 1))
		slot.Timer.Text = if remaining < 10 then string.format("%.1f", remaining) else tostring(math.floor(remaining))
	else
		slot.Overlay.Size = UDim2.fromScale(1, 0)
		slot.Timer.Text = ""
	end
end

-- Atualiza barras e cooldowns todo frame
RunService.RenderStepped:Connect(function()
	updateBossBar()
	local energy = player:GetAttribute("Energy") or 0
	energyFill.Size = UDim2.fromScale(math.clamp(energy / Powers.MaxEnergy, 0, 1), 1)
	energyText.Text = ("Energia %d / %d"):format(math.floor(energy), Powers.MaxEnergy)

	local level = player:GetAttribute("Level") or 1
	local xp = player:GetAttribute("XP") or 0
	local need = Powers.XpForLevel(level)
	xpFill.Size = UDim2.fromScale(math.clamp(xp / need, 0, 1), 1)
	xpText.Text = ("XP %d / %d"):format(math.floor(xp), need)
	levelLabel.Text = ("Nível %d%s"):format(level, if player:GetAttribute("Awakened") then "  •  DESPERTO" else "")

	local power = Powers.List[player:GetAttribute("Power") or ""]
	for _, slot in slots do
		local ability = power and power.Abilities[slot.Key]
		if ability then
			updateSlotCooldown(slot, ability.Cooldown)
			-- Escurece o nome se não houver energia
			slot.Name.TextTransparency = if energy >= ability.Energy then 0 else 0.6
		end
	end

	updateSlotCooldown(awakenSlot, Powers.Awakening.Cooldown)
	if level < Powers.Awakening.MinLevel then
		awakenSlot.Name.Text = ("Nv. %d"):format(Powers.Awakening.MinLevel)
		awakenSlot.Name.TextTransparency = 0.5
	else
		awakenSlot.Name.Text = "Despertar"
		awakenSlot.Name.TextTransparency = 0
	end
end)

return Hud

-- LeaderstatsService: colunas na lista de jogadores (Nível, Abates, Chefes, Poder)
-- e a etiqueta em cima da cabeça (nível + poder equipado, com coroa para o Top 1).
-- Tudo segue os Attributes do Player, que o DataService carrega e salva.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Achievements = require(Shared:WaitForChild("Achievements"))

local DataService = require(script.Parent.DataService)

local LeaderstatsService = {}

-- Coluna da lista de jogadores -> Attribute de onde vem o valor (ordem = ordem na tela)
local COLUMNS = {
	{ Name = "Nível", Attribute = "Level" },
	{ Name = "Abates", Attribute = "Kills" },
	{ Name = "Chefes", Attribute = "BossKills" },
}

local function powerName(player: Player): string
	local power = Powers.List[player:GetAttribute("Power") or ""]
	return if power then power.Name else "-"
end

local function setupLeaderstats(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats" -- precisa ser exatamente este nome
	for _, column in COLUMNS do
		local value = Instance.new("IntValue")
		value.Name = column.Name
		value.Value = player:GetAttribute(column.Attribute) or 0
		value.Parent = folder
		player:GetAttributeChangedSignal(column.Attribute):Connect(function()
			value.Value = player:GetAttribute(column.Attribute) or 0
		end)
	end
	local power = Instance.new("StringValue")
	power.Name = "Poder"
	power.Value = powerName(player)
	power.Parent = folder
	player:GetAttributeChangedSignal("Power"):Connect(function()
		power.Value = powerName(player)
	end)
	folder.Parent = player
end

---------------------------------------------------------------------------
-- Etiqueta em cima da cabeça

local function updateTag(player: Player, billboard: BillboardGui)
	local top = billboard:FindFirstChild("Topo") :: TextLabel
	local bottom = billboard:FindFirstChild("Base") :: TextLabel
	local titleLabel = billboard:FindFirstChild("Titulo") :: TextLabel
	local title, titleColor = Achievements.GetTitle(player)
	titleLabel.Visible = title ~= nil
	titleLabel.Text = if title then "«" .. title .. "»" else ""
	titleLabel.TextColor3 = titleColor or Color3.new(1, 1, 1)
	local crown = if player:GetAttribute("Crown") then "👑 " else ""
	local vip = player:GetAttribute("Pass_VIP") == true
	top.Text = ("%s%sNv. %d"):format(crown, if vip then "[VIP] " else "", player:GetAttribute("Level") or 1)
	top.TextColor3 = if crown ~= "" or vip then Color3.fromRGB(255, 215, 80) else Color3.new(1, 1, 1)

	local power = Powers.List[player:GetAttribute("Power") or ""]
	if power then
		bottom.Text = power.Name
		bottom.TextColor3 = power.Color
		bottom.Visible = true
	else
		bottom.Visible = false
	end
	if player:GetAttribute("Awakened") then
		bottom.Text = "★ " .. bottom.Text .. " ★"
	end
end

local function addTag(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head then
		return
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Etiqueta"
	billboard.Size = UDim2.fromOffset(220, 60)
	billboard.StudsOffset = Vector3.new(0, 3.9, 0)
	billboard.MaxDistance = 90
	billboard.Adornee = head :: BasePart

	local function label(name: string, y: number, size: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Position = UDim2.fromOffset(0, y)
		l.Size = UDim2.new(1, 0, 0, size)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextStrokeTransparency = 0.3
		l.Parent = billboard
		return l
	end
	label("Titulo", 0, 16) -- título da conquista escolhida
	label("Topo", 16, 22)
	label("Base", 38, 20)

	updateTag(player, billboard)
	billboard.Parent = head

	local connections = {}
	for _, attribute in { "Level", "Power", "Crown", "Awakened", "Pass_VIP", "Title", "Achievements" } do
		table.insert(
			connections,
			player:GetAttributeChangedSignal(attribute):Connect(function()
				if billboard.Parent then
					updateTag(player, billboard)
				end
			end)
		)
	end
	billboard.Destroying:Connect(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
end

function LeaderstatsService.Start()
	local function setup(player: Player)
		if not DataService.WaitForLoad(player) then
			return
		end
		setupLeaderstats(player)
		player.CharacterAdded:Connect(function(character)
			addTag(player, character)
		end)
		if player.Character then
			task.spawn(addTag, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
end

return LeaderstatsService

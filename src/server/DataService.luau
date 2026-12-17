-- DataService: salva/carrega Nível, XP e Poder escolhido com DataStore.
-- Os valores ficam como Attributes no Player (o cliente lê para mostrar no HUD).
-- No Studio, ative "Enable Studio Access to API Services" (Game Settings > Security)
-- para o salvamento funcionar enquanto testa.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = {}

local STORE_NAME = "PoderesAnime_v1"
local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStore indisponível (dados não serão salvos):", result)
	end
end

local loaded: { [Player]: boolean } = {}

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function withRetries<T>(fn: () -> T): (boolean, T?)
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[DataService] tentativa %d falhou: %s"):format(attempt, tostring(result)))
		task.wait(attempt)
	end
	return false, nil
end

function DataService.Load(player: Player)
	local data = nil
	if store then
		local ok, result = withRetries(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			data = result
		end
	end
	data = if typeof(data) == "table" then data else {}

	local power = data.Power
	if typeof(power) ~= "string" or not Powers.List[power] then
		power = ""
	end

	player:SetAttribute("Level", tonumber(data.Level) or 1)
	player:SetAttribute("XP", tonumber(data.XP) or 0)
	player:SetAttribute("Power", power)
	player:SetAttribute("Energy", Powers.MaxEnergy)
	loaded[player] = true
end

function DataService.Save(player: Player)
	if not store or not loaded[player] then
		return
	end
	local data = {
		Level = player:GetAttribute("Level"),
		XP = player:GetAttribute("XP"),
		Power = player:GetAttribute("Power"),
	}
	withRetries(function()
		store:SetAsync(key(player), data)
	end)
end

function DataService.AddXP(player: Player, amount: number)
	if not loaded[player] or amount <= 0 then
		return
	end
	local level = player:GetAttribute("Level") or 1
	local xp = (player:GetAttribute("XP") or 0) + amount
	local leveledUp = false
	while xp >= Powers.XpForLevel(level) do
		xp -= Powers.XpForLevel(level)
		level += 1
		leveledUp = true
	end
	player:SetAttribute("XP", math.floor(xp))
	player:SetAttribute("Level", level)

	if leveledUp then
		player:SetAttribute("Energy", Powers.MaxEnergy)
		Net.Get("Notify"):FireClient(player, ("NÍVEL %d! Seu dano aumentou."):format(level), Color3.fromRGB(255, 220, 80))
		if level == Powers.Awakening.MinLevel then
			Net.Get("Notify"):FireClient(player, "Você desbloqueou o DESPERTAR! Aperte F.", Color3.fromRGB(255, 120, 255))
		end
	end
end

function DataService.Start()
	Players.PlayerAdded:Connect(DataService.Load)
	for _, player in Players:GetPlayers() do
		task.spawn(DataService.Load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		DataService.Save(player)
		loaded[player] = nil
	end)

	-- Salvamento automático a cada 2 minutos
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				task.spawn(DataService.Save, player)
			end
		end
	end)

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(DataService.Save, player)
		end
		task.wait(3) -- dá tempo dos SetAsync terminarem
	end)
end

return DataService

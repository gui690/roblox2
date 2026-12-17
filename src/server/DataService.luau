-- DataService: salva/carrega os dados do jogador com DataStore.
-- Os valores ficam como Attributes no Player (o cliente lê para mostrar na tela):
--   Level, XP, Power (equipado), Owned ("Chama,Gelo"), Spins, Pity, Energy,
--   contadores (ver COUNTERS), Achievements ("nivel5,abates50") e Title (conquista do título usado)
-- No Studio, ative "Enable Studio Access to API Services" (Game Settings > Security)
-- para o salvamento funcionar enquanto testa.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))
local Shop = require(Shared:WaitForChild("Shop"))
local Options = require(Shared:WaitForChild("Options"))

local DataService = {}

local STORE_NAME = "PoderesAnime_v1"
local MAX_RECEIPTS = 50 -- compras já entregues que guardamos (para nunca entregar 2x)

-- Contadores salvos (números que só sobem). Para criar um novo, é só colocar o nome aqui
-- e somar com DataService.AddStat(jogador, "Nome", 1).
local COUNTERS = { "Kills", "BossKills", "PvPKills", "SpinsDone", "QuestsDone", "BestStreak" }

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

-- false quando não há DataStore (ex.: Studio sem acesso à API)
DataService.Enabled = store ~= nil

local loaded: { [Player]: boolean } = {}
-- Se o carregamento falhou, NÃO salvamos (senão apagaríamos o progresso real)
local saveBlocked: { [Player]: boolean } = {}
local receipts: { [Player]: { string } } = {}
local questData: { [Player]: { [string]: any } } = {}
local loadedEvent = Instance.new("BindableEvent")

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function withRetries(fn: () -> any): (boolean, any)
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

function DataService.IsLoaded(player: Player): boolean
	return loaded[player] == true
end

-- Espera os dados do jogador carregarem (ou ele sair). Retorna true se carregou.
function DataService.WaitForLoad(player: Player): boolean
	while not loaded[player] and player.Parent do
		loadedEvent.Event:Wait()
	end
	return loaded[player] == true
end

function DataService.Load(player: Player)
	local data = nil
	local isNew = true
	if store then
		local ok, result = withRetries(function()
			return store:GetAsync(key(player))
		end)
		if ok and typeof(result) == "table" then
			data = result
			isNew = false
		elseif not ok then
			saveBlocked[player] = true
			isNew = false
			Net.Get("Notify"):FireClient(
				player,
				"Não foi possível carregar seus dados. Seu progresso desta sessão não será salvo.",
				Color3.fromRGB(255, 120, 120)
			)
		end
	end
	data = data or {}

	local owned = Powers.ParseOwned(data.Owned)
	local power = data.Power
	if typeof(power) ~= "string" or not Powers.List[power] then
		power = ""
	end
	if power ~= "" then
		owned[power] = true -- jogadores antigos (antes dos giros) mantêm o poder que tinham
	end

	local spins = tonumber(data.Spins)
	if spins == nil then
		spins = Powers.Spin.StartingSpins
	end
	if RunService:IsStudio() and isNew then
		spins += Powers.Spin.StudioBonusSpins
	end

	receipts[player] = if typeof(data.Receipts) == "table" then data.Receipts else {}
	questData[player] = if typeof(data.Quests) == "table" then data.Quests else {}

	player:SetAttribute("Level", tonumber(data.Level) or 1)
	player:SetAttribute("XP", tonumber(data.XP) or 0)
	player:SetAttribute("Power", power)
	player:SetAttribute("Owned", Powers.SerializeOwned(owned))
	player:SetAttribute("Spins", spins)
	player:SetAttribute("Pity", tonumber(data.Pity) or 0)
	for _, counter in COUNTERS do
		player:SetAttribute(counter, tonumber(data[counter]) or 0)
	end
	player:SetAttribute("Achievements", if typeof(data.Achievements) == "string" then data.Achievements else "")
	player:SetAttribute("Title", if typeof(data.Title) == "string" then data.Title else "")
	local savedOptions = if typeof(data.Options) == "table" then data.Options else {}
	for id in Options.List do
		if typeof(savedOptions[id]) == "boolean" then
			player:SetAttribute("Opt_" .. id, savedOptions[id])
		end
	end
	player:SetAttribute("Energy", Powers.GetMaxEnergy(player))
	loaded[player] = true
	loadedEvent:Fire()
end

-- Retorna true se salvou com sucesso
function DataService.Save(player: Player): boolean
	if not store or not loaded[player] or saveBlocked[player] then
		return false
	end
	local data: { [string]: any } = {
		Level = player:GetAttribute("Level"),
		XP = player:GetAttribute("XP"),
		Power = player:GetAttribute("Power"),
		Owned = player:GetAttribute("Owned"),
		Spins = player:GetAttribute("Spins"),
		Pity = player:GetAttribute("Pity"),
		Achievements = player:GetAttribute("Achievements"),
		Options = (function()
			local saved = {}
			for id in Options.List do
				saved[id] = player:GetAttribute("Opt_" .. id)
			end
			return saved
		end)(),
		Title = player:GetAttribute("Title"),
		Receipts = receipts[player],
		Quests = questData[player],
	}
	for _, counter in COUNTERS do
		data[counter] = player:GetAttribute(counter)
	end
	local ok = withRetries(function()
		store:SetAsync(key(player), data)
	end)
	return ok
end

-- true se os dados deste jogador podem ser gravados (carregaram direito)
function DataService.CanSave(player: Player): boolean
	return store ~= nil and loaded[player] == true and not saveBlocked[player]
end

-- Soma em um contador salvo (ex.: "Kills", "BossKills")
function DataService.AddStat(player: Player, stat: string, amount: number)
	if not loaded[player] then
		return
	end
	player:SetAttribute(stat, (player:GetAttribute(stat) or 0) + amount)
end

-- Tabela salva das missões diárias (o QuestService lê e altera diretamente)
function DataService.GetQuestData(player: Player): { [string]: any }?
	return questData[player]
end

-- Compras de Robux já entregues (evita entregar a mesma compra duas vezes)
function DataService.HasReceipt(player: Player, purchaseId: string): boolean
	return table.find(receipts[player] or {}, purchaseId) ~= nil
end

function DataService.AddReceipt(player: Player, purchaseId: string)
	local list = receipts[player]
	if not list then
		return
	end
	table.insert(list, purchaseId)
	while #list > MAX_RECEIPTS do
		table.remove(list, 1)
	end
end

function DataService.RemoveReceipt(player: Player, purchaseId: string)
	local list = receipts[player]
	local index = list and table.find(list, purchaseId)
	if index then
		table.remove(list, index)
	end
end

function DataService.AddSpins(player: Player, amount: number)
	if not loaded[player] then
		return
	end
	player:SetAttribute("Spins", (player:GetAttribute("Spins") or 0) + amount)
end

function DataService.AddXP(player: Player, amount: number)
	if not loaded[player] or amount <= 0 then
		return
	end
	amount *= Shop.XPMultiplier(player) -- passes VIP e XP em Dobro
	local level = player:GetAttribute("Level") or 1
	local xp = (player:GetAttribute("XP") or 0) + amount
	local levelsGained = 0
	while xp >= Powers.XpForLevel(level) do
		xp -= Powers.XpForLevel(level)
		level += 1
		levelsGained += 1
	end
	player:SetAttribute("XP", math.floor(xp))
	player:SetAttribute("Level", level)

	if levelsGained > 0 then
		player:SetAttribute("Energy", Powers.GetMaxEnergy(player))
		local spins = levelsGained * Powers.Spin.PerLevel
		DataService.AddSpins(player, spins)
		Net.Get("Notify"):FireClient(
			player,
			("NÍVEL %d! Seu dano aumentou. +%d giro%s"):format(level, spins, if spins == 1 then "" else "s"),
			Color3.fromRGB(255, 220, 80)
		)
		if level >= Powers.Awakening.MinLevel and level - levelsGained < Powers.Awakening.MinLevel then
			Net.Get("Notify"):FireClient(player, "Você desbloqueou o DESPERTAR! Aperte F.", Color3.fromRGB(255, 120, 255))
		end
	end
end

function DataService.Start()
	-- Opções da tela ⚙ (só aceita ids da lista e true/false)
	Net.Get("SetOption").OnServerEvent:Connect(function(player, id, value)
		if typeof(id) == "string" and Options.List[id] and typeof(value) == "boolean" and loaded[player] then
			player:SetAttribute("Opt_" .. id, value)
		end
	end)

	Players.PlayerAdded:Connect(DataService.Load)
	for _, player in Players:GetPlayers() do
		task.spawn(DataService.Load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		DataService.Save(player)
		loaded[player] = nil
		saveBlocked[player] = nil
		receipts[player] = nil
		questData[player] = nil
		loadedEvent:Fire()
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

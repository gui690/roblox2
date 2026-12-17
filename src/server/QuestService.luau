-- QuestService: missões diárias.
-- Os outros serviços avisam o que aconteceu com QuestService.Progress(jogador, tipo, quantidade, filtro).
-- O estado vai para o cliente como texto JSON no Attribute "Quests".
--
-- Dados salvos (DataService.GetQuestData):
--   Day          = número do dia das missões atuais
--   List         = { { Id, Progress, Claimed }, ... }
--   BonusClaimed = resgatou o bônus de completar todas hoje?
--   Streak       = dias seguidos completando tudo
--   LastBonusDay = último dia em que resgatou o bônus
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Quests = require(Shared:WaitForChild("Quests"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent.DataService)

local QuestService = {}

local Notify = Net.Get("Notify")
local GREEN = Color3.fromRGB(120, 255, 140)

local dirty: { [Player]: boolean } = {}
local lastClaim: { [Player]: number } = {}

local function today(): number
	return Quests.DayAt(os.time())
end

-- Envia o estado para o cliente (agrupado, no máximo 2x por segundo)
local function publish(player: Player)
	local data = DataService.GetQuestData(player)
	if not data then
		return
	end
	player:SetAttribute(
		"Quests",
		HttpService:JSONEncode({
			Day = data.Day,
			List = data.List,
			BonusClaimed = data.BonusClaimed,
			Streak = data.Streak or 0,
			ResetAt = Quests.DayEnd(data.Day),
		})
	)
end

local function markDirty(player: Player)
	dirty[player] = true
end

-- Sorteia as missões do dia. A mesma pessoa no mesmo dia sempre recebe as mesmas.
local function generate(player: Player, data: { [string]: any }, day: number)
	local level = player:GetAttribute("Level") or 1
	local options = {}
	for _, id in Quests.Order do
		local def = Quests.Pool[id]
		if def and level >= (def.MinLevel or 1) then
			table.insert(options, id)
		end
	end
	local random = Random.new(player.UserId * 7919 + day)
	local list = {}
	for _ = 1, math.min(Quests.PerDay, #options) do
		local id = table.remove(options, random:NextInteger(1, #options))
		table.insert(list, { Id = id, Progress = 0, Claimed = false })
	end

	-- Perdeu um dia sem completar tudo? a sequência zera
	if data.LastBonusDay ~= day - 1 and data.LastBonusDay ~= day then
		data.Streak = 0
	end
	data.Day = day
	data.List = list
	data.BonusClaimed = false
end

local function ensureToday(player: Player): { [string]: any }?
	local data = DataService.GetQuestData(player)
	if not data then
		return nil
	end
	local day = today()
	if data.Day ~= day or typeof(data.List) ~= "table" then
		local hadQuests = data.Day ~= nil
		generate(player, data, day)
		markDirty(player)
		if hadQuests then
			Notify:FireClient(player, "📜 Novas missões diárias! Aperte M.", GREEN)
		end
	end
	return data
end

-- Avisa que algo aconteceu. kind = tipo da missão; filter = detalhe (ex.: tipo do inimigo)
function QuestService.Progress(player: Player, kind: string, amount: number, filter: string?)
	local data = ensureToday(player)
	if not data then
		return
	end
	for _, quest in data.List do
		local def = Quests.Pool[quest.Id]
		if def and def.Kind == kind and (def.Filter == nil or def.Filter == filter) and quest.Progress < def.Goal then
			quest.Progress = math.min(def.Goal, quest.Progress + amount)
			markDirty(player)
			if quest.Progress >= def.Goal then
				Notify:FireClient(player, ("✅ Missão concluída: %s — resgate com M"):format(Quests.Describe(quest.Id)), GREEN)
			end
		end
	end
end

local function claimAllowed(player: Player): boolean
	if lastClaim[player] and os.clock() - lastClaim[player] < 0.5 then
		return false
	end
	lastClaim[player] = os.clock()
	return true
end

local function onClaim(player: Player, index: unknown)
	if typeof(index) ~= "number" or not claimAllowed(player) then
		return
	end
	local data = ensureToday(player)
	local quest = data and data.List[index]
	local def = quest and Quests.Pool[quest.Id]
	if not quest or not def or quest.Claimed or quest.Progress < def.Goal then
		return
	end
	quest.Claimed = true
	DataService.AddStat(player, "QuestsDone", 1)
	DataService.AddXP(player, def.XP)
	if def.Spins > 0 then
		DataService.AddSpins(player, def.Spins)
	end
	Notify:FireClient(player, "Recompensa: " .. Quests.RewardText(def.XP, def.Spins), Color3.fromRGB(255, 220, 80))
	publish(player)
end

local function onClaimBonus(player: Player)
	if not claimAllowed(player) then
		return
	end
	local data = ensureToday(player)
	if not data or data.BonusClaimed then
		return
	end
	for _, quest in data.List do
		if not quest.Claimed then
			return -- precisa resgatar as missões antes
		end
	end

	data.Streak = if data.LastBonusDay == data.Day - 1 then (data.Streak or 0) + 1 else 1
	data.LastBonusDay = data.Day
	data.BonusClaimed = true

	local bonus = Quests.Bonus
	local spins = bonus.Spins + math.min(data.Streak - 1, bonus.StreakMax)
	DataService.AddXP(player, bonus.XP)
	DataService.AddSpins(player, spins)
	Notify:FireClient(
		player,
		("🎁 Bônus diário: %s  (🔥 sequência de %d dia%s)"):format(
			Quests.RewardText(bonus.XP, spins),
			data.Streak,
			if data.Streak == 1 then "" else "s"
		),
		Color3.fromRGB(255, 220, 80)
	)
	publish(player)
end

function QuestService.Start()
	Net.Get("ClaimQuest").OnServerEvent:Connect(onClaim)
	Net.Get("ClaimQuestBonus").OnServerEvent:Connect(onClaimBonus)

	local function setup(player: Player)
		if DataService.WaitForLoad(player) then
			ensureToday(player)
			publish(player)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		dirty[player] = nil
		lastClaim[player] = nil
	end)

	-- Envia o progresso agrupado (dano acontece muitas vezes por segundo)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in dirty do
				dirty[player] = nil
				if player.Parent then
					publish(player)
				end
			end
		end
	end)

	-- Troca de dia com o jogador online
	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in Players:GetPlayers() do
				if DataService.IsLoaded(player) then
					ensureToday(player)
				end
			end
		end
	end)
end

return QuestService

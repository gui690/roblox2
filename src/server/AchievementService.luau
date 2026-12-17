-- AchievementService: desbloqueia conquistas, entrega recompensas e troca o título.
-- Confere sempre que um Attribute de Achievements.WatchAttributes muda (nível, abates...).
-- Jogadores antigos que já passaram das metas recebem tudo ao entrar.
-- Também coloca a AURA dos títulos Ouro e Míticos no personagem.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Achievements = require(Shared:WaitForChild("Achievements"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent.DataService)
local VFX = require(script.Parent.VFX)

local AchievementService = {}

local Notify = Net.Get("Notify")
local pending: { [Player]: boolean } = {}
local lastEquip: { [Player]: number } = {}
local auraCleanup: { [Player]: () -> () } = {}

-- Coloca (ou tira) a aura do título em uso no personagem atual
local function refreshAura(player: Player)
	if auraCleanup[player] then
		auraCleanup[player]()
		auraCleanup[player] = nil
	end
	local character = player.Character
	local aura = Achievements.GetAura(player)
	if aura and character and character:FindFirstChild("HumanoidRootPart") then
		auraCleanup[player] = VFX.AttachTitleAura(character, aura)
	end
end

local function check(player: Player)
	if not player.Parent or not DataService.IsLoaded(player) then
		return
	end
	local unlocked = Achievements.ParseUnlocked(player:GetAttribute("Achievements"))
	local new = {}
	for _, id in Achievements.Order do
		local def = Achievements.List[id]
		if not unlocked[id] and Achievements.Progress(player, id) >= def.Goal then
			unlocked[id] = true
			table.insert(new, id)
		end
	end
	if #new == 0 then
		return
	end
	-- Grava antes de dar a recompensa: subir de nível chama check de novo
	player:SetAttribute("Achievements", Achievements.SerializeUnlocked(unlocked))

	for _, id in new do
		local def = Achievements.List[id]
		local color = Achievements.Tiers[def.Tier]
		if def.XP > 0 then
			DataService.AddXP(player, def.XP)
		end
		if def.Spins > 0 then
			DataService.AddSpins(player, def.Spins)
		end
		local reward = {}
		if def.XP > 0 then
			table.insert(reward, ("+%d XP"):format(def.XP))
		end
		if def.Spins > 0 then
			table.insert(reward, ("+%d giro%s"):format(def.Spins, if def.Spins == 1 then "" else "s"))
		end
		Notify:FireClient(
			player,
			("🏅 Conquista: %s! %s"):format(def.Name, table.concat(reward, " ")),
			color
		)
		if def.Title then
			Notify:FireClient(player, ("Novo título liberado: «%s» (aperte K)"):format(def.Title), color)
		end
	end

	-- Anúncio para o servidor (resumido se forem muitas de uma vez, ex.: ao entrar)
	if #new <= 2 then
		for _, id in new do
			local def = Achievements.List[id]
			if def.Tier == "Ouro" or def.Tier == "Mítico" then
				Notify:FireAllClients(
					("🏅 %s desbloqueou «%s»!"):format(player.DisplayName, def.Name),
					Achievements.Tiers[def.Tier]
				)
			end
		end
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		VFX.Emit(root.Position, "Estrela", 40, Achievements.Tiers[Achievements.List[new[1]].Tier])
		VFX.Sound("Vitoria", root.Position, 1.1)
	end
end

-- Junta várias mudanças seguidas numa conferência só
local function schedule(player: Player)
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(0.3, function()
		pending[player] = nil
		check(player)
	end)
end

local function onEquipTitle(player: Player, id: unknown)
	if typeof(id) ~= "string" or #id > 40 then
		return
	end
	if lastEquip[player] and os.clock() - lastEquip[player] < 0.5 then
		return
	end
	lastEquip[player] = os.clock()
	if id == "" then
		player:SetAttribute("Title", "")
		return
	end
	local def = Achievements.List[id]
	if not def or not def.Title then
		return
	end
	if not Achievements.ParseUnlocked(player:GetAttribute("Achievements"))[id] then
		return
	end
	player:SetAttribute("Title", id)
end

function AchievementService.Start()
	Net.Get("EquipTitle").OnServerEvent:Connect(onEquipTitle)

	local function setup(player: Player)
		player:GetAttributeChangedSignal("Title"):Connect(function()
			refreshAura(player)
		end)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart", 10)
			character:WaitForChild("Head", 10)
			refreshAura(player)
		end)
		for _, attribute in Achievements.WatchAttributes do
			player:GetAttributeChangedSignal(attribute):Connect(function()
				schedule(player)
			end)
		end
		if DataService.WaitForLoad(player) then
			schedule(player)
			refreshAura(player)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
		lastEquip[player] = nil
		if auraCleanup[player] then
			auraCleanup[player]()
			auraCleanup[player] = nil
		end
	end)
end

return AchievementService

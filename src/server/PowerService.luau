-- PowerService: recebe os pedidos do cliente, VALIDA tudo no servidor
-- (poder, cooldown, energia, alcance) e só então executa a habilidade.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))

local Abilities = require(script.Parent.Abilities)
local VFX = require(script.Parent.VFX)
local QuestService = require(script.Parent.QuestService)
local Poses = require(Shared:WaitForChild("Poses"))
local Shop = require(Shared:WaitForChild("Shop"))

local PowerService = {}

local Notify = Net.Get("Notify")
local busy: { [Player]: boolean } = {}
local lastSelect: { [Player]: number } = {}
local auraCleanup: { [Player]: () -> () } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function getAlive(player: Player): (Model?, BasePart?, Humanoid?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, root, humanoid
end

local function resetCooldowns(player: Player)
	for _, key in Powers.Keys do
		player:SetAttribute("CD_" .. key, 0)
	end
end

local function endAwakening(player: Player)
	player:SetAttribute("Awakened", nil)
	local cleanup = auraCleanup[player]
	auraCleanup[player] = nil
	if cleanup then
		cleanup()
	end
end

-- Animação própria enviada por você (AnimationId) ou, se não tiver, a pose por código
local loadedTracks: { [Humanoid]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any

local function playAttackAnimation(humanoid: Humanoid, ability: { [string]: any })
	local animationId = ability.AnimationId
	if animationId then
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			loadedTracks[humanoid] = loadedTracks[humanoid] or {}
			local track = loadedTracks[humanoid][animationId]
			if not track then
				local animation = Instance.new("Animation")
				animation.AnimationId = animationId
				local ok, loaded = pcall(function()
					return animator:LoadAnimation(animation)
				end)
				if ok then
					track = loaded
					loadedTracks[humanoid][animationId] = loaded
				end
			end
			if track then
				track.Priority = Enum.AnimationPriority.Action
				track:Play(0.05)
				return
			end
		end
	end
	local pose = ability.Pose or Poses.ByKind[ability.Kind]
	if pose and humanoid.Parent then
		VFX.Animate(humanoid.Parent :: Model, pose)
	end
end

local function onCast(player: Player, key: unknown, target: unknown)
	if typeof(key) ~= "string" or typeof(target) ~= "Vector3" then
		return
	end
	if target ~= target then -- NaN
		return
	end
	local power = Powers.List[player:GetAttribute("Power") or ""]
	local ability = power and power.Abilities[key]
	if not ability or busy[player] then
		return
	end

	local character, root, humanoid = getAlive(player)
	if not character or not root or not humanoid or humanoid:GetAttribute("Frozen") then
		return
	end

	-- Cooldown e energia (pequena tolerância para o ping)
	local cdAttr = "CD_" .. key
	if now() < (player:GetAttribute(cdAttr) or 0) - 0.15 then
		return
	end
	local energy = player:GetAttribute("Energy") or 0
	if energy < ability.Energy then
		return
	end

	-- Limita o alvo ao alcance da habilidade
	local range = ability.Range or 120
	local offset = target - root.Position
	if offset.Magnitude > range then
		target = root.Position + offset.Unit * range
	end

	local Handler = Abilities[ability.Kind]
	if not Handler then
		warn("Kind desconhecido:", ability.Kind)
		return
	end

	player:SetAttribute("Energy", energy - ability.Energy)
	player:SetAttribute(cdAttr, now() + ability.Cooldown)

	playAttackAnimation(humanoid, ability)

	busy[player] = true
	local ok, result = pcall(Handler, {
		Player = player,
		Character = character,
		Root = root,
		Humanoid = humanoid,
		Ability = ability,
		Color = power.Color,
		Theme = power.Theme or "Impacto",
		Target = target :: Vector3,
	})
	busy[player] = nil

	if not ok then
		warn(("[PowerService] erro em %s: %s"):format(ability.Name, tostring(result)))
	end
	if not ok or result == false then
		-- Falhou (ex.: nenhum alvo no alcance): devolve energia e cooldown
		player:SetAttribute("Energy", math.min(Powers.GetMaxEnergy(player), (player:GetAttribute("Energy") or 0) + ability.Energy))
		player:SetAttribute(cdAttr, 0)
		if ok then
			Notify:FireClient(player, "Nenhum alvo no alcance.", Color3.fromRGB(200, 200, 200))
		end
	else
		QuestService.Progress(player, "Ability", 1)
	end
end

-- Equipa um poder (sem checar se o jogador tem; quem chama confere)
function PowerService.Equip(player: Player, powerId: string)
	endAwakening(player)
	player:SetAttribute("Power", powerId)
	resetCooldowns(player)
end

local function onSelectPower(player: Player, powerId: unknown)
	if typeof(powerId) ~= "string" or not Powers.List[powerId] then
		return
	end
	-- Só pode equipar poderes que já tirou na roleta
	if not Powers.ParseOwned(player:GetAttribute("Owned"))[powerId] then
		return
	end
	if player:GetAttribute("Power") == powerId then
		return
	end
	if lastSelect[player] and os.clock() - lastSelect[player] < 2 then
		Notify:FireClient(player, "Espere um pouco para trocar de novo.", Color3.fromRGB(200, 200, 200))
		return
	end
	lastSelect[player] = os.clock()
	PowerService.Equip(player, powerId)
	Notify:FireClient(player, "Poder equipado: " .. Powers.List[powerId].Name, Powers.List[powerId].Color)
end

local function onAwaken(player: Player)
	local cfg = Powers.Awakening
	local power = Powers.List[player:GetAttribute("Power") or ""]
	local character = getAlive(player)
	if not power or not character or player:GetAttribute("Awakened") then
		return
	end
	if (player:GetAttribute("Level") or 1) < cfg.MinLevel then
		Notify:FireClient(player, ("O Despertar libera no nível %d."):format(cfg.MinLevel), Color3.fromRGB(200, 200, 200))
		return
	end
	if now() < (player:GetAttribute("CD_" .. cfg.Key) or 0) then
		return
	end

	player:SetAttribute("CD_" .. cfg.Key, now() + cfg.Cooldown)
	player:SetAttribute("Awakened", true)
	QuestService.Progress(player, "Awaken", 1)
	player:SetAttribute("Energy", Powers.GetMaxEnergy(player))
	auraCleanup[player] = VFX.AttachAura(character, power.Color, power.Theme)
	local characterHumanoid = character:FindFirstChildOfClass("Humanoid")
	if characterHumanoid then
		playAttackAnimation(characterHumanoid, { Pose = "Despertar", AnimationId = cfg.AnimationId })
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		VFX.Burst(root.Position, power.Color, 24, 0.7)
		VFX.Emit(root.Position, power.Theme or "Estrela", 80, power.Color)
		VFX.Emit(root.Position - Vector3.new(0, 2.5, 0), "Poeira", 25)
		VFX.Sound("Despertar", root.Position)
		VFX.Shake(root.Position, 0.8, 40)
	end
	Notify:FireClient(player, "DESPERTAR! Dano x" .. cfg.DamageMultiplier, power.Color)

	local cleanupAtStart = auraCleanup[player]
	task.delay(cfg.Duration, function()
		-- só encerra se ainda for o mesmo Despertar
		if auraCleanup[player] == cleanupAtStart then
			endAwakening(player)
		end
	end)
end

function PowerService.Start()
	Net.Get("Cast").OnServerEvent:Connect(onCast)
	Net.Get("SelectPower").OnServerEvent:Connect(onSelectPower)
	Net.Get("Awaken").OnServerEvent:Connect(onAwaken)

	local function setupPlayer(player: Player)
		resetCooldowns(player)
		player.CharacterAdded:Connect(function()
			endAwakening(player) -- morreu: perde o Despertar
			player:SetAttribute("Energy", Powers.GetMaxEnergy(player))
		end)
	end
	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		setupPlayer(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
		lastSelect[player] = nil
		auraCleanup[player] = nil
	end)

	-- Regeneração de energia
	task.spawn(function()
		local TICK = 0.2
		while true do
			task.wait(TICK)
			for _, player in Players:GetPlayers() do
				local energy = player:GetAttribute("Energy")
				if energy and energy < Powers.GetMaxEnergy(player) then
					local regen = Powers.EnergyRegen * TICK * Shop.EnergyMultiplier(player)
					if player:GetAttribute("Awakened") then
						regen *= Powers.Awakening.RegenMultiplier
					end
					player:SetAttribute("Energy", math.min(Powers.GetMaxEnergy(player), energy + regen))
				end
			end
		end
	end)
end

return PowerService

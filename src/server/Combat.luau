-- Combat: encontrar alvos, aplicar dano, lentidão/congelamento e dar XP.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))
local Zones = require(Shared:WaitForChild("Zones"))

local DataService = require(script.Parent.DataService)
local VFX = require(script.Parent.VFX)
local QuestService = require(script.Parent.QuestService)

local Combat = {}

local XP_PER_DAMAGE = 0.5
local XP_PER_KILL = 30

local DamageNumber = Net.Get("DamageNumber")

-- Funções chamadas sempre que um jogador causa dano: (atacante, humanoid, dano)
-- Os inimigos usam isso para "mirar" em quem bateu neles.
local damagedCallbacks: { (Player, Humanoid, number) -> () } = {}
-- Retorna uma função que, chamada, para de ouvir.
function Combat.OnDamaged(callback: (Player, Humanoid, number) -> ()): () -> ()
	table.insert(damagedCallbacks, callback)
	return function()
		local index = table.find(damagedCallbacks, callback)
		if index then
			table.remove(damagedCallbacks, index)
		end
	end
end

-- Pode "attacker" machucar este modelo?
function Combat.CanDamage(attacker: Player, model: Model): boolean
	if model == attacker.Character then
		return false
	end
	local targetPlayer = Players:GetPlayerFromCharacter(model)
	if targetPlayer then
		-- PvP só onde as regras de Zones.luau deixam (arena, nunca na zona segura)
		local attackerRoot = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local targetRoot = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not attackerRoot or not targetRoot then
			return false
		end
		return Zones.CanPvP(attackerRoot.Position, targetRoot.Position)
	end
	return true
end

-- Retorna os Humanoids vivos dentro de uma esfera
function Combat.GetTargets(attacker: Player, position: Vector3, radius: number, exclude: { Instance }?): { Humanoid }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { VFX.Folder }
	if attacker.Character then
		table.insert(ignore, attacker.Character)
	end
	params.FilterDescendantsInstances = ignore

	local seen: { [Humanoid]: boolean } = {}
	local list: { Humanoid } = {}
	if exclude then
		for _, inst in exclude do
			if inst:IsA("Humanoid") then
				seen[inst] = true
			end
		end
	end

	for _, part in workspace:GetPartBoundsInRadius(position, radius, params) do
		local model = part:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid and not seen[humanoid] and humanoid.Health > 0 and Combat.CanDamage(attacker, model :: Model) then
			seen[humanoid] = true
			table.insert(list, humanoid)
		end
	end
	return list
end

function Combat.GetRoot(humanoid: Humanoid): BasePart?
	local model = humanoid.Parent
	if not model then
		return nil
	end
	return (model:FindFirstChild("HumanoidRootPart") or (model :: Model).PrimaryPart) :: BasePart?
end

-- Aplica dano já com bônus de nível, Despertar e escudo do alvo. Retorna o dano causado.
function Combat.Damage(attacker: Player, humanoid: Humanoid, baseDamage: number, color: Color3?): number
	if humanoid.Health <= 0 then
		return 0
	end

	local level = attacker:GetAttribute("Level") or 1
	local multiplier = Powers.LevelMultiplier(level)
	if attacker:GetAttribute("Awakened") then
		multiplier *= Powers.Awakening.DamageMultiplier
	end
	local reduction = humanoid:GetAttribute("DamageReduction") or 0
	local amount = math.max(1, math.floor(baseDamage * multiplier * (1 - reduction) + 0.5))

	local before = humanoid.Health
	humanoid:TakeDamage(amount) -- respeita ForceField de spawn
	local dealt = before - humanoid.Health
	if dealt <= 0 then
		return 0
	end

	local root = Combat.GetRoot(humanoid)
	if root then
		DamageNumber:FireClient(attacker, root.Position + Vector3.new(0, 3, 0), math.floor(dealt), color or Color3.new(1, 1, 1))
		VFX.Emit(root.Position, "Impacto", 10, color)
		VFX.Sound("Acerto", root.Position)
	end

	DataService.AddXP(attacker, dealt * XP_PER_DAMAGE)
	-- Dano em bonecos de treino não conta para a missão
	local victimModel = humanoid.Parent
	if humanoid:GetAttribute("Enemy") or (victimModel and Players:GetPlayerFromCharacter(victimModel)) then
		QuestService.Progress(attacker, "Damage", dealt)
	end
	for _, callback in damagedCallbacks do
		task.spawn(callback, attacker, humanoid, dealt)
	end
	if humanoid.Health <= 0 then
		-- Abates contam inimigos e jogadores (bonecos de treino não contam)
		local model = humanoid.Parent
		if humanoid:GetAttribute("Enemy") or (model and Players:GetPlayerFromCharacter(model)) then
			DataService.AddStat(attacker, "Kills", 1)
		end
		if humanoid:GetAttribute("Enemy") then
			QuestService.Progress(attacker, "KillEnemy", 1, humanoid:GetAttribute("EnemyType"))
		end
		-- Inimigos podem definir o XP do abate com o atributo "XPReward"
		local reward = humanoid:GetAttribute("XPReward") or XP_PER_KILL
		if reward > 0 then
			DataService.AddXP(attacker, reward)
			local name = humanoid.Parent and humanoid.Parent.Name or "?"
			Net.Get("Notify"):FireClient(attacker, ("Você derrotou %s! +%d XP"):format(name, reward))
		end
	end
	return dealt
end

-- Lentidão: factor 0.5 = metade da velocidade, 0 = congelado.
local slowTokens: { [Humanoid]: {} } = setmetatable({}, { __mode = "k" }) :: any

function Combat.Slow(humanoid: Humanoid, factor: number, duration: number)
	-- Chefes não congelam: no máximo ficam 30% mais lentos, pela metade do tempo
	if humanoid:GetAttribute("Boss") then
		factor = math.max(factor, 0.7)
		duration *= 0.5
	end
	local base = humanoid:GetAttribute("BaseWalkSpeed")
	if not base then
		base = humanoid.WalkSpeed
		humanoid:SetAttribute("BaseWalkSpeed", base)
	end
	local baseJump = humanoid:GetAttribute("BaseJumpHeight")
	if not baseJump then
		baseJump = humanoid.JumpHeight
		humanoid:SetAttribute("BaseJumpHeight", baseJump)
	end
	local token = {}
	slowTokens[humanoid] = token
	humanoid.WalkSpeed = base * factor
	humanoid.JumpHeight = if factor == 0 then 0 else baseJump
	if factor == 0 then
		humanoid:SetAttribute("Frozen", true)
		local root = Combat.GetRoot(humanoid)
		if root then
			VFX.IceBlock(root.Position, duration)
			VFX.Emit(root.Position, "Gelo", 25)
			VFX.Sound("Gelo", root.Position, 0.8)
		end
	end

	task.delay(duration, function()
		if slowTokens[humanoid] == token and humanoid.Parent then
			-- lê de novo: a velocidade base pode ter mudado (ex.: chefe furioso)
			humanoid.WalkSpeed = humanoid:GetAttribute("BaseWalkSpeed") or base
			humanoid.JumpHeight = baseJump
			humanoid:SetAttribute("Frozen", nil)
			slowTokens[humanoid] = nil
		end
	end)
end

-- Muda a velocidade normal de um Humanoid sem atrapalhar uma lentidão ativa
function Combat.SetBaseSpeed(humanoid: Humanoid, speed: number)
	humanoid:SetAttribute("BaseWalkSpeed", speed)
	if not slowTokens[humanoid] then
		humanoid.WalkSpeed = speed
	end
end

function Combat.Heal(humanoid: Humanoid, amount: number)
	if humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	end
end

return Combat

-- Combat: encontrar alvos, aplicar dano, lentidão/congelamento e dar XP.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent.DataService)
local VFX = require(script.Parent.VFX)

local Combat = {}

local XP_PER_DAMAGE = 0.5
local XP_PER_KILL = 30

local DamageNumber = Net.Get("DamageNumber")

-- Pode "attacker" machucar este modelo?
function Combat.CanDamage(attacker: Player, model: Model): boolean
	if model == attacker.Character then
		return false
	end
	local targetPlayer = Players:GetPlayerFromCharacter(model)
	if targetPlayer and not Powers.PvP then
		return false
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
	end

	DataService.AddXP(attacker, dealt * XP_PER_DAMAGE)
	if humanoid.Health <= 0 then
		DataService.AddXP(attacker, XP_PER_KILL)
		local name = humanoid.Parent and humanoid.Parent.Name or "?"
		Net.Get("Notify"):FireClient(attacker, ("Você derrotou %s! +%d XP"):format(name, XP_PER_KILL))
	end
	return dealt
end

-- Lentidão: factor 0.5 = metade da velocidade, 0 = congelado.
local slowTokens: { [Humanoid]: {} } = setmetatable({}, { __mode = "k" }) :: any

function Combat.Slow(humanoid: Humanoid, factor: number, duration: number)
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
		end
	end

	task.delay(duration, function()
		if slowTokens[humanoid] == token and humanoid.Parent then
			humanoid.WalkSpeed = base
			humanoid.JumpHeight = baseJump
			humanoid:SetAttribute("Frozen", nil)
			slowTokens[humanoid] = nil
		end
	end)
end

function Combat.Heal(humanoid: Humanoid, amount: number)
	if humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	end
end

return Combat

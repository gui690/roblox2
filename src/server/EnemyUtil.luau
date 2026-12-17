-- EnemyUtil: peças em comum entre inimigos e chefão.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Zones = require(Shared:WaitForChild("Zones"))

local VFX = require(script.Parent.VFX)

local EnemyUtil = {}

local folder = workspace:FindFirstChild("Inimigos")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Inimigos"
	folder.Parent = workspace
end
EnemyUtil.Folder = folder

local DamageNumber = Net.Get("DamageNumber")
local HURT_COLOR = Color3.fromRGB(255, 70, 70)

-- Animações padrão do Roblox (R15)
local ANIMATIONS = {
	Idle = "rbxassetid://507766666",
	Walk = "rbxassetid://507777826",
	Attack = "rbxassetid://522635514",
}

export type Rig = {
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	PlayAttack: () -> (),
}

-- Cria um personagem R15 com as cores dadas, já no mundo.
function EnemyUtil.CreateRig(def: { [string]: any }, position: Vector3): Rig?
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = def.HeadColor
	description.TorsoColor = def.BodyColor
	description.LeftArmColor = def.BodyColor
	description.RightArmColor = def.BodyColor
	description.LeftLegColor = def.BodyColor
	description.RightLegColor = def.BodyColor

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[EnemyUtil] não foi possível criar o personagem:", model)
		return nil
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model.Name = def.Name
	humanoid.DisplayName = def.Name
	humanoid.MaxHealth = def.Health
	humanoid.Health = def.Health
	humanoid.WalkSpeed = def.WalkSpeed
	humanoid:SetAttribute("BaseWalkSpeed", def.WalkSpeed)
	humanoid:SetAttribute("Enemy", true)

	if def.Scale and def.Scale ~= 1 then
		model:ScaleTo(def.Scale)
	end

	model:PivotTo(CFrame.new(position + Vector3.new(0, 3 * (def.Scale or 1), 0)))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil) -- o servidor controla a física (evita "teleporte" e trapaça)
	end)

	-- Animações
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local function load(id: string, looped: boolean): AnimationTrack?
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if loaded and track then
			track.Looped = looped
			return track
		end
		return nil
	end
	local idle = load(ANIMATIONS.Idle, true)
	local walk = load(ANIMATIONS.Walk, true)
	local attack = load(ANIMATIONS.Attack, false)
	if idle then
		idle:Play()
	end
	humanoid.Running:Connect(function(speed)
		if speed > 0.5 then
			if walk and not walk.IsPlaying then
				walk:Play(0.2)
				if idle then
					idle:Stop(0.2)
				end
			end
			if walk then
				walk:AdjustSpeed(speed / 14)
			end
		elseif walk and walk.IsPlaying then
			walk:Stop(0.2)
			if idle then
				idle:Play(0.2)
			end
		end
	end)

	return {
		Model = model,
		Humanoid = humanoid,
		Root = root,
		PlayAttack = function()
			if attack then
				attack:Play(0.05)
			end
		end,
	}
end

-- Jogador vivo mais próximo. "filter(posição)" pode recusar jogadores fora da área.
function EnemyUtil.NearestPlayer(from: Vector3, range: number, filter: ((Vector3) -> boolean)?): (Player?, BasePart?)
	local bestPlayer, bestRoot, bestDistance = nil, nil, range
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- Quem está na zona segura não é perseguido
		if humanoid and root and humanoid.Health > 0 and not Zones.IsSafe(root.Position) then
			local distance = (root.Position - from).Magnitude
			if distance <= bestDistance and (not filter or filter(root.Position)) then
				bestPlayer, bestRoot, bestDistance = player, root, distance
			end
		end
	end
	return bestPlayer, bestRoot
end

-- Raiz do personagem de um jogador, se ele estiver vivo
function EnemyUtil.AliveRoot(player: Player?): BasePart?
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return nil
end

-- Causa dano a um jogador (respeita escudo e ForceField)
function EnemyUtil.HurtPlayer(player: Player, amount: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if root and Zones.IsSafe(root.Position) then
		return -- zona segura: inimigos não machucam
	end
	local reduction = humanoid:GetAttribute("DamageReduction") or 0
	local damage = math.max(1, math.floor(amount * (1 - reduction) + 0.5))
	local before = humanoid.Health
	humanoid:TakeDamage(damage)
	local dealt = before - humanoid.Health
	if dealt > 0 and root then
		DamageNumber:FireClient(player, root.Position + Vector3.new(0, 3, 0), math.floor(dealt), HURT_COLOR)
		VFX.Emit(root.Position, "Impacto", 12, HURT_COLOR)
		VFX.Sound("Dano", root.Position, 0.9 + math.random() * 0.2)
	end
end

-- Fere todos os jogadores dentro do raio. "flat" ignora a altura (ataques no chão).
function EnemyUtil.HurtPlayersInRadius(center: Vector3, radius: number, amount: number, flat: boolean?)
	for _, player in Players:GetPlayers() do
		local root = EnemyUtil.AliveRoot(player)
		if root then
			local offset = root.Position - center
			local hit
			if flat then
				hit = Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius and math.abs(offset.Y) < 10
			else
				hit = offset.Magnitude <= radius
			end
			if hit then
				EnemyUtil.HurtPlayer(player, amount)
			end
		end
	end
end

-- Chão abaixo de um ponto (ignora personagens e efeitos)
function EnemyUtil.Ground(position: Vector3): Vector3
	local ignore: { Instance } = { VFX.Folder, folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), params)
	return if hit then hit.Position else Vector3.new(position.X, 0, position.Z)
end

-- Projétil de inimigo que fere o primeiro jogador que tocar
function EnemyUtil.FireProjectile(origin: Vector3, target: Vector3, speed: number, damage: number, color: Color3)
	local direction = target - origin
	direction = if direction.Magnitude > 0.1 then direction.Unit else Vector3.new(0, 0, -1)
	local ball = VFX.Ball(origin, 1.4, color)
	VFX.Trail(ball, "Raio", color, 40)
	VFX.Sound("Disparo", origin, 1.3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { VFX.Folder, folder }
	local position = origin
	local traveled = 0

	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		local step = speed * dt
		local hit = workspace:Raycast(position, direction * step, params)
		local nextPosition = if hit then hit.Position else position + direction * step
		traveled += step

		local victim: Player? = nil
		if hit then
			local model = hit.Instance:FindFirstAncestorOfClass("Model")
			victim = model and Players:GetPlayerFromCharacter(model)
		end

		if hit or traveled > 150 then
			connection:Disconnect()
			VFX.Retire(ball)
			VFX.Burst(nextPosition, color, 5, 0.3)
			VFX.Emit(nextPosition, "Impacto", 8, color)
			if victim then
				EnemyUtil.HurtPlayer(victim, damage)
			end
			return
		end
		position = nextPosition
		ball.CFrame = CFrame.new(position)
	end)
end

return EnemyUtil

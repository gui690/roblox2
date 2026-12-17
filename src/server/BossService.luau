-- BossService: o chefão da arena.
-- Ataques: Pisão (área), Meteoros (nos jogadores), Investida (avanço em linha).
-- Com 50% da vida fica FURIOSO: mais rápido, mais meteoros e chama lacaios.
-- Todos que causaram dano ganham XP quando ele morre.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Powers = require(Shared:WaitForChild("Powers"))

local Combat = require(script.Parent.Combat)
local VFX = require(script.Parent.VFX)
local DataService = require(script.Parent.DataService)
local EnemyUtil = require(script.Parent.EnemyUtil)
local EnemyService = require(script.Parent.EnemyService)
local EnemyConfig = require(script.Parent.EnemyConfig)
local QuestService = require(script.Parent.QuestService)

local BossService = {}

local cfg = EnemyConfig.Boss
local Notify = Net.Get("Notify")

-- Estado do chefe que o cliente lê para mostrar a barra de vida
local state = ReplicatedStorage:FindFirstChild("Chefe") :: Configuration
if not state then
	state = Instance.new("Configuration")
	state.Name = "Chefe"
	state.Parent = ReplicatedStorage
end
state:SetAttribute("Name", cfg.Name)
state:SetAttribute("Active", false)
state:SetAttribute("Health", 0)
state:SetAttribute("MaxHealth", cfg.Health)
state:SetAttribute("Enraged", false)
state:SetAttribute("ArenaCenter", cfg.ArenaCenter)
state:SetAttribute("ArenaRadius", cfg.ArenaRadius)

local function announce(text: string, color: Color3?)
	Notify:FireAllClients(text, color or cfg.Color)
end

local function insideArena(position: Vector3): boolean
	local offset = position - cfg.ArenaCenter
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= cfg.ArenaRadius + 5
end

local function playersInArena(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		local root = EnemyUtil.AliveRoot(player)
		if root and insideArena(root.Position) then
			table.insert(list, player)
		end
	end
	return list
end

local function spawnBoss()
	local rig = EnemyUtil.CreateRig({
		Name = cfg.Name,
		Health = cfg.Health,
		WalkSpeed = cfg.WalkSpeed,
		Scale = cfg.Scale,
		BodyColor = cfg.BodyColor,
		HeadColor = cfg.HeadColor,
	}, cfg.ArenaCenter)
	if not rig then
		return
	end
	local humanoid, root, model = rig.Humanoid, rig.Root, rig.Model
	humanoid:SetAttribute("Boss", true)
	humanoid:SetAttribute("XPReward", 0) -- o XP é dividido entre todos (abaixo)
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff -- usa a barra grande no topo
	humanoid.NameDisplayDistance = 0

	local highlight = Instance.new("Highlight")
	highlight.FillColor = cfg.Color
	highlight.FillTransparency = 0.85
	highlight.OutlineColor = cfg.Color
	highlight.Parent = model
	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = 30
	light.Brightness = 2
	light.Parent = root

	state:SetAttribute("Active", true)
	state:SetAttribute("Enraged", false)
	state:SetAttribute("MaxHealth", humanoid.MaxHealth)
	state:SetAttribute("Health", humanoid.Health)
	humanoid.HealthChanged:Connect(function(health)
		state:SetAttribute("Health", math.max(0, health))
	end)

	announce(("⚠ %s apareceu na Arena do Chefe!"):format(cfg.Name))
	VFX.Emit(root.Position, "Sombra", 120, cfg.Color)
	VFX.Trail(root, "Fogo", cfg.Color, 15) -- aura de fogo constante
	VFX.Sound("Rugido", root.Position)
	VFX.Shake(root.Position, 1, cfg.ArenaRadius * 2)
	task.delay(0.5, function()
		VFX.Animate(model, "Despertar", 0.7) -- entra se exibindo
	end)

	local contributors: { [Player]: number } = {}
	local enraged = false
	local lastAttack = os.clock()
	local lastSummon = 0
	local emptySince: number? = nil
	local target: Player? = nil

	local damagedConnection = Combat.OnDamaged(function(attacker, hitHumanoid, dealt)
		if hitHumanoid == humanoid then
			contributors[attacker] = (contributors[attacker] or 0) + dealt
		end
	end)

	local function alive(): boolean
		return humanoid.Health > 0 and model.Parent ~= nil
	end

	-- ATAQUES -------------------------------------------------------------

	local function slam()
		local a = cfg.Slam
		humanoid:MoveTo(root.Position)
		local ground = EnemyUtil.Ground(root.Position)
		VFX.Ring(ground + Vector3.new(0, 0.2, 0), cfg.Color, a.Radius * 2, a.Windup)
		-- animação lenta: o golpe da pose coincide com o fim do aviso
		VFX.Animate(model, "Explosao", 0.18 / a.Windup)
		task.wait(a.Windup)
		if not alive() then
			return
		end
		VFX.Burst(ground, cfg.Color, a.Radius * 2, 0.5)
		VFX.Ring(ground + Vector3.new(0, 0.3, 0), Color3.new(1, 1, 1), a.Radius * 2.4, 0.5, true)
		VFX.Explosion(ground, a.Radius * 0.6)
		VFX.Emit(ground, "Poeira", 50)
		VFX.Emit(ground, "Fogo", 40, cfg.Color)
		VFX.Shake(ground, 1.2, a.Radius * 4)
		EnemyUtil.HurtPlayersInRadius(ground, a.Radius, a.Damage, true)
	end

	local function meteors()
		local a = cfg.Meteor
		local waves = if enraged then a.EnragedWaves else a.Waves
		humanoid:MoveTo(root.Position)
		VFX.Animate(model, "Invocar", 0.5)
		for _ = 1, waves do
			local points = {}
			for _, player in playersInArena() do
				local playerRoot = EnemyUtil.AliveRoot(player)
				if playerRoot then
					local point = EnemyUtil.Ground(playerRoot.Position)
					table.insert(points, point)
					VFX.Ring(point + Vector3.new(0, 0.2, 0), cfg.Color, a.Radius * 2, a.Windup)
				end
			end
			task.wait(a.Windup)
			if not alive() then
				return
			end
			for _, point in points do
				VFX.Beam(point + Vector3.new(12, 70, 0), point, cfg.Color, 4, 0.3)
				VFX.Burst(point, cfg.Color, a.Radius * 2.2, 0.45)
				VFX.Explosion(point, a.Radius * 0.6)
				VFX.Emit(point, "Fogo", 30, cfg.Color)
				VFX.Shake(point, 0.8, a.Radius * 5)
				EnemyUtil.HurtPlayersInRadius(point, a.Radius, a.Damage, true)
			end
			task.wait(0.3)
		end
	end

	local function charge(targetRoot: BasePart)
		local a = cfg.Charge
		humanoid:MoveTo(root.Position)
		local start = root.Position
		local flat = (targetRoot.Position - start) * Vector3.new(1, 0, 1)
		if flat.Magnitude < 1 then
			return
		end
		local direction = flat.Unit
		root.CFrame = CFrame.lookAt(start, start + direction)

		-- para antes de paredes/pilares
		local ignore: { Instance } = { model, VFX.Folder, EnemyUtil.Folder }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(start, direction * a.Distance, params)
		local distance = if hit then math.max(0, (hit.Position - start).Magnitude - 6) else a.Distance
		local finish = start + direction * distance

		-- aviso: linha no chão
		local ground = EnemyUtil.Ground(start).Y + 0.3
		VFX.Beam(
			Vector3.new(start.X, ground, start.Z),
			Vector3.new(finish.X, ground, finish.Z),
			cfg.Color,
			a.Width,
			a.Windup
		)
		task.wait(a.Windup)
		if not alive() then
			return
		end

		VFX.Animate(model, "Investida", 0.6)
		VFX.Sound("Avanco", start, 0.5)
		VFX.Sound("Rugido", start, 0.8)
		local steps = 10
		local hitPlayers: { [Player]: boolean } = {}
		for i = 1, steps do
			local point = start:Lerp(finish, i / steps)
			model:PivotTo(CFrame.lookAt(point, point + direction))
			if i % 2 == 0 then
				VFX.Emit(EnemyUtil.Ground(point), "Poeira", 8)
			end
			for _, player in Players:GetPlayers() do
				local playerRoot = EnemyUtil.AliveRoot(player)
				if playerRoot and not hitPlayers[player] then
					local offset = (playerRoot.Position - point) * Vector3.new(1, 0, 1)
					if offset.Magnitude <= a.Width then
						hitPlayers[player] = true
						EnemyUtil.HurtPlayer(player, a.Damage)
					end
				end
			end
			task.wait(0.03)
		end
		VFX.Burst(finish, cfg.Color, 14, 0.4)
		VFX.Emit(finish, "Poeira", 30)
		VFX.Shake(finish, 1, 50)
	end

	local function summon()
		local a = cfg.Summon
		announce(cfg.Name .. " chamou reforços!")
		VFX.Animate(model, "Despertar", 0.8)
		VFX.Burst(root.Position, cfg.Color, 30, 0.6)
		VFX.Sound("Sombra", root.Position, 0.5)
		for i = 1, a.Count do
			local angle = (i / a.Count) * math.pi * 2
			local position = root.Position + Vector3.new(math.cos(angle) * 12, 0, math.sin(angle) * 12)
			VFX.Emit(position, "Sombra", 40)
			EnemyService.Spawn(a.Type, EnemyUtil.Ground(position), cfg.ArenaCenter, cfg.ArenaRadius)
		end
	end

	local function enrage()
		enraged = true
		state:SetAttribute("Enraged", true)
		Combat.SetBaseSpeed(humanoid, cfg.EnragedWalkSpeed)
		highlight.FillTransparency = 0.5
		VFX.Animate(model, "Despertar", 0.6)
		VFX.Burst(root.Position, cfg.Color, 40, 0.8)
		VFX.Emit(root.Position, "Fogo", 120, cfg.Color)
		VFX.Trail(root, "Fogo", Color3.fromRGB(255, 140, 30), 40) -- aura mais forte
		VFX.Sound("Rugido", root.Position, 0.4)
		VFX.Shake(root.Position, 1.5, cfg.ArenaRadius * 3)
		announce(("🔥 %s ficou FURIOSO!"):format(cfg.Name))
	end

	-- MORTE ---------------------------------------------------------------

	humanoid.Died:Connect(function()
		state:SetAttribute("Active", false)
		state:SetAttribute("Health", 0)
		VFX.Explosion(root.Position, 20)
		VFX.Emit(root.Position, "Estrela", 150, Color3.fromRGB(255, 220, 80))
		VFX.Emit(root.Position, "Sombra", 100, cfg.Color)
		VFX.Sound("Vitoria", root.Position)
		VFX.Shake(root.Position, 1.5, cfg.ArenaRadius * 3)
		announce(("🏆 %s foi derrotado!"):format(cfg.Name), Color3.fromRGB(255, 220, 80))
		for player, dealt in contributors do
			if player.Parent and dealt > 0 then
				local spins = Powers.Spin.BossReward
				DataService.AddStat(player, "BossKills", 1)
				QuestService.Progress(player, "Boss", 1)
				DataService.AddXP(player, cfg.XPReward)
				DataService.AddSpins(player, spins)
				Notify:FireClient(
					player,
					("Recompensa do chefe: +%d XP e +%d giros!"):format(cfg.XPReward, spins),
					Color3.fromRGB(255, 220, 80)
				)
			end
		end
		task.delay(4, function()
			model:Destroy()
		end)
		task.delay(cfg.RespawnTime, spawnBoss)
		task.wait(cfg.RespawnTime - 10)
		announce(("%s volta em 10 segundos..."):format(cfg.Name))
	end)

	-- CÉREBRO -------------------------------------------------------------

	while alive() do
		task.wait(0.2)

		if not enraged and humanoid.Health <= humanoid.MaxHealth * cfg.EnrageAt then
			enrage()
		end

		-- Ninguém na arena por 6s: volta ao centro e recupera a vida
		local fighters = playersInArena()
		if #fighters == 0 then
			emptySince = emptySince or os.clock()
			if os.clock() - (emptySince :: number) > 6 then
				humanoid:MoveTo(cfg.ArenaCenter)
				if humanoid.Health < humanoid.MaxHealth then
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.02)
				elseif next(contributors) then
					table.clear(contributors)
				end
			end
			continue
		end
		emptySince = nil

		-- Alvo: o atual, se continuar na arena; senão o mais próximo
		local targetRoot = EnemyUtil.AliveRoot(target)
		if not targetRoot or not insideArena(targetRoot.Position) then
			target, targetRoot = EnemyUtil.NearestPlayer(root.Position, cfg.ArenaRadius * 3, insideArena)
		end
		if not targetRoot then
			continue
		end

		local distance = ((targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		local cooldown = if enraged then cfg.EnragedAttackCooldown else cfg.AttackCooldown

		if os.clock() - lastAttack >= cooldown then
			lastAttack = os.clock()
			if enraged and os.clock() - lastSummon >= cfg.Summon.Cooldown then
				lastSummon = os.clock()
				summon()
			elseif distance <= cfg.Slam.Radius * 0.8 then
				slam()
			elseif math.random() < 0.5 then
				meteors()
			else
				charge(targetRoot)
			end
			lastAttack = os.clock() -- a recarga conta a partir do fim do ataque
		elseif distance > cfg.Slam.Radius * 0.5 then
			humanoid:MoveTo(targetRoot.Position)
		end
	end

	damagedConnection()
end

function BossService.Start()
	task.spawn(spawnBoss)
end

return BossService

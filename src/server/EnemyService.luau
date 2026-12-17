-- EnemyService: inimigos do acampamento. Eles andam, perseguem, atacam e renascem.
local Combat = require(script.Parent.Combat)
local VFX = require(script.Parent.VFX)
local EnemyUtil = require(script.Parent.EnemyUtil)
local EnemyConfig = require(script.Parent.EnemyConfig)

local EnemyService = {}

type Enemy = {
	Rig: EnemyUtil.Rig,
	Def: { [string]: any },
	Home: Vector3, -- centro da área que ele protege
	Leash: number,
	Target: Player?,
	LastAttack: number,
}

local enemies: { [Humanoid]: Enemy } = {}

local function randomPointInCamp(): Vector3
	local camp = EnemyConfig.Camp
	local angle = math.random() * math.pi * 2
	local distance = math.sqrt(math.random()) * camp.Radius
	return camp.Center + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
end

local function faceTowards(root: BasePart, position: Vector3)
	root.CFrame = CFrame.lookAt(root.Position, Vector3.new(position.X, root.Position.Y, position.Z))
end

local function meleeAttack(enemy: Enemy, targetRoot: BasePart)
	local rig, def = enemy.Rig, enemy.Def
	rig.Humanoid:MoveTo(rig.Root.Position)
	faceTowards(rig.Root, targetRoot.Position)
	rig.PlayAttack()
	VFX.Sound("Golpe", rig.Root.Position, if def.Scale > 1 then 0.7 else 1)
	task.wait(0.35) -- tempo para o jogador reagir
	if rig.Humanoid.Health <= 0 or rig.Humanoid:GetAttribute("Frozen") then
		return
	end
	local hitPoint = rig.Root.Position + rig.Root.CFrame.LookVector * (def.AttackRange * 0.5)
	VFX.Burst(hitPoint, def.HeadColor, def.AttackRange * 1.2, 0.25)
	VFX.Emit(hitPoint, "Impacto", 10, def.HeadColor)
	if def.Scale > 1 then
		VFX.Emit(hitPoint - Vector3.new(0, 3, 0), "Poeira", 12)
		VFX.Shake(hitPoint, 0.5, 25)
	end
	EnemyUtil.HurtPlayersInRadius(hitPoint, def.AttackRange * 0.75, def.Damage)
end

local function rangedAttack(enemy: Enemy, targetRoot: BasePart)
	local rig, def = enemy.Rig, enemy.Def
	rig.Humanoid:MoveTo(rig.Root.Position)
	faceTowards(rig.Root, targetRoot.Position)
	VFX.Animate(rig.Model, "Disparo", 0.8)
	task.wait(0.3)
	if rig.Humanoid.Health <= 0 or rig.Humanoid:GetAttribute("Frozen") or not targetRoot.Parent then
		return
	end
	-- mira um pouco à frente de quem está correndo
	local origin = rig.Root.Position + Vector3.new(0, 1.5, 0) + rig.Root.CFrame.LookVector * 2
	local travelTime = (targetRoot.Position - origin).Magnitude / def.ProjectileSpeed
	local predicted = targetRoot.Position + targetRoot.AssemblyLinearVelocity * travelTime * 0.6
	EnemyUtil.FireProjectile(origin, predicted, def.ProjectileSpeed, def.Damage, def.HeadColor)
end

-- Cérebro do inimigo: roda enquanto ele estiver vivo
local function think(enemy: Enemy)
	local rig, def = enemy.Rig, enemy.Def
	local humanoid, root = rig.Humanoid, rig.Root

	local function insideLeash(position: Vector3): boolean
		return (position - enemy.Home).Magnitude <= enemy.Leash
	end

	while humanoid.Health > 0 and rig.Model.Parent do
		task.wait(0.2)
		if humanoid:GetAttribute("Frozen") then
			continue
		end

		-- Mantém o alvo atual se ainda for válido; senão procura outro
		local targetRoot = EnemyUtil.AliveRoot(enemy.Target)
		if
			not targetRoot
			or not insideLeash(targetRoot.Position)
			or (targetRoot.Position - root.Position).Magnitude > def.AggroRange * 1.5
		then
			enemy.Target, targetRoot = EnemyUtil.NearestPlayer(root.Position, def.AggroRange, insideLeash)
		end

		if not targetRoot then
			-- Sem alvo: volta para perto de casa
			if (root.Position - enemy.Home).Magnitude > enemy.Leash * 0.5 then
				humanoid:MoveTo(enemy.Home)
			end
			continue
		end

		local distance = (targetRoot.Position - root.Position).Magnitude
		local ready = os.clock() - enemy.LastAttack >= def.AttackCooldown

		if def.Ranged then
			if distance < def.KeepDistance then
				-- muito perto: recua
				local away = (root.Position - targetRoot.Position) * Vector3.new(1, 0, 1)
				if away.Magnitude > 0.1 then
					humanoid:MoveTo(root.Position + away.Unit * 12)
				end
			elseif distance <= def.AttackRange and ready then
				enemy.LastAttack = os.clock()
				rangedAttack(enemy, targetRoot)
			elseif distance > def.AttackRange * 0.8 then
				humanoid:MoveTo(targetRoot.Position)
			end
		else
			if distance <= def.AttackRange then
				if ready then
					enemy.LastAttack = os.clock()
					meleeAttack(enemy, targetRoot)
				end
			else
				humanoid:MoveTo(targetRoot.Position)
			end
		end
	end
end

-- Cria um inimigo. Usado também pelo chefão para invocar lacaios.
-- onDeath é chamado quando ele morre (para renascer, se quiser).
function EnemyService.Spawn(typeName: string, position: Vector3, home: Vector3, leash: number, onDeath: (() -> ())?)
	local def = EnemyConfig.Types[typeName]
	if not def then
		warn("Tipo de inimigo desconhecido:", typeName)
		return
	end
	local rig = EnemyUtil.CreateRig(def, position)
	if not rig then
		return
	end
	rig.Humanoid:SetAttribute("XPReward", def.XP)
	rig.Humanoid:SetAttribute("EnemyType", typeName) -- usado pelas missões

	local enemy: Enemy = {
		Rig = rig,
		Def = def,
		Home = home,
		Leash = leash,
		Target = nil,
		LastAttack = 0,
	}
	enemies[rig.Humanoid] = enemy

	rig.Humanoid.Died:Connect(function()
		enemies[rig.Humanoid] = nil
		-- some numa nuvem de sombra
		VFX.Emit(rig.Root.Position, "Sombra", 40)
		VFX.Sound("Sombra", rig.Root.Position, 0.8)
		task.delay(3, function()
			rig.Model:Destroy()
		end)
		if onDeath then
			onDeath()
		end
	end)

	task.spawn(think, enemy)
	return rig
end

function EnemyService.Start()
	-- Quem apanha passa a perseguir quem bateu
	Combat.OnDamaged(function(attacker, humanoid)
		local enemy = enemies[humanoid]
		if enemy then
			enemy.Target = attacker
		end
	end)

	local camp = EnemyConfig.Camp
	local function spawnCampEnemy(typeName: string)
		EnemyService.Spawn(typeName, randomPointInCamp(), camp.Center, camp.Leash, function()
			task.wait(camp.RespawnTime)
			spawnCampEnemy(typeName)
		end)
	end

	for _, entry in camp.Spawns do
		for _ = 1, entry.Count do
			task.spawn(spawnCampEnemy, entry.Type)
		end
	end
end

return EnemyService

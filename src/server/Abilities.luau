-- Abilities: um comportamento por "Kind" (definido em src/shared/Powers.luau).
-- Cada função recebe um contexto (ctx) e retorna false se a habilidade falhou
-- (assim a energia e o cooldown são devolvidos ao jogador).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Combat = require(script.Parent.Combat)
local VFX = require(script.Parent.VFX)

export type Context = {
	Player: Player,
	Character: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Ability: { [string]: any },
	Color: Color3,
	Theme: string, -- tema de partículas do poder (Fogo, Raio, Gelo...)
	Target: Vector3,
}

local Abilities = {}

-- Som principal de cada tema (nomes de src/shared/Sounds.luau)
local THEME_SOUND = {
	Fogo = "Fogo",
	Raio = "Choque",
	Gelo = "Gelo",
	Vento = "Disparo",
	Sombra = "Sombra",
	Estrela = "Choque",
	Terra = "Golpe",
	Agua = "Avanco",
	Veneno = "Sombra",
	Sangue = "Golpe",
	Natureza = "Avanco",
	Vazio = "Sombra",
}

local function themeSound(ctx: Context): string
	return THEME_SOUND[ctx.Theme] or "Disparo"
end

-- Impacto com partículas, som e (se Explode = true) explosão + tremor
local function impact(ctx: Context, position: Vector3, radius: number)
	VFX.Emit(position, ctx.Theme, math.clamp(math.floor(radius * 4), 12, 80), ctx.Color)
	if ctx.Ability.Explode then
		VFX.Explosion(position, radius)
		VFX.Shake(position, 0.4 + radius / 30, radius * 4)
	else
		VFX.Sound(themeSound(ctx), position)
		VFX.Shake(position, 0.15 + radius / 60, radius * 3)
	end
end

local function rayParams(ctx: Context): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.Character, VFX.Folder }
	return params
end

-- Direção horizontal do jogador até o alvo
local function flatDirection(ctx: Context): Vector3
	local delta = ctx.Target - ctx.Root.Position
	delta = Vector3.new(delta.X, 0, delta.Z)
	if delta.Magnitude < 0.1 then
		local look = ctx.Root.CFrame.LookVector
		return Vector3.new(look.X, 0, look.Z).Unit
	end
	return delta.Unit
end

-- Acha o chão abaixo de um ponto (para teleportes não ficarem no ar/dentro do chão)
local function groundBelow(ctx: Context, position: Vector3): Vector3
	local hit = workspace:Raycast(position + Vector3.new(0, 10, 0), Vector3.new(0, -60, 0), rayParams(ctx))
	if hit then
		return hit.Position + Vector3.new(0, 3, 0)
	end
	return position
end

-- VENENO: dano a cada meio segundo. Não acumula: acertar de novo só renova a duração.
local poisonTokens: { [Humanoid]: {} } = setmetatable({}, { __mode = "k" }) :: any
local function poison(ctx: Context, humanoid: Humanoid, settings: { DPS: number, Duration: number })
	local token = {}
	poisonTokens[humanoid] = token
	local player, color, theme = ctx.Player, ctx.Color, ctx.Theme
	task.spawn(function()
		for _ = 1, math.floor(settings.Duration / 0.5) do
			task.wait(0.5)
			local model = humanoid.Parent
			if poisonTokens[humanoid] ~= token or humanoid.Health <= 0 or not model or not player.Parent then
				return
			end
			-- PvP: o alvo pode ter fugido para a zona segura
			if not Combat.CanDamage(player, model :: Model) then
				break
			end
			local root = Combat.GetRoot(humanoid)
			if root then
				VFX.Emit(root.Position, theme, 5, color)
			end
			Combat.Damage(player, humanoid, settings.DPS * 0.5, color)
		end
		if poisonTokens[humanoid] == token then
			poisonTokens[humanoid] = nil
		end
	end)
end

-- EMPURRÃO / PUXÃO: só em NPCs (o jogador controla a física do próprio personagem).
-- Chefes não se mexem. force negativo puxa na direção de "from".
local function push(humanoid: Humanoid, from: Vector3, force: number)
	local model = humanoid.Parent
	if not model or humanoid:GetAttribute("Boss") or Players:GetPlayerFromCharacter(model) then
		return
	end
	local root = Combat.GetRoot(humanoid)
	if not root then
		return
	end
	local offset = root.Position - from
	offset = Vector3.new(offset.X, 0, offset.Z)
	if offset.Magnitude < 0.5 then
		return
	end
	root.AssemblyLinearVelocity = offset.Unit * force + Vector3.new(0, math.abs(force) * 0.35, 0)
end

-- Aplica dano e os efeitos extras da habilidade (Slow, Poison, Knockback, Lifesteal).
-- "origin" é de onde vem o empurrão (padrão: o jogador).
local function hitAll(ctx: Context, targets: { Humanoid }, damage: number, origin: Vector3?): number
	local a = ctx.Ability
	local total = 0
	for _, humanoid in targets do
		total += Combat.Damage(ctx.Player, humanoid, damage, ctx.Color)
		if a.Slow ~= nil then
			Combat.Slow(humanoid, a.Slow, a.SlowDuration or 2)
		end
		if a.Poison then
			poison(ctx, humanoid, a.Poison)
		end
		if a.Knockback then
			push(humanoid, origin or ctx.Root.Position, a.Knockback)
		end
	end
	if a.Lifesteal and total > 0 then
		Combat.Heal(ctx.Humanoid, total * a.Lifesteal)
	end
	return total
end

---------------------------------------------------------------------------

function Abilities.Projectile(ctx: Context)
	local a = ctx.Ability
	local origin = ctx.Root.Position + Vector3.new(0, 1.5, 0) + ctx.Root.CFrame.LookVector * 2
	local direction = ctx.Target - origin
	direction = if direction.Magnitude > 0.1 then direction.Unit else ctx.Root.CFrame.LookVector

	local ball = VFX.Ball(origin, a.Size or 2, ctx.Color)
	VFX.Trail(ball, ctx.Theme, ctx.Color)
	VFX.Sound(if ctx.Theme == "Fogo" then "Fogo" else "Disparo", origin)
	local params = rayParams(ctx)
	local position = origin
	local traveled = 0

	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		local step = a.Speed * dt
		local wallHit = workspace:Raycast(position, direction * step, params)
		local nextPosition = if wallHit then wallHit.Position else position + direction * step
		traveled += step

		local touched = Combat.GetTargets(ctx.Player, nextPosition, a.HitRadius or 3)
		if #touched > 0 or wallHit or traveled >= a.Range then
			connection:Disconnect()
			VFX.Retire(ball)
			local radius = math.max(a.ExplosionRadius or 0, a.HitRadius or 3)
			VFX.Burst(nextPosition, ctx.Color, radius * 2)
			impact(ctx, nextPosition, radius)
			hitAll(ctx, Combat.GetTargets(ctx.Player, nextPosition, radius), a.Damage)
			return
		end

		position = nextPosition
		ball.CFrame = CFrame.new(position)
	end)
	return true
end

function Abilities.AreaBurst(ctx: Context)
	local a = ctx.Ability
	local center, ground
	if a.AtTarget then
		ground = groundBelow(ctx, ctx.Target) - Vector3.new(0, 2.8, 0)
		center = ground + Vector3.new(0, 2.5, 0)
	else
		center = ctx.Root.Position
		ground = center - Vector3.new(0, 2.5, 0)
	end
	VFX.Burst(center, ctx.Color, a.Radius * 2, 0.5)
	VFX.Ring(ground, ctx.Color, a.Radius * 2.2, 0.6, true)
	VFX.Emit(ground, "Poeira", math.floor(a.Radius * 1.5))
	impact(ctx, center, a.Radius)
	hitAll(ctx, Combat.GetTargets(ctx.Player, center, a.Radius), a.Damage)
	return true
end

function Abilities.Strike(ctx: Context)
	local a = ctx.Ability
	local point = groundBelow(ctx, ctx.Target) - Vector3.new(0, 2.8, 0)
	VFX.Ring(point, ctx.Color, a.Radius * 2, a.Delay)
	task.wait(a.Delay)
	VFX.Lightning(point + Vector3.new(0, 60, 0), point, ctx.Color, 0.8)
	VFX.Pillar(point, ctx.Color, a.Radius, 60, 0.35)
	VFX.Burst(point, Color3.new(1, 1, 1), a.Radius * 2, 0.3)
	VFX.Emit(point, "Poeira", 15)
	impact(ctx, point, a.Radius)
	hitAll(ctx, Combat.GetTargets(ctx.Player, point, a.Radius), a.Damage)
	return true
end

function Abilities.Dash(ctx: Context)
	local a = ctx.Ability
	local direction = flatDirection(ctx)
	local start = ctx.Root.Position
	local wallHit = workspace:Raycast(start, direction * a.Distance, rayParams(ctx))
	local distance = if wallHit then math.max(0, (wallHit.Position - start).Magnitude - 2) else a.Distance
	local finish = start + direction * distance

	-- Dano ao longo do caminho
	local hit: { Humanoid } = {}
	local samples = math.max(1, math.ceil(distance / (a.HitRadius or 4)))
	for i = 0, samples do
		local point = start:Lerp(finish, i / samples)
		for _, humanoid in Combat.GetTargets(ctx.Player, point, a.HitRadius or 4, hit) do
			table.insert(hit, humanoid)
		end
	end

	VFX.Beam(start, finish, ctx.Color, 3, 0.4)
	VFX.Sound("Avanco", start)
	VFX.Emit(start - Vector3.new(0, 2.5, 0), "Poeira", 10)
	for i = 1, 4 do
		VFX.Emit(start:Lerp(finish, i / 4), ctx.Theme, 10, ctx.Color)
	end
	ctx.Character:PivotTo(CFrame.lookAt(finish, finish + direction))
	VFX.Burst(finish, ctx.Color, 8)
	hitAll(ctx, hit, a.Damage)
	return true
end

function Abilities.Blink(ctx: Context)
	local a = ctx.Ability
	local start = ctx.Root.Position
	local toTarget = ctx.Target - start
	local wallHit = workspace:Raycast(start, toTarget, rayParams(ctx))
	local finish = if wallHit then wallHit.Position - toTarget.Unit * 3 else ctx.Target
	finish = groundBelow(ctx, finish)

	VFX.Lightning(start, finish, ctx.Color, 0.6)
	VFX.Burst(start, ctx.Color, 6, 0.3)
	VFX.Emit(start, ctx.Theme, 20, ctx.Color)
	VFX.Sound(themeSound(ctx), start)
	ctx.Character:PivotTo(CFrame.lookAt(finish, finish + flatDirection(ctx)))
	VFX.Burst(finish, ctx.Color, a.Radius * 2, 0.4)
	impact(ctx, finish, a.Radius)
	hitAll(ctx, Combat.GetTargets(ctx.Player, finish, a.Radius), a.Damage)
	return true
end

function Abilities.Chain(ctx: Context)
	local a = ctx.Ability
	local hit: { Humanoid } = {}
	local from = ctx.Root.Position
	local searchFrom = ctx.Root.Position
	local searchRadius = a.Range

	for _ = 1, a.Jumps do
		-- Inimigo mais próximo ainda não atingido
		local best: Humanoid? = nil
		local bestDistance = math.huge
		for _, humanoid in Combat.GetTargets(ctx.Player, searchFrom, searchRadius, hit) do
			local root = Combat.GetRoot(humanoid)
			if root then
				local d = (root.Position - searchFrom).Magnitude
				if d < bestDistance then
					best, bestDistance = humanoid, d
				end
			end
		end
		if not best then
			break
		end

		local root = Combat.GetRoot(best) :: BasePart
		table.insert(hit, best)
		VFX.Lightning(from, root.Position, ctx.Color, 0.5)
		VFX.Emit(root.Position, ctx.Theme, 15, ctx.Color)
		VFX.Sound(themeSound(ctx), root.Position, 0.9 + #hit * 0.1) -- cada pulo fica mais agudo
		Combat.Damage(ctx.Player, best, a.Damage, ctx.Color)
		from = root.Position
		searchFrom = root.Position
		searchRadius = a.JumpRange
		task.wait(0.12)
	end

	return #hit > 0 -- se não achou ninguém, devolve energia e cooldown
end

function Abilities.ShadowStep(ctx: Context)
	local a = ctx.Ability
	-- Inimigo mais perto do ponto do mouse, dentro do alcance
	local best: Humanoid? = nil
	local bestDistance = math.huge
	for _, humanoid in Combat.GetTargets(ctx.Player, ctx.Root.Position, a.Range) do
		local root = Combat.GetRoot(humanoid)
		if root then
			local d = (root.Position - ctx.Target).Magnitude
			if d < bestDistance then
				best, bestDistance = humanoid, d
			end
		end
	end
	if not best then
		return false
	end

	local targetRoot = Combat.GetRoot(best) :: BasePart
	-- distância "atrás" cresce com o tamanho do alvo (chefes são grandes)
	local behind = targetRoot.CFrame * CFrame.new(0, 0, targetRoot.Size.Z / 2 + 3)
	VFX.Burst(ctx.Root.Position, ctx.Color, 7, 0.35)
	VFX.Emit(ctx.Root.Position, ctx.Theme, 25, ctx.Color)
	VFX.Sound(themeSound(ctx), ctx.Root.Position)
	ctx.Character:PivotTo(CFrame.lookAt(behind.Position, targetRoot.Position))
	VFX.Burst(behind.Position, ctx.Color, 9, 0.4)
	VFX.Emit(behind.Position, ctx.Theme, 30, ctx.Color)
	VFX.Sound("Golpe", behind.Position)
	VFX.Shake(behind.Position, 0.4, 25)
	hitAll(ctx, { best }, a.Damage)
	return true
end

function Abilities.Shield(ctx: Context)
	local a = ctx.Ability
	local humanoid = ctx.Humanoid
	humanoid:SetAttribute("DamageReduction", a.Reduction)
	local sphere = VFX.AttachSphere(ctx.Root, ctx.Color, 9)
	VFX.Trail(sphere, ctx.Theme, ctx.Color, 25)
	VFX.Emit(ctx.Root.Position, ctx.Theme, 30, ctx.Color)
	VFX.Sound("Escudo", ctx.Root.Position)
	task.delay(a.Duration, function()
		sphere:Destroy()
		if humanoid.Parent then
			humanoid:SetAttribute("DamageReduction", nil)
		end
	end)
	return true
end

-- Linha de espinhos que sobem do chão na direção do mouse
function Abilities.Fissure(ctx: Context)
	local a = ctx.Ability
	local direction = flatDirection(ctx)
	local spacing = a.Spacing or 5
	local start = ctx.Root.Position
	local hit: { Humanoid } = {}
	VFX.Sound(themeSound(ctx), start, 0.8)
	VFX.Shake(start, 0.5, a.Length * 1.5)
	for i = 1, math.ceil(a.Length / spacing) do
		local point = groundBelow(ctx, start + direction * (i * spacing)) - Vector3.new(0, 3, 0)
		VFX.Spike(point, ctx.Color, a.Width * 0.5, a.Width * 1.3, 0.9)
		VFX.Emit(point, "Poeira", 5)
		if i % 3 == 0 then
			VFX.Emit(point, ctx.Theme, 10, ctx.Color)
		end
		local found = Combat.GetTargets(ctx.Player, point + Vector3.new(0, 2, 0), a.Width / 2 + 1, hit)
		for _, humanoid in found do
			table.insert(hit, humanoid)
		end
		hitAll(ctx, found, a.Damage, point - direction * 3)
		task.wait(0.035)
	end
	return true
end

-- Parede (onda) que avança na direção do mouse, acertando cada alvo uma vez
function Abilities.Wave(ctx: Context)
	local a = ctx.Ability
	local direction = flatDirection(ctx)
	local right = direction:Cross(Vector3.yAxis)
	local position = ctx.Root.Position + direction * 3
	local wall = VFX.Wall(position, direction, a.Width, a.Height or 6, ctx.Color)
	VFX.Trail(wall, ctx.Theme, ctx.Color, 60)
	VFX.Sound(themeSound(ctx), position)
	local params = rayParams(ctx)
	local hit: { Humanoid } = {}
	local traveled = 0

	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		local step = a.Speed * dt
		local wallHit = workspace:Raycast(position, direction * step, params)
		position = if wallHit then wallHit.Position else position + direction * step
		traveled += step
		wall.CFrame = CFrame.lookAt(position, position + direction)

		local found: { Humanoid } = {}
		for _, side in { -1, 0, 1 } do
			for _, humanoid in Combat.GetTargets(ctx.Player, position + right * side * (a.Width / 3), a.Width / 3 + 1, hit) do
				table.insert(hit, humanoid)
				table.insert(found, humanoid)
			end
		end
		if #found > 0 then
			VFX.Emit(position, ctx.Theme, 15, ctx.Color)
			hitAll(ctx, found, a.Damage, position - direction * 4)
		end

		if wallHit or traveled >= a.Range then
			connection:Disconnect()
			VFX.Retire(wall)
			VFX.Emit(position, ctx.Theme, 30, ctx.Color)
			VFX.Sound(themeSound(ctx), position, 0.8)
		end
	end)
	return true
end

-- Cura ao longo do tempo: você e (se Radius) os jogadores perto de você
function Abilities.Heal(ctx: Context)
	local a = ctx.Ability
	local ticks = math.max(1, math.floor(a.Duration / 0.5))
	local sphere = VFX.AttachSphere(ctx.Root, ctx.Color, 8)
	VFX.Trail(sphere, ctx.Theme, ctx.Color, 20)
	VFX.Ring(ctx.Root.Position - Vector3.new(0, 2.8, 0), ctx.Color, (a.Radius or 4) * 2, 0.6, true)
	VFX.Sound("Escudo", ctx.Root.Position, 1.2)

	task.spawn(function()
		for _ = 1, ticks do
			if ctx.Humanoid.Health <= 0 or not ctx.Root.Parent then
				break
			end
			local patients = { ctx.Humanoid }
			if a.Radius then
				for _, other in Players:GetPlayers() do
					local character = other.Character
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if
						humanoid
						and root
						and humanoid ~= ctx.Humanoid
						and humanoid.Health > 0
						and (root.Position - ctx.Root.Position).Magnitude <= a.Radius
					then
						table.insert(patients, humanoid)
					end
				end
			end
			for _, humanoid in patients do
				Combat.Heal(humanoid, humanoid.MaxHealth * a.HealPercent / ticks)
				local root = Combat.GetRoot(humanoid)
				if root then
					VFX.Emit(root.Position, ctx.Theme, 6, ctx.Color)
				end
			end
			task.wait(0.5)
		end
		sphere:Destroy()
	end)
	return true
end

-- Área que fica no chão causando dano a cada Interval (nuvem, buraco negro...).
-- Pull = força com que puxa NPCs para o centro.
function Abilities.Zone(ctx: Context)
	local a = ctx.Ability
	local ground = groundBelow(ctx, ctx.Target) - Vector3.new(0, 2.8, 0)
	local center = ground + Vector3.new(0, 2.5, 0)
	local interval = a.Interval or 0.5
	VFX.Ring(ground, ctx.Color, a.Radius * 2, a.Duration)
	VFX.Burst(center, ctx.Color, a.Radius, 0.4)
	VFX.Sound(themeSound(ctx), center)
	local core = if a.Pull then VFX.Ball(center + Vector3.new(0, 3, 0), 4, Color3.new(0, 0, 0)) else nil
	if core then
		VFX.Trail(core, ctx.Theme, ctx.Color, 40)
	end

	task.spawn(function()
		local elapsed = 0
		while elapsed < a.Duration and ctx.Player.Parent do
			VFX.Emit(center + Vector3.new((math.random() - 0.5) * a.Radius, 0, (math.random() - 0.5) * a.Radius), ctx.Theme, 12, ctx.Color)
			local targets = Combat.GetTargets(ctx.Player, center, a.Radius)
			if a.Pull then
				for _, humanoid in targets do
					push(humanoid, center, -a.Pull)
				end
			end
			hitAll(ctx, targets, a.TickDamage, center)
			task.wait(interval)
			elapsed += interval
		end
		if core then
			VFX.Retire(core)
		end
		if a.FinalDamage then
			VFX.Burst(center, ctx.Color, a.Radius * 2, 0.5)
			impact(ctx, center, a.Radius)
			hitAll(ctx, Combat.GetTargets(ctx.Player, center, a.Radius), a.FinalDamage, center)
		end
	end)
	return true
end

-- Corte em cone na frente do jogador. Hits = quantos cortes seguidos; Angle = abertura (360 = em volta)
function Abilities.Slash(ctx: Context)
	local a = ctx.Ability
	local angle = a.Angle or 120
	local cosHalf = math.cos(math.rad(math.min(angle, 360) / 2))
	local direction = flatDirection(ctx)
	for i = 1, a.Hits or 1 do
		if ctx.Humanoid.Health <= 0 then
			break
		end
		local origin = ctx.Root.Position
		VFX.Arc(origin, direction, a.Range * 0.8, angle, ctx.Color)
		VFX.Sound("Golpe", origin, 0.9 + math.random() * 0.3)

		local targets: { Humanoid } = {}
		for _, humanoid in Combat.GetTargets(ctx.Player, origin, a.Range) do
			local root = Combat.GetRoot(humanoid)
			if root then
				local offset = root.Position - origin
				offset = Vector3.new(offset.X, 0, offset.Z)
				if offset.Magnitude < 3 or offset.Unit:Dot(direction) >= cosHalf then
					table.insert(targets, humanoid)
					VFX.Emit(root.Position, ctx.Theme, 10, ctx.Color)
				end
			end
		end
		hitAll(ctx, targets, a.Damage, origin)
		if i < (a.Hits or 1) then
			task.wait(a.Interval or 0.12)
		end
	end
	return true
end

return Abilities

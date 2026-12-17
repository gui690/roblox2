-- Abilities: um comportamento por "Kind" (definido em src/shared/Powers.luau).
-- Cada função recebe um contexto (ctx) e retorna false se a habilidade falhou
-- (assim a energia e o cooldown são devolvidos ao jogador).
local RunService = game:GetService("RunService")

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

local function hitAll(ctx: Context, targets: { Humanoid }, damage: number): number
	local a = ctx.Ability
	local total = 0
	for _, humanoid in targets do
		total += Combat.Damage(ctx.Player, humanoid, damage, ctx.Color)
		if a.Slow ~= nil then
			Combat.Slow(humanoid, a.Slow, a.SlowDuration or 2)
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
	Combat.Damage(ctx.Player, best, a.Damage, ctx.Color)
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

return Abilities

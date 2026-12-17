-- VFX: efeitos visuais e sonoros.
-- * Formas Neon (esferas, anéis, feixes) feitas com peças, sem precisar de assets
-- * Partículas por TEMA (Fogo, Raio, Gelo, Vento, Sombra, Estrela...) com texturas do próprio Roblox
-- * Explosões reais (objeto Explosion: tem som e efeito embutidos, mas aqui NÃO causam dano)
-- * Sons e tremor de câmera: o servidor avisa os clientes, que tocam (ver src/client/Effects.luau)
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))

local VFX = {}

local EffectRemote = Net.Get("Effect")

---------------------------------------------------------------------------
-- Partículas

local TEXTURE = {
	Fire = "rbxasset://textures/particles/fire_main.dds",
	Spark = "rbxasset://textures/particles/sparkles_main.dds",
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
}

type Preset = {
	Texture: string,
	Colors: { Color3 },
	Size: { number }, -- tamanho no início e no fim
	Speed: { number }, -- mínimo e máximo
	Lifetime: { number },
	Light: number, -- 0 = normal, 1 = brilha
	Transparency: { number }?,
	Gravity: number?, -- puxa para baixo (negativo) ou sobe (positivo)
	Drag: number?,
}

-- Você pode criar temas novos aqui e usar o nome no campo Theme do poder.
local PRESETS: { [string]: Preset } = {
	Fogo = {
		Texture = TEXTURE.Fire,
		Colors = { Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 80, 20) },
		Size = { 2.2, 0.2 },
		Speed = { 10, 28 },
		Lifetime = { 0.4, 0.8 },
		Light = 1,
		Gravity = 12,
		Drag = 4,
	},
	Raio = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(80, 190, 255) },
		Size = { 1.6, 0 },
		Speed = { 25, 50 },
		Lifetime = { 0.15, 0.4 },
		Light = 1,
		Drag = 6,
	},
	Gelo = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 220, 255) },
		Size = { 1.2, 0.1 },
		Speed = { 8, 20 },
		Lifetime = { 0.5, 1.1 },
		Light = 0.6,
		Gravity = -35,
	},
	Vento = {
		Texture = TEXTURE.Smoke,
		Colors = { Color3.fromRGB(220, 255, 235), Color3.fromRGB(120, 240, 170) },
		Size = { 1.5, 4 },
		Speed = { 25, 45 },
		Lifetime = { 0.3, 0.6 },
		Light = 0.3,
		Transparency = { 0.5, 1 },
		Drag = 5,
	},
	Sombra = {
		Texture = TEXTURE.Smoke,
		Colors = { Color3.fromRGB(120, 50, 200), Color3.fromRGB(15, 5, 25) },
		Size = { 2, 5 },
		Speed = { 5, 14 },
		Lifetime = { 0.6, 1.2 },
		Light = 0,
		Transparency = { 0.2, 1 },
		Gravity = 4,
		Drag = 2,
	},
	Estrela = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 200, 80) },
		Size = { 1.8, 0 },
		Speed = { 15, 40 },
		Lifetime = { 0.5, 1.1 },
		Light = 1,
		Drag = 3,
	},
	Terra = {
		Texture = TEXTURE.Smoke,
		Colors = { Color3.fromRGB(170, 130, 90), Color3.fromRGB(90, 70, 50) },
		Size = { 2.5, 5 },
		Speed = { 8, 18 },
		Lifetime = { 0.6, 1.2 },
		Light = 0,
		Transparency = { 0.3, 1 },
		Gravity = -10,
		Drag = 3,
	},
	Agua = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(60, 150, 255) },
		Size = { 1.4, 0.3 },
		Speed = { 15, 32 },
		Lifetime = { 0.5, 1 },
		Light = 0.4,
		Gravity = -60, -- gotas caem
		Drag = 1,
	},
	Veneno = {
		Texture = TEXTURE.Smoke,
		Colors = { Color3.fromRGB(170, 255, 80), Color3.fromRGB(40, 90, 20) },
		Size = { 1.5, 4.5 },
		Speed = { 3, 9 },
		Lifetime = { 0.8, 1.6 },
		Light = 0.2,
		Transparency = { 0.3, 1 },
		Gravity = 5, -- sobe devagar
		Drag = 2,
	},
	Sangue = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 20, 40) },
		Size = { 1.4, 0 },
		Speed = { 20, 40 },
		Lifetime = { 0.2, 0.5 },
		Light = 0.8,
		Gravity = -30,
		Drag = 4,
	},
	Natureza = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(200, 255, 150), Color3.fromRGB(50, 160, 60) },
		Size = { 1.2, 0.4 },
		Speed = { 6, 16 },
		Lifetime = { 0.8, 1.5 },
		Light = 0.3,
		Gravity = -8, -- folhas caindo devagar
		Drag = 2,
	},
	Vazio = {
		Texture = TEXTURE.Smoke,
		Colors = { Color3.fromRGB(200, 120, 255), Color3.fromRGB(5, 0, 15) },
		Size = { 3, 0.5 }, -- encolhe: parece ser sugado
		Speed = { 10, 22 },
		Lifetime = { 0.5, 1 },
		Light = 0.5,
		Transparency = { 0.1, 1 },
		Drag = 6,
	},
	Impacto = {
		Texture = TEXTURE.Spark,
		Colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255) },
		Size = { 1, 0 },
		Speed = { 15, 30 },
		Lifetime = { 0.15, 0.35 },
		Light = 1,
		Drag = 6,
	},
	Poeira = {
		Texture = TEXTURE.Smoke,
		Colors = { Color3.fromRGB(150, 140, 130), Color3.fromRGB(90, 85, 80) },
		Size = { 3, 7 },
		Speed = { 6, 14 },
		Lifetime = { 0.8, 1.4 },
		Light = 0,
		Transparency = { 0.4, 1 },
		Drag = 3,
	},
}

local function configure(emitter: ParticleEmitter, presetName: string, color: Color3?)
	local preset = PRESETS[presetName] or PRESETS.Impacto
	emitter.Texture = preset.Texture
	local first = color or preset.Colors[1]
	local last = if color then color:Lerp(Color3.new(0, 0, 0), 0.3) else preset.Colors[2]
	-- com cor personalizada, mantém o "brilho branco" do começo de algumas partículas
	if color and preset.Colors[1] == Color3.fromRGB(255, 255, 255) then
		first = Color3.new(1, 1, 1)
		last = color
	end
	emitter.Color = ColorSequence.new(first, last)
	emitter.Size = NumberSequence.new(preset.Size[1], preset.Size[2])
	emitter.Speed = NumberRange.new(preset.Speed[1], preset.Speed[2])
	emitter.Lifetime = NumberRange.new(preset.Lifetime[1], preset.Lifetime[2])
	emitter.LightEmission = preset.Light
	local t = preset.Transparency or { 0, 1 }
	emitter.Transparency = NumberSequence.new(t[1], t[2])
	emitter.Acceleration = Vector3.new(0, preset.Gravity or 0, 0)
	emitter.Drag = preset.Drag or 0
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
end

-- Explosão de partículas num ponto
function VFX.Emit(position: Vector3, presetName: string, count: number, color: Color3?)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.2
	holder.CFrame = CFrame.new(position)
	holder.Parent = workspace:FindFirstChild("Efeitos") or workspace
	local emitter = Instance.new("ParticleEmitter")
	configure(emitter, presetName, color)
	emitter.Parent = holder
	emitter:Emit(count)
	Debris:AddItem(holder, 2.5)
end

-- Rastro contínuo preso a uma peça (ex.: projétil). Some junto com a peça.
function VFX.Trail(part: BasePart, presetName: string, color: Color3?, rate: number?)
	local emitter = Instance.new("ParticleEmitter")
	configure(emitter, presetName, color)
	emitter.Speed = NumberRange.new(1, 4)
	emitter.Rate = rate or 60
	emitter.LockedToPart = false
	emitter.Parent = part
	return emitter
end

-- Some com a peça, mas deixa as partículas já lançadas terminarem
function VFX.Retire(part: BasePart)
	part.Transparency = 1
	for _, child in part:GetDescendants() do
		if child:IsA("ParticleEmitter") then
			child.Enabled = false
		elseif child:IsA("Light") then
			child:Destroy()
		end
	end
	Debris:AddItem(part, 1.5)
end

-- Explosão "de verdade" do Roblox: luz, fumaça e SOM embutidos. Não causa dano.
function VFX.Explosion(position: Vector3, radius: number)
	local explosion = Instance.new("Explosion")
	explosion.Position = position
	explosion.BlastRadius = radius
	explosion.BlastPressure = 0 -- não empurra nada
	explosion.DestroyJointRadiusPercent = 0 -- não mata ninguém (o dano é do nosso sistema)
	explosion.ExplosionType = Enum.ExplosionType.NoCraters
	explosion.Parent = workspace
end

---------------------------------------------------------------------------
-- Sons e tremor (tocados pelos clientes)

-- Toca um som de src/shared/Sounds.luau nesta posição para todos por perto
function VFX.Sound(name: string, position: Vector3, pitch: number?)
	EffectRemote:FireAllClients("Sound", name, position, pitch)
end

-- Toca uma animação de src/shared/Poses.luau no personagem (R15), para todos verem
function VFX.Animate(model: Model, poseName: string, speed: number?)
	EffectRemote:FireAllClients("Anim", model, poseName, speed)
end

-- Treme a câmera de quem estiver até "radius" studs (força 0.3 = leve, 1.5 = forte)
function VFX.Shake(position: Vector3, intensity: number, radius: number)
	EffectRemote:FireAllClients("Shake", position, intensity, radius)
end

---------------------------------------------------------------------------
-- Formas

local folder = workspace:FindFirstChild("Efeitos")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Efeitos"
	folder.Parent = workspace
end
VFX.Folder = folder

local function newPart(shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function fadeAndGrow(part: BasePart, goalSize: Vector3, duration: number)
	TweenService:Create(
		part,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = goalSize, Transparency = 1 }
	):Play()
	Debris:AddItem(part, duration + 0.1)
end

-- Esfera que o código move manualmente (projéteis)
function VFX.Ball(position: Vector3, size: number, color: Color3): Part
	local p = newPart(Enum.PartType.Ball)
	p.Size = Vector3.one * size
	p.Color = color
	p.CFrame = CFrame.new(position)
	p.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = size * 4
	light.Brightness = 3
	light.Parent = p
	return p
end

-- Explosão esférica que cresce e some
function VFX.Burst(position: Vector3, color: Color3, diameter: number, duration: number?)
	local d = duration or 0.45
	local p = newPart(Enum.PartType.Ball)
	p.Size = Vector3.one * (diameter * 0.25)
	p.Color = color
	p.Transparency = 0.15
	p.CFrame = CFrame.new(position)
	p.Parent = folder
	fadeAndGrow(p, Vector3.one * diameter, d)
end

-- Anel achatado no chão (aviso de ataque ou onda de choque)
function VFX.Ring(position: Vector3, color: Color3, diameter: number, duration: number, grow: boolean?)
	local p = newPart(Enum.PartType.Cylinder)
	p.Color = color
	p.Transparency = 0.4
	p.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	if grow then
		p.Size = Vector3.new(0.3, diameter * 0.2, diameter * 0.2)
		p.Parent = folder
		fadeAndGrow(p, Vector3.new(0.3, diameter, diameter), duration)
	else
		p.Size = Vector3.new(0.3, diameter, diameter)
		p.Parent = folder
		Debris:AddItem(p, duration)
	end
end

-- Coluna vertical (raio caindo do céu)
function VFX.Pillar(position: Vector3, color: Color3, diameter: number, height: number, duration: number)
	local p = newPart(Enum.PartType.Cylinder)
	p.Color = color
	p.Size = Vector3.new(height, diameter, diameter)
	p.CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = folder
	fadeAndGrow(p, Vector3.new(height, diameter * 0.1, diameter * 0.1), duration)
end

-- Feixe reto entre dois pontos
function VFX.Beam(from: Vector3, to: Vector3, color: Color3, width: number, duration: number)
	local length = (to - from).Magnitude
	if length < 0.05 then
		return
	end
	local p = newPart()
	p.Color = color
	p.Size = Vector3.new(width, width, length)
	p.CFrame = CFrame.lookAt((from + to) / 2, to)
	p.Parent = folder
	fadeAndGrow(p, Vector3.new(0.05, 0.05, length), duration)
end

-- Espinho de pedra que sobe do chão e depois afunda
function VFX.Spike(position: Vector3, color: Color3, width: number, height: number, duration: number)
	local p = newPart()
	p.Material = Enum.Material.Slate
	p.Color = color
	p.Size = Vector3.new(width, height, width)
	local tilt = CFrame.Angles(math.rad(math.random(-18, 18)), math.rad(math.random(0, 360)), math.rad(math.random(-18, 18)))
	local up = CFrame.new(position + Vector3.new(0, height * 0.3, 0)) * tilt
	local down = up - Vector3.new(0, height, 0)
	p.CFrame = down
	p.Parent = folder
	TweenService:Create(p, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = up }):Play()
	task.delay(duration, function()
		if p.Parent then
			TweenService:Create(p, TweenInfo.new(0.4), { CFrame = down, Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(p, duration + 0.5)
end

-- Parede que o código move (ondas). Use VFX.Retire para tirar.
function VFX.Wall(position: Vector3, direction: Vector3, width: number, height: number, color: Color3): Part
	local p = newPart()
	p.Color = color
	p.Transparency = 0.35
	p.Size = Vector3.new(width, height, 2)
	p.CFrame = CFrame.lookAt(position, position + direction)
	p.Parent = folder
	return p
end

-- Arco de corte na frente do personagem (angleDeg = abertura em graus)
function VFX.Arc(center: Vector3, direction: Vector3, radius: number, angleDeg: number, color: Color3)
	local half = math.rad(math.min(angleDeg, 359) / 2)
	local segments = math.max(4, math.floor(angleDeg / 20))
	local tilt = (math.random() - 0.5) * 0.8 -- cada corte numa inclinação diferente
	local previous: Vector3? = nil
	for i = 0, segments do
		local t = -half + (2 * half) * i / segments
		local d = CFrame.fromAxisAngle(Vector3.yAxis, t):VectorToWorldSpace(direction)
		local point = center + d * radius + Vector3.new(0, t * tilt * radius * 0.4, 0)
		if previous then
			VFX.Beam(previous, point, color, 0.8, 0.25)
		end
		previous = point
	end
end

-- Raio em zigue-zague entre dois pontos
function VFX.Lightning(from: Vector3, to: Vector3, color: Color3, width: number?)
	local w = width or 0.5
	local segments = math.max(3, math.floor((to - from).Magnitude / 6))
	local last = from
	for i = 1, segments do
		local alpha = i / segments
		local point = from:Lerp(to, alpha)
		if i < segments then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 4
		end
		VFX.Beam(last, point, color, w, 0.3)
		last = point
	end
end

-- Bloco de gelo em volta de um alvo congelado
function VFX.IceBlock(position: Vector3, duration: number)
	local p = newPart()
	p.Material = Enum.Material.Ice
	p.Color = Color3.fromRGB(180, 230, 255)
	p.Transparency = 0.35
	p.Size = Vector3.new(5, 7, 5)
	p.CFrame = CFrame.new(position)
	p.Parent = folder
	task.delay(duration, function()
		if p.Parent then
			fadeAndGrow(p, p.Size * 1.2, 0.3)
		end
	end)
end

-- Esfera presa ao personagem (escudo). Retorna a peça para quem chamou remover.
function VFX.AttachSphere(root: BasePart, color: Color3, diameter: number): Part
	local p = newPart(Enum.PartType.Ball)
	p.Anchored = false
	p.Massless = true
	p.Material = Enum.Material.ForceField
	p.Color = color
	p.Size = Vector3.one * diameter
	p.CFrame = root.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = p
	weld.Parent = p
	p.Parent = root.Parent
	return p
end

-- Aura de TÍTULO (conquistas Ouro e Míticas): partículas em volta do corpo, luz e,
-- se Halo, uma auréola de orbes brilhantes em cima da cabeça. Se Rainbow, as cores vão trocando.
-- Retorna uma função que remove tudo.
function VFX.AttachTitleAura(
	character: Model,
	aura: { Theme: string, Color: Color3, Rate: number, Light: number, Halo: boolean, Rainbow: { Color3 }? }
): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local head = character:FindFirstChild("Head") :: BasePart?
	if not root then
		return function() end
	end
	local created: { Instance } = {}
	local emitters: { ParticleEmitter } = {}

	-- Partículas saindo do corpo inteiro (forma de caixa em volta do personagem)
	local body = newPart()
	body.Name = "AuraTitulo"
	body.Anchored = false
	body.Massless = true
	body.Transparency = 1
	body.Size = Vector3.new(3, 5, 2)
	body.CFrame = root.CFrame
	local bodyWeld = Instance.new("WeldConstraint")
	bodyWeld.Part0 = root
	bodyWeld.Part1 = body
	bodyWeld.Parent = body
	body.Parent = character
	table.insert(created, body)

	local main = Instance.new("ParticleEmitter")
	configure(main, aura.Theme, aura.Color)
	main.Shape = Enum.ParticleEmitterShape.Box
	main.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	main.Rate = aura.Rate
	main.Speed = NumberRange.new(1, 3)
	main.Lifetime = NumberRange.new(0.6, 1.2)
	main.Size = NumberSequence.new(0.6, 0)
	main.EmissionDirection = Enum.NormalId.Top
	main.Acceleration = Vector3.new(0, 4, 0)
	main.SpreadAngle = Vector2.new(15, 15)
	main.Parent = body
	table.insert(emitters, main)

	local light = Instance.new("PointLight")
	light.Color = aura.Color
	light.Range = aura.Light * 1.5
	light.Brightness = 1.5
	light.Parent = body

	-- Auréola: anel de orbes em cima da cabeça
	if aura.Halo and head then
		local halo = newPart()
		halo.Name = "Aureola"
		halo.Anchored = false
		halo.Massless = true
		halo.Transparency = 1
		halo.Size = Vector3.new(0.2, 0.2, 0.2)
		halo.CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 1, 0)
		halo.Parent = character
		table.insert(created, halo)

		local orbs = 8
		for i = 1, orbs do
			local angle = (i / orbs) * math.pi * 2
			local orb = newPart(Enum.PartType.Ball)
			orb.Anchored = false
			orb.Massless = true
			orb.Color = aura.Color
			orb.Size = Vector3.one * 0.35
			orb.CFrame = halo.CFrame * CFrame.new(math.cos(angle) * 1.1, 0, math.sin(angle) * 1.1)
			local orbWeld = Instance.new("WeldConstraint")
			orbWeld.Part0 = halo
			orbWeld.Part1 = orb
			orbWeld.Parent = orb
			orb.Parent = halo
		end

		local haloWeld = Instance.new("WeldConstraint")
		haloWeld.Part0 = head
		haloWeld.Part1 = halo
		haloWeld.Parent = halo

		local sparkle = Instance.new("ParticleEmitter")
		configure(sparkle, "Estrela", aura.Color)
		sparkle.Rate = 6
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.Size = NumberSequence.new(0.4, 0)
		sparkle.Parent = halo
		table.insert(emitters, sparkle)
	end

	-- Arco-íris: troca a cor aos poucos
	local alive = true
	if aura.Rainbow and #aura.Rainbow > 0 then
		local colors = aura.Rainbow
		task.spawn(function()
			local index = 1
			while alive and body.Parent do
				index = index % #colors + 1
				local color = colors[index]
				for _, emitter in emitters do
					emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
				end
				light.Color = color
				if aura.Halo then
					local halo = character:FindFirstChild("Aureola")
					if halo then
						for _, orb in halo:GetChildren() do
							if orb:IsA("BasePart") then
								orb.Color = color
							end
						end
					end
				end
				task.wait(0.6)
			end
		end)
	end

	return function()
		alive = false
		for _, item in created do
			item:Destroy()
		end
	end
end

-- Aura do Despertar: brilho + partículas. Retorna uma função que remove tudo.
function VFX.AttachAura(character: Model, color: Color3, theme: string?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart")
	local highlight = Instance.new("Highlight")
	highlight.FillColor = color
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.6
	highlight.Parent = character

	local emitter: ParticleEmitter? = nil
	if root then
		local e = Instance.new("ParticleEmitter")
		configure(e, theme or "Estrela", color)
		e.Rate = 45
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(25, 25)
		e.EmissionDirection = Enum.NormalId.Top
		e.Acceleration = Vector3.new(0, 6, 0)
		e.Parent = root
		emitter = e
	end

	return function()
		highlight:Destroy()
		if emitter then
			emitter:Destroy()
		end
	end
end

return VFX

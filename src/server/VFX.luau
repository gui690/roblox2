-- VFX: efeitos visuais simples feitos com peças Neon (não precisam de assets).
-- Depois você pode trocar por ParticleEmitters/MeshParts mais bonitos.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local VFX = {}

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

-- Aura do Despertar: brilho + partículas. Retorna uma função que remove tudo.
function VFX.AttachAura(character: Model, color: Color3): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart")
	local highlight = Instance.new("Highlight")
	highlight.FillColor = color
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.6
	highlight.Parent = character

	local emitter: ParticleEmitter? = nil
	if root then
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(color)
		e.LightEmission = 1
		e.Rate = 40
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(25, 25)
		e.EmissionDirection = Enum.NormalId.Top
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new(0.2, 1)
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

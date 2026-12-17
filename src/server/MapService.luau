-- MapService: monta as áreas do mapa por código (acampamento, arena do chefe e placas).
-- Quando quiser um mapa feito à mão no Studio, é só apagar a chamada no init.
local EnemyConfig = require(script.Parent.EnemyConfig)

local MapService = {}

local folder = Instance.new("Folder")
folder.Name = "Mapa"
folder.Parent = workspace

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = folder
	return p
end

-- Disco colorido no chão
local function floorDisc(center: Vector3, radius: number, color: Color3, material: Enum.Material, lift: number?)
	part({
		Name = "Chao",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, radius * 2, radius * 2),
		CFrame = CFrame.new(center.X, -0.4 + (lift or 0), center.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material,
	})
end

-- Placa flutuante com texto
local function sign(position: Vector3, text: string, color: Color3)
	local anchor = part({
		Name = "Placa",
		Size = Vector3.one,
		Position = position,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(320, 60)
	billboard.MaxDistance = 400
	billboard.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = billboard
end

-- Seta no chão apontando de "from" para "to"
local function path(from: Vector3, to: Vector3, color: Color3)
	local flatFrom = Vector3.new(from.X, 0.03, from.Z)
	local flatTo = Vector3.new(to.X, 0.03, to.Z)
	local length = (flatTo - flatFrom).Magnitude
	part({
		Name = "Caminho",
		Size = Vector3.new(6, 0.1, length),
		CFrame = CFrame.lookAt((flatFrom + flatTo) / 2, flatTo),
		Color = color,
		Material = Enum.Material.Cobblestone,
		CanCollide = false,
	})
end

function MapService.Start()
	local spawnPoint = Vector3.new(0, 0, 30)

	-- Área de treino
	sign(Vector3.new(0, 12, -25), "Bonecos de Treino", Color3.fromRGB(230, 200, 150))

	-- Acampamento
	local camp = EnemyConfig.Camp
	floorDisc(camp.Center, camp.Radius + 8, Color3.fromRGB(45, 35, 55), Enum.Material.Ground)
	sign(camp.Center + Vector3.new(0, 18, 0), "⚔ " .. camp.Name, Color3.fromRGB(190, 130, 255))
	path(spawnPoint, camp.Center + (spawnPoint - camp.Center).Unit * (camp.Radius + 8), Color3.fromRGB(90, 80, 90))
	-- algumas tendas/rochas para dar cobertura dos arqueiros
	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2 + 0.4
		local position = camp.Center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (camp.Radius * 0.6)
		part({
			Name = "Rocha",
			Size = Vector3.new(6, 5, 6),
			CFrame = CFrame.new(position + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, angle, 0.15),
			Color = Color3.fromRGB(70, 65, 75),
			Material = Enum.Material.Rock,
		})
	end

	-- Arena do chefe
	local boss = EnemyConfig.Boss
	local center = boss.ArenaCenter
	floorDisc(center, boss.ArenaRadius + 4, Color3.fromRGB(40, 20, 25), Enum.Material.Basalt)
	floorDisc(center, boss.ArenaRadius - 6, Color3.fromRGB(70, 25, 30), Enum.Material.CrackedLava, 0.05)
	sign(center + Vector3.new(0, 40, 0), "👹 Arena do Chefe", boss.Color)
	path(spawnPoint, center + (spawnPoint - center).Unit * (boss.ArenaRadius + 4), Color3.fromRGB(90, 50, 50))

	local pillars = 10
	for i = 1, pillars do
		local angle = (i / pillars) * math.pi * 2
		local position = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * boss.ArenaRadius
		part({
			Name = "Pilar",
			Size = Vector3.new(4, 22, 4),
			Position = position + Vector3.new(0, 11, 0),
			Color = Color3.fromRGB(35, 30, 35),
			Material = Enum.Material.Slate,
		})
		part({
			Name = "Chama",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 3,
			Position = position + Vector3.new(0, 23.5, 0),
			Color = boss.Color,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
end

return MapService

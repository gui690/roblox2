-- DummyService: cria bonecos de treino que renascem depois de derrotados.
-- Dica: depois você pode trocar por NPCs inimigos que andam e atacam.
local DummyService = {}

local DUMMY_HEALTH = 200
local RESPAWN_TIME = 4

local folder = Instance.new("Folder")
folder.Name = "Bonecos"
folder.Parent = workspace

local function part(name: string, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function build(cframe: CFrame, name: string): Model
	local model = Instance.new("Model")
	model.Name = name

	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.fromRGB(200, 160, 110))
	root.Anchored = true
	root.CFrame = cframe
	root.Parent = model

	local head = part("Head", Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(230, 200, 150))
	head.Shape = Enum.PartType.Ball
	head.CFrame = cframe * CFrame.new(0, 1.7, 0)
	head.Parent = model
	weld(root, head)

	local pole = part("Poste", Vector3.new(0.6, 3, 0.6), Color3.fromRGB(110, 80, 50))
	pole.Material = Enum.Material.Wood
	pole.CFrame = cframe * CFrame.new(0, -2.5, 0)
	pole.Parent = model
	weld(root, pole)

	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.MaxHealth = DUMMY_HEALTH
	humanoid.Health = DUMMY_HEALTH
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
	humanoid.Parent = model

	model.PrimaryPart = root
	model.Parent = folder
	return model
end

local function spawnDummy(cframe: CFrame, name: string)
	local model = build(cframe, name)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		task.wait(RESPAWN_TIME)
		model:Destroy()
		spawnDummy(cframe, name)
	end)
end

function DummyService.Start()
	-- Um semicírculo de bonecos na frente do spawn
	local center = Vector3.new(0, 4, -10)
	local count = 7
	for i = 1, count do
		local angle = math.rad(-70 + (140 / (count - 1)) * (i - 1))
		local position = center + Vector3.new(math.sin(angle) * 30, 0, -math.cos(angle) * 30)
		spawnDummy(CFrame.lookAt(position, Vector3.new(center.X, position.Y, 30)), "Boneco de Treino")
	end
end

return DummyService

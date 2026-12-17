-- Effects (cliente): toca os sons e treme a câmera quando o servidor manda.
-- Ao entrar, testa os candidatos de cada som (src/shared/Sounds.luau) e usa o
-- primeiro que carregar. Se nenhum carregar, aquele som simplesmente não toca.
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Net = require(Shared:WaitForChild("Net"))
local Options = require(Shared:WaitForChild("Options"))
local PoseAnimator = require(script.Parent:WaitForChild("PoseAnimator"))

local player = Players.LocalPlayer

local Effects = {}

-- Qual ID cada som vai usar. Começa com o primeiro candidato e é corrigido após o teste.
local chosen: { [string]: string } = {}
for name, def in Sounds.List do
	chosen[name] = def.Ids[1]
end

task.spawn(function()
	local probes: { Sound } = {}
	local status: { [string]: boolean } = {}
	for _, def in Sounds.List do
		for _, id in def.Ids do
			if status[id] == nil then
				status[id] = false
				local probe = Instance.new("Sound")
				probe.SoundId = id
				table.insert(probes, probe)
			end
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(probes, function(contentId, fetchStatus)
			if fetchStatus == Enum.AssetFetchStatus.Success then
				status[contentId] = true
			end
		end)
	end)
	local missing = {}
	for name, def in Sounds.List do
		local found = nil
		for _, id in def.Ids do
			if status[id] then
				found = id
				break
			end
		end
		if found then
			chosen[name] = found
		else
			table.insert(missing, name)
		end
	end
	for _, probe in probes do
		probe:Destroy()
	end
	if #missing > 0 then
		table.sort(missing)
		warn("[Sons] nenhum candidato carregou para: " .. table.concat(missing, ", ") .. " (troque os IDs em Shared/Sounds)")
	end
end)

local function makeSound(name: string, pitch: number?): Sound?
	local def = Sounds.List[name]
	local id = chosen[name]
	if not def or not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = def.Volume or 0.5
	-- pequena variação de tom para sons repetidos não cansarem
	sound.PlaybackSpeed = (pitch or 1) * (def.Pitch or 1) * (0.94 + math.random() * 0.12)
	return sound
end

-- Som 3D numa posição do mundo
function Effects.PlayAt(name: string, position: Vector3, pitch: number?)
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - position).Magnitude > Sounds.MaxDistance then
		return
	end
	local sound = makeSound(name, pitch)
	if not sound then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	sound.RollOffMaxDistance = Sounds.MaxDistance
	sound.RollOffMinDistance = 12
	sound.Parent = attachment
	sound:Play()
	Debris:AddItem(attachment, 6)
end

-- Som de interface (sem posição, mesmo volume em qualquer lugar)
function Effects.Play(name: string, pitch: number?)
	local sound = makeSound(name, pitch)
	if not sound then
		return
	end
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 6)
end

---------------------------------------------------------------------------
-- Tremor de câmera

local trauma = 0 -- 0 a 1; o tremor é trauma², então impactos fracos quase não tremem
local shaking = false

function Effects.Shake(intensity: number)
	if Options.Get(player, "NoShake") then
		return
	end
	trauma = math.min(1, trauma + intensity * 0.5)
end

RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if trauma > 0 then
		trauma = math.max(0, trauma - dt * 1.6)
		local power = trauma * trauma * 1.2
		local t = os.clock() * 25
		humanoid.CameraOffset = Vector3.new(
			math.noise(t, 0) * power,
			math.noise(0, t) * power,
			math.noise(t, t) * power * 0.5
		)
		shaking = true
	elseif shaking then
		humanoid.CameraOffset = Vector3.zero
		shaking = false
	end
end)

---------------------------------------------------------------------------
-- Pedidos do servidor

Net.Get("Effect").OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "Sound" then
		Effects.PlayAt(a, b, c)
	elseif kind == "Anim" then
		-- "a" pode ser nil se o personagem estiver longe demais e não tiver carregado
		if typeof(a) == "Instance" and a:IsA("Model") then
			PoseAnimator.Play(a, b, c)
		end
	elseif kind == "Shake" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local distance = (root.Position - a).Magnitude
			if distance < c then
				Effects.Shake(b * (1 - distance / c))
			end
		end
	end
end)

-- Som de subir de nível
local lastLevel = player:GetAttribute("Level")
player:GetAttributeChangedSignal("Level"):Connect(function()
	local level = player:GetAttribute("Level")
	if lastLevel and level and level > lastLevel then
		Effects.Play("Vitoria")
	end
	lastLevel = level
end)

return Effects

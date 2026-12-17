-- PoseAnimator: toca as animações de src/shared/Poses.luau girando as juntas (Motor6D)
-- do personagem. Funciona por cima das animações normais (andar, parado), então o
-- personagem continua andando enquanto ataca.
-- Cada cliente anima todos os personagens localmente (o servidor só avisa quem/qual).
-- Só funciona em personagens R15 (em R6 as juntas não existem com esses nomes).
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Poses = require(Shared:WaitForChild("Poses"))

local PoseAnimator = {}

-- Junta -> peça onde o Motor6D fica no R15
local JOINTS = {
	RightShoulder = "RightUpperArm",
	LeftShoulder = "LeftUpperArm",
	RightElbow = "RightLowerArm",
	LeftElbow = "LeftLowerArm",
	Waist = "UpperTorso",
	Neck = "Head",
	RightHip = "RightUpperLeg",
	LeftHip = "LeftUpperLeg",
	RightKnee = "RightLowerLeg",
	LeftKnee = "LeftLowerLeg",
}

local IDENTITY = CFrame.identity

type Key = { Time: number, Hold: number, Pose: { [string]: CFrame } }

-- Converte graus em CFrames uma vez só
local compiled: { [string]: { Key } } = {}
for name, keys in Poses.List do
	local list: { Key } = {}
	for _, key in keys do
		local pose = {}
		for joint, angles in key.Pose or {} do
			pose[joint] = CFrame.fromEulerAnglesYXZ(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
		end
		table.insert(list, { Time = math.max(0.01, key.Time or 0.1), Hold = key.Hold or 0, Pose = pose })
	end
	if #list == 0 or next(list[#list].Pose) ~= nil then
		table.insert(list, { Time = 0.25, Hold = 0, Pose = {} })
	end
	compiled[name] = list
end

-- C0 original de cada junta (guardado na primeira vez que a junta é usada)
local baseC0: { [Motor6D]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

type Rig = { [string]: Motor6D }
type Track = {
	Rig: Rig,
	Keys: { Key },
	Index: number,
	Elapsed: number,
	Speed: number,
	From: { [string]: CFrame },
	Current: { [string]: CFrame },
}

local active: { [Model]: Track } = {}

local function findRig(model: Model): Rig?
	local rig: Rig = {}
	local count = 0
	for joint, partName in JOINTS do
		local part = model:FindFirstChild(partName)
		local motor = part and part:FindFirstChild(joint)
		if motor and motor:IsA("Motor6D") then
			rig[joint] = motor
			if not baseC0[motor] then
				baseC0[motor] = motor.C0
			end
			count += 1
		end
	end
	return if count > 0 then rig else nil
end

local function apply(track: Track, joint: string, offset: CFrame)
	local motor = track.Rig[joint]
	local base = baseC0[motor]
	if motor and base and motor.Parent then
		motor.C0 = base * offset
	end
end

-- Toca a animação "name" no personagem. speed 2 = duas vezes mais rápido.
function PoseAnimator.Play(model: Model, name: string, speed: number?)
	local keys = compiled[name]
	if not keys or not model or not model.Parent then
		return
	end
	local rig = findRig(model)
	if not rig then
		return
	end
	-- começa de onde a animação anterior parou (sem "pulo")
	local previous = active[model]
	local current = if previous then table.clone(previous.Current) else {}
	active[model] = {
		Rig = rig,
		Keys = keys,
		Index = 1,
		Elapsed = 0,
		Speed = speed or 1,
		From = table.clone(current),
		Current = current,
	}
end

RunService.RenderStepped:Connect(function(dt)
	for model, track in active do
		if not model.Parent then
			active[model] = nil
			continue
		end
		local key = track.Keys[track.Index]
		track.Elapsed += dt * track.Speed
		local alpha = math.clamp(track.Elapsed / key.Time, 0, 1)
		local eased = 1 - (1 - alpha) * (1 - alpha) -- rápido no começo, suave no fim

		for joint in track.Rig do
			local from = track.From[joint] or IDENTITY
			local to = key.Pose[joint] or IDENTITY
			local offset = from:Lerp(to, eased)
			track.Current[joint] = offset
			apply(track, joint, offset)
		end

		if track.Elapsed >= key.Time + key.Hold then
			track.Index += 1
			track.Elapsed = 0
			track.From = table.clone(track.Current)
			if track.Index > #track.Keys then
				for joint in track.Rig do
					apply(track, joint, IDENTITY)
				end
				active[model] = nil
			end
		end
	end
end)

return PoseAnimator

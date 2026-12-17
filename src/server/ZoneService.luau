-- ZoneService: zona segura e arena PvP.
--   * Marca em que zona cada jogador está (Attribute "Zone": "Segura", "Arena" ou nada)
--   * Cura rápido quem está na zona segura
--   * Abates de jogadores: contador PvPKills, XP extra, sequências e anúncios
-- As regras de quem pode machucar quem ficam em Zones.CanPvP (usado pelo Combat).
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent.DataService)
local Combat = require(script.Parent.Combat)
local VFX = require(script.Parent.VFX)

local ZoneService = {}

local TICK = 0.2
local Notify = Net.Get("Notify")
local ORANGE = Color3.fromRGB(255, 150, 60)

local streaks: { [Player]: number } = {}

local function onPlayerKill(attacker: Player, victim: Player)
	local arena = Zones.Arena
	local streak = (streaks[attacker] or 0) + 1
	streaks[attacker] = streak

	DataService.AddStat(attacker, "PvPKills", 1)
	if streak > (attacker:GetAttribute("BestStreak") or 0) then
		attacker:SetAttribute("BestStreak", streak) -- recorde salvo (conquistas)
	end
	local xp = arena.KillXP + math.min(arena.StreakXPMax, arena.StreakXP * (streak - 1))

	-- Encerrou a sequência de alguém? Bônus e anúncio
	local victimStreak = streaks[victim] or 0
	streaks[victim] = 0
	if victimStreak >= 3 then
		xp += arena.EndStreakBonus * victimStreak
		Notify:FireAllClients(
			("⚔ %s encerrou a sequência de %d abates de %s!"):format(attacker.DisplayName, victimStreak, victim.DisplayName),
			ORANGE
		)
	end

	DataService.AddXP(attacker, xp)
	Notify:FireClient(attacker, ("🥊 Abate na arena! +%d XP  (sequência: %d)"):format(xp, streak), ORANGE)

	if table.find(arena.AnnounceStreaks, streak) then
		Notify:FireAllClients(("🔥 %s está com %d abates seguidos na Arena!"):format(attacker.DisplayName, streak), ORANGE)
		local root = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			VFX.Emit(root.Position, "Fogo", 40)
			VFX.Sound("Vitoria", root.Position)
		end
	end
end

local function update(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	local zone = Zones.At(root.Position)
	if player:GetAttribute("Zone") ~= zone then
		player:SetAttribute("Zone", zone)
	end

	if zone == "Segura" and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * Zones.Safe.HealPerSecond * TICK)
	end
end

function ZoneService.Start()
	Combat.OnDamaged(function(attacker, humanoid)
		if humanoid.Health > 0 then
			return
		end
		local model = humanoid.Parent
		local victim = model and Players:GetPlayerFromCharacter(model)
		if victim and victim ~= attacker then
			onPlayerKill(attacker, victim)
		end
	end)

	local function setup(player: Player)
		-- Morreu para inimigo, caiu do mapa etc.: a sequência acaba ao renascer
		player.CharacterAdded:Connect(function()
			streaks[player] = 0
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		setup(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		streaks[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, player in Players:GetPlayers() do
				update(player)
			end
		end
	end)
end

return ZoneService

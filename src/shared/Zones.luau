-- Zones: zona segura e arena PvP. Servidor e cliente leem daqui.
--
-- PvPMode:
--   "Arena"     = jogadores só se machucam quando OS DOIS estão dentro da Arena PvP (padrão)
--   "Livre"     = PvP em todo o mapa, menos na zona segura
--   "Desligado" = poderes nunca acertam outros jogadores
local Zones = {}

Zones.PvPMode = "Arena"

-- Zona segura: em volta do spawn e dos placares. Ninguém leva dano de jogadores
-- nem de inimigos, e a vida se recupera rápido.
Zones.Safe = {
	Name = "Zona Segura",
	Center = Vector3.new(0, 0, 40),
	Radius = 34,
	HealPerSecond = 0.15, -- fração da vida máxima por segundo
	Color = Color3.fromRGB(110, 230, 140),
}

-- Arena PvP: depois dos bonecos de treino (caminho vermelho)
Zones.Arena = {
	Name = "Arena PvP",
	Center = Vector3.new(0, 0, -160),
	Radius = 45,
	Color = Color3.fromRGB(255, 80, 80),
	-- Recompensas por derrotar jogadores na arena
	KillXP = 60, -- XP extra por abate (além do XP normal)
	StreakXP = 20, -- +XP por abate para cada abate seguido (até StreakXPMax)
	StreakXPMax = 200,
	AnnounceStreaks = { 3, 5, 10, 15, 20 }, -- avisa o servidor inteiro nessas sequências
	EndStreakBonus = 50, -- XP por abate da sequência que você encerrou (sequências de 3+)
}

-- Altura máxima acima do chão que ainda conta como "dentro" (pulos, voo do Blink)
local MAX_HEIGHT = 60

local function inside(zone: { Center: Vector3, Radius: number }, position: Vector3): boolean
	local offset = position - zone.Center
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= zone.Radius and offset.Y > -20 and offset.Y < MAX_HEIGHT
end

-- "Segura", "Arena" ou nil (mapa aberto)
function Zones.At(position: Vector3): string?
	if inside(Zones.Safe, position) then
		return "Segura"
	elseif inside(Zones.Arena, position) then
		return "Arena"
	end
	return nil
end

function Zones.IsSafe(position: Vector3): boolean
	return inside(Zones.Safe, position)
end

-- Um jogador em "attackerPosition" pode machucar outro em "targetPosition"?
function Zones.CanPvP(attackerPosition: Vector3, targetPosition: Vector3): boolean
	if Zones.PvPMode == "Desligado" then
		return false
	end
	local a, b = Zones.At(attackerPosition), Zones.At(targetPosition)
	if a == "Segura" or b == "Segura" then
		return false
	end
	if Zones.PvPMode == "Arena" then
		return a == "Arena" and b == "Arena"
	end
	return true
end

return Zones

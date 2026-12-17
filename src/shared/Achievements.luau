-- Achievements: lista de CONQUISTAS e TÍTULOS. Servidor e cliente leem daqui.
--
-- Cada conquista:
--   Name, Description  -> texto na tela (%d vira a meta)
--   Stat               -> de onde vem o progresso (ver Achievements.Stats abaixo)
--   Goal               -> valor para desbloquear
--   XP, Spins          -> recompensa ao desbloquear
--   Title              -> (opcional) título que o jogador pode usar em cima da cabeça
--   Tier               -> cor: "Bronze", "Prata", "Ouro" ou "Mítico"
--   AuraTheme          -> (Míticos) tema das partículas da aura (ver PRESETS em VFX.luau)
--   AuraColor          -> (opcional) cor da aura (padrão: cor do nível)
--   Rainbow            -> (opcional) a aura troca entre as cores de todos os poderes
--
-- AURAS: usar um título Ouro dá um brilho dourado; um título Mítico dá aura completa
-- com partículas, luz e uma auréola de orbes em cima da cabeça.
local Shared = script.Parent
local Powers = require(Shared:WaitForChild("Powers"))

local Achievements = {}

Achievements.Tiers = {
	Bronze = Color3.fromRGB(205, 135, 80),
	Prata = Color3.fromRGB(200, 210, 225),
	Ouro = Color3.fromRGB(255, 205, 60),
	["Mítico"] = Color3.fromRGB(255, 90, 200),
}

-- Força da aura por nível (Bronze e Prata não têm aura)
Achievements.Auras = {
	Ouro = { Rate = 10, Light = 4, Halo = false },
	["Mítico"] = { Rate = 28, Light = 8, Halo = true },
}

-- Como ler cada estatística a partir dos Attributes do jogador
local function countOwned(player: Player, rarity: string?): number
	local count = 0
	for id in Powers.ParseOwned(player:GetAttribute("Owned")) do
		if rarity == nil or Powers.List[id].Rarity == rarity then
			count += 1
		end
	end
	return count
end

Achievements.Stats = {
	Level = function(player: Player): number
		return player:GetAttribute("Level") or 1
	end,
	Kills = function(player: Player): number
		return player:GetAttribute("Kills") or 0
	end,
	BossKills = function(player: Player): number
		return player:GetAttribute("BossKills") or 0
	end,
	PvPKills = function(player: Player): number
		return player:GetAttribute("PvPKills") or 0
	end,
	BestStreak = function(player: Player): number
		return player:GetAttribute("BestStreak") or 0
	end,
	SpinsDone = function(player: Player): number
		return player:GetAttribute("SpinsDone") or 0
	end,
	QuestsDone = function(player: Player): number
		return player:GetAttribute("QuestsDone") or 0
	end,
	Collection = function(player: Player): number
		return countOwned(player, nil)
	end,
	Legendaries = function(player: Player): number
		return countOwned(player, "Lendário")
	end,
}

-- Attributes que, quando mudam, podem desbloquear algo
Achievements.WatchAttributes = { "Level", "Kills", "BossKills", "PvPKills", "BestStreak", "SpinsDone", "QuestsDone", "Owned" }

-- Ordem em que aparecem na tela
Achievements.Order = {
	"nivel5", "nivel15", "nivel30", "nivel50",
	"abates50", "abates300", "abates1000",
	"chefe1", "chefe10", "chefe50",
	"arena10", "arena100", "sequencia5", "sequencia10",
	"colecao6", "colecaoTotal", "lendario1",
	"giros50", "giros300",
	"missoes10", "missoes60",
}

Achievements.List = {
	-- Nível
	nivel5 = { Name = "Primeiros Passos", Description = "Chegue ao nível %d", Stat = "Level", Goal = 5, XP = 0, Spins = 2, Tier = "Bronze", Title = "Aprendiz" },
	nivel15 = { Name = "Despertado", Description = "Chegue ao nível %d", Stat = "Level", Goal = 15, XP = 0, Spins = 4, Tier = "Prata", Title = "Veterano" },
	nivel30 = { Name = "Ascensão", Description = "Chegue ao nível %d", Stat = "Level", Goal = 30, XP = 0, Spins = 8, Tier = "Ouro", Title = "Mestre dos Poderes" },
	nivel50 = { Name = "Além do Limite", Description = "Chegue ao nível %d", Stat = "Level", Goal = 50, XP = 0, Spins = 15, Tier = "Mítico", Title = "Lenda Viva", AuraTheme = "Estrela", AuraColor = Color3.fromRGB(255, 230, 140) },

	-- Abates
	abates50 = { Name = "Caçador", Description = "Derrote %d inimigos ou jogadores", Stat = "Kills", Goal = 50, XP = 300, Spins = 1, Tier = "Bronze" },
	abates300 = { Name = "Exterminador", Description = "Derrote %d inimigos ou jogadores", Stat = "Kills", Goal = 300, XP = 1000, Spins = 3, Tier = "Prata", Title = "Exterminador" },
	abates1000 = { Name = "Ceifador", Description = "Derrote %d inimigos ou jogadores", Stat = "Kills", Goal = 1000, XP = 3000, Spins = 8, Tier = "Ouro", Title = "Ceifador" },

	-- Chefe
	chefe1 = { Name = "Desafiante", Description = "Ajude a derrotar o chefe %d vez", Stat = "BossKills", Goal = 1, XP = 500, Spins = 2, Tier = "Bronze" },
	chefe10 = { Name = "Caçador de Chefes", Description = "Ajude a derrotar o chefe %d vezes", Stat = "BossKills", Goal = 10, XP = 1500, Spins = 5, Tier = "Prata", Title = "Caçador de Chefes" },
	chefe50 = { Name = "Pesadelo do Abismo", Description = "Ajude a derrotar o chefe %d vezes", Stat = "BossKills", Goal = 50, XP = 5000, Spins = 12, Tier = "Mítico", Title = "Pesadelo do Abismo", AuraTheme = "Sombra", AuraColor = Color3.fromRGB(200, 40, 90) },

	-- Arena PvP
	arena10 = { Name = "Gladiador", Description = "Derrote %d jogadores na Arena", Stat = "PvPKills", Goal = 10, XP = 500, Spins = 2, Tier = "Bronze", Title = "Gladiador" },
	arena100 = { Name = "Campeão da Arena", Description = "Derrote %d jogadores na Arena", Stat = "PvPKills", Goal = 100, XP = 3000, Spins = 8, Tier = "Ouro", Title = "Campeão da Arena" },
	sequencia5 = { Name = "Imparável", Description = "Faça %d abates seguidos na Arena", Stat = "BestStreak", Goal = 5, XP = 800, Spins = 3, Tier = "Prata", Title = "Imparável" },
	sequencia10 = { Name = "Intocável", Description = "Faça %d abates seguidos na Arena", Stat = "BestStreak", Goal = 10, XP = 2500, Spins = 6, Tier = "Mítico", Title = "Intocável", AuraTheme = "Raio", AuraColor = Color3.fromRGB(90, 200, 255) },

	-- Coleção
	colecao6 = { Name = "Colecionador", Description = "Tenha %d poderes diferentes", Stat = "Collection", Goal = 6, XP = 600, Spins = 3, Tier = "Prata", Title = "Colecionador" },
	colecaoTotal = { Name = "Mestre Elemental", Description = "Tenha todos os %d poderes", Stat = "Collection", Goal = #Powers.Order, XP = 5000, Spins = 10, Tier = "Mítico", Title = "Mestre Elemental", AuraTheme = "Estrela", Rainbow = true },
	lendario1 = { Name = "Escolhido", Description = "Consiga um poder Lendário", Stat = "Legendaries", Goal = 1, XP = 1000, Spins = 0, Tier = "Ouro", Title = "Escolhido pelas Estrelas" },

	-- Roleta
	giros50 = { Name = "Sortudo", Description = "Gire a roleta %d vezes", Stat = "SpinsDone", Goal = 50, XP = 400, Spins = 3, Tier = "Bronze" },
	giros300 = { Name = "Mestre da Roleta", Description = "Gire a roleta %d vezes", Stat = "SpinsDone", Goal = 300, XP = 2000, Spins = 10, Tier = "Ouro", Title = "Mestre da Roleta" },

	-- Missões diárias
	missoes10 = { Name = "Dedicado", Description = "Complete %d missões diárias", Stat = "QuestsDone", Goal = 10, XP = 500, Spins = 2, Tier = "Bronze" },
	missoes60 = { Name = "Incansável", Description = "Complete %d missões diárias", Stat = "QuestsDone", Goal = 60, XP = 2500, Spins = 8, Tier = "Ouro", Title = "Incansável" },
}

function Achievements.Describe(id: string): string
	local def = Achievements.List[id]
	if string.find(def.Description, "%%d") then
		return string.format(def.Description, def.Goal)
	end
	return def.Description
end

function Achievements.Progress(player: Player, id: string): number
	local def = Achievements.List[id]
	local getter = Achievements.Stats[def.Stat]
	return if getter then getter(player) else 0
end

-- Conquistas desbloqueadas, guardadas como texto "nivel5,abates50"
function Achievements.ParseUnlocked(text: string?): { [string]: boolean }
	local unlocked = {}
	for id in string.gmatch(text or "", "[^,]+") do
		if Achievements.List[id] then
			unlocked[id] = true
		end
	end
	return unlocked
end

function Achievements.SerializeUnlocked(unlocked: { [string]: boolean }): string
	local ids = {}
	for _, id in Achievements.Order do
		if unlocked[id] then
			table.insert(ids, id)
		end
	end
	return table.concat(ids, ",")
end

-- Título que o jogador está usando (texto e cor), ou nil
function Achievements.GetTitle(player: Player): (string?, Color3?)
	local id = player:GetAttribute("Title")
	local def = id and Achievements.List[id]
	if not def or not def.Title then
		return nil, nil
	end
	if not Achievements.ParseUnlocked(player:GetAttribute("Achievements"))[id] then
		return nil, nil
	end
	return def.Title, Achievements.Tiers[def.Tier]
end

export type Aura = {
	Theme: string,
	Color: Color3,
	Rate: number,
	Light: number,
	Halo: boolean,
	Rainbow: { Color3 }?,
}

-- Aura do título em uso, ou nil (sem título, ou título Bronze/Prata)
function Achievements.GetAura(player: Player): Aura?
	local title = Achievements.GetTitle(player)
	if not title then
		return nil
	end
	local def = Achievements.List[player:GetAttribute("Title")]
	local strength = Achievements.Auras[def.Tier]
	if not strength then
		return nil
	end
	local rainbow: { Color3 }? = nil
	if def.Rainbow then
		rainbow = {}
		for _, id in Powers.Order do
			table.insert(rainbow :: { Color3 }, Powers.List[id].Color)
		end
	end
	return {
		Theme = def.AuraTheme or "Estrela",
		Color = def.AuraColor or Achievements.Tiers[def.Tier],
		Rate = strength.Rate,
		Light = strength.Light,
		Halo = strength.Halo,
		Rainbow = rainbow,
	}
end

return Achievements

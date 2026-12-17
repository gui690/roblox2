-- Quests: configuração das MISSÕES DIÁRIAS.
-- Todo dia cada jogador recebe Quests.PerDay missões sorteadas de Quests.Pool.
-- Kind diz o que conta para a missão:
--   KillEnemy -> derrotar inimigos (Filter = tipo do inimigo, ex.: "Arqueiro"; sem Filter = qualquer um)
--   Damage    -> causar dano
--   Ability   -> usar habilidades (Z, X, C)
--   Spin      -> girar a roleta
--   Boss      -> ajudar a derrotar o chefão
--   Awaken    -> usar o Despertar
-- MinLevel (opcional): a missão só aparece para quem tem esse nível.
-- "%d" no texto vira o número da meta (Goal).

local Quests = {}

-- Hora (UTC) em que as missões trocam. 3 = meia-noite no horário de Brasília.
Quests.ResetHourUTC = 3
Quests.PerDay = 3

-- Bônus por completar TODAS as missões do dia.
-- Dias seguidos completando aumentam o bônus: +1 giro por dia de sequência, até StreakMax.
Quests.Bonus = { Spins = 2, XP = 300, StreakMax = 3 }

Quests.Order = { "inimigos", "arqueiros", "brutos", "dano", "habilidades", "roleta", "chefe", "despertar" }

Quests.Pool = {
	inimigos = { Text = "Derrote %d inimigos", Kind = "KillEnemy", Goal = 15, XP = 300, Spins = 1 },
	arqueiros = { Text = "Derrote %d Arqueiros Espectrais", Kind = "KillEnemy", Filter = "Arqueiro", Goal = 5, XP = 250, Spins = 1 },
	brutos = { Text = "Derrote %d Brutamontes", Kind = "KillEnemy", Filter = "Brutamontes", Goal = 3, XP = 300, Spins = 1 },
	dano = { Text = "Cause %d de dano", Kind = "Damage", Goal = 3000, XP = 250, Spins = 0 },
	habilidades = { Text = "Use habilidades %d vezes", Kind = "Ability", Goal = 50, XP = 200, Spins = 1 },
	roleta = { Text = "Gire a roleta %d vezes", Kind = "Spin", Goal = 2, XP = 150, Spins = 0 },
	chefe = { Text = "Ajude a derrotar o Shogun do Abismo", Kind = "Boss", Goal = 1, XP = 600, Spins = 2, MinLevel = 3 },
	despertar = { Text = "Use o Despertar %d vezes", Kind = "Awaken", Goal = 2, XP = 300, Spins = 1, MinLevel = 5 },
}

function Quests.Describe(id: string): string
	local def = Quests.Pool[id]
	if not def then
		return "?"
	end
	return if string.find(def.Text, "%%d") then string.format(def.Text, def.Goal) else def.Text
end

function Quests.RewardText(xp: number, spins: number): string
	local parts = {}
	if xp > 0 then
		table.insert(parts, ("+%d XP"):format(xp))
	end
	if spins > 0 then
		table.insert(parts, ("+%d giro%s"):format(spins, if spins == 1 then "" else "s"))
	end
	return table.concat(parts, "  •  ")
end

-- Número do "dia das missões" para um horário (segundos desde 1970, UTC)
function Quests.DayAt(unixTime: number): number
	return math.floor((unixTime - Quests.ResetHourUTC * 3600) / 86400)
end

-- Horário (UTC) em que o dia "day" termina
function Quests.DayEnd(day: number): number
	return (day + 1) * 86400 + Quests.ResetHourUTC * 3600
end

return Quests

-- Powers: TODA a configuração de poderes fica aqui.
-- Para criar um poder novo, copie um bloco de Powers.List e mude os valores.
-- O campo "Kind" diz qual comportamento usar (ver src/server/Abilities.luau):
--   Projectile  -> dispara uma esfera na direção do mouse
--   AreaBurst   -> explosão em volta do jogador (ou no alvo, se AtTarget = true)
--   Strike      -> aviso no chão + ataque do céu no ponto do mouse
--   Dash        -> avança rápido causando dano no caminho
--   Blink       -> teletransporta até o mouse
--   Chain       -> raio que pula de inimigo em inimigo
--   ShadowStep  -> aparece atrás do inimigo mais próximo do mouse
--   Shield      -> reduz o dano recebido por alguns segundos

local Powers = {}

Powers.MaxEnergy = 100
Powers.EnergyRegen = 10 -- por segundo
Powers.PvP = true -- false = poderes só acertam bonecos/NPCs

Powers.Keys = { "Z", "X", "C" }

Powers.Awakening = {
	Key = "F",
	MinLevel = 5,
	Duration = 15,
	Cooldown = 60,
	DamageMultiplier = 1.5,
	RegenMultiplier = 2,
}

Powers.Order = { "Chama", "Raio", "Gelo", "Sombra" }

Powers.List = {
	Chama = {
		Name = "Chama Infernal",
		Description = "Fogo explosivo. Muito dano em área.",
		Color = Color3.fromRGB(255, 110, 30),
		Abilities = {
			Z = {
				Name = "Bola de Fogo",
				Kind = "Projectile",
				Cooldown = 1.5,
				Energy = 12,
				Damage = 18,
				Range = 120,
				Speed = 110,
				Size = 2.5,
				HitRadius = 3,
				ExplosionRadius = 8,
			},
			X = {
				Name = "Explosão Solar",
				Kind = "AreaBurst",
				Cooldown = 6,
				Energy = 30,
				Damage = 35,
				Radius = 16,
			},
			C = {
				Name = "Impulso Flamejante",
				Kind = "Dash",
				Cooldown = 5,
				Energy = 20,
				Damage = 20,
				Distance = 40,
				HitRadius = 5,
			},
		},
	},

	Raio = {
		Name = "Tempestade Viva",
		Description = "Velocidade e ataques à distância.",
		Color = Color3.fromRGB(90, 200, 255),
		Abilities = {
			Z = {
				Name = "Raio Celeste",
				Kind = "Strike",
				Cooldown = 2,
				Energy = 15,
				Damage = 26,
				Range = 90,
				Radius = 7,
				Delay = 0.35,
			},
			X = {
				Name = "Corrente Voltaica",
				Kind = "Chain",
				Cooldown = 7,
				Energy = 30,
				Damage = 22,
				Range = 45,
				Jumps = 4,
				JumpRange = 25,
			},
			C = {
				Name = "Passo Relâmpago",
				Kind = "Blink",
				Cooldown = 4,
				Energy = 15,
				Damage = 12,
				Range = 55,
				Radius = 8,
			},
		},
	},

	Gelo = {
		Name = "Gelo Eterno",
		Description = "Controle: deixa inimigos lentos e congelados.",
		Color = Color3.fromRGB(170, 235, 255),
		Abilities = {
			Z = {
				Name = "Lança de Gelo",
				Kind = "Projectile",
				Cooldown = 1.5,
				Energy = 12,
				Damage = 14,
				Range = 130,
				Speed = 140,
				Size = 1.6,
				HitRadius = 2.5,
				ExplosionRadius = 4,
				Slow = 0.5, -- velocidade vira 50%
				SlowDuration = 3,
			},
			X = {
				Name = "Prisão Glacial",
				Kind = "AreaBurst",
				Cooldown = 8,
				Energy = 35,
				Damage = 20,
				Radius = 18,
				Slow = 0, -- 0 = congelado
				SlowDuration = 2.5,
			},
			C = {
				Name = "Muralha Cristalina",
				Kind = "Shield",
				Cooldown = 12,
				Energy = 25,
				Reduction = 0.6, -- recebe 60% menos dano
				Duration = 5,
			},
		},
	},

	Sombra = {
		Name = "Sombra Faminta",
		Description = "Assassino: teleporta e rouba vida.",
		Color = Color3.fromRGB(150, 60, 255),
		Abilities = {
			Z = {
				Name = "Orbe Sombrio",
				Kind = "Projectile",
				Cooldown = 1.8,
				Energy = 12,
				Damage = 20,
				Range = 100,
				Speed = 90,
				Size = 3,
				HitRadius = 3.5,
				ExplosionRadius = 6,
			},
			X = {
				Name = "Passo Sombrio",
				Kind = "ShadowStep",
				Cooldown = 6,
				Energy = 25,
				Damage = 32,
				Range = 60,
			},
			C = {
				Name = "Dreno Vital",
				Kind = "AreaBurst",
				Cooldown = 9,
				Energy = 30,
				Damage = 24,
				Radius = 14,
				Lifesteal = 0.6, -- cura 60% do dano causado
			},
		},
	},
}

-- XP necessário para passar do nível "level" para o próximo
function Powers.XpForLevel(level: number): number
	return 100 + (level - 1) * 60
end

-- Bônus de dano por nível (+5% por nível)
function Powers.LevelMultiplier(level: number): number
	return 1 + (level - 1) * 0.05
end

return Powers

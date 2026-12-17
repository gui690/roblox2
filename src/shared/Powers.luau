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
--
-- ANIMAÇÕES: cada Kind já tem uma animação padrão (src/shared/Poses.luau).
--   Pose = "Canalizar"                -> troca por outra animação de Poses.luau
--   AnimationId = "rbxassetid://123"  -> usa uma animação SUA, feita no Animation Editor
--                                        e enviada na mesma conta/grupo dono do jogo

local Powers = {}

Powers.MaxEnergy = 100 -- energia máxima normal (o passe Energia+ aumenta)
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
	AnimationId = nil, -- opcional: sua animação de Despertar ("rbxassetid://...")
}

-- Ordem em que os poderes aparecem na coleção
Powers.Order = { "Chama", "Gelo", "Raio", "Vendaval", "Sombra", "Estelar" }

-- RARIDADES: Chance em % (a soma deve dar 100).
-- DuplicateXP = XP ganho ao tirar um poder que você já tem.
-- Lucky = true: chance multiplicada pelo passe Sorte Lendária (as outras diminuem).
Powers.RarityOrder = { "Comum", "Raro", "Épico", "Lendário" }
Powers.Rarities = {
	["Comum"] = { Chance = 55, Color = Color3.fromRGB(190, 190, 200), DuplicateXP = 40 },
	["Raro"] = { Chance = 30, Color = Color3.fromRGB(70, 150, 255), DuplicateXP = 80 },
	["Épico"] = { Chance = 12, Color = Color3.fromRGB(185, 85, 255), DuplicateXP = 160, Lucky = true },
	["Lendário"] = { Chance = 3, Color = Color3.fromRGB(255, 190, 40), DuplicateXP = 400, Lucky = true },
}

-- Chance real de cada raridade (%) com um multiplicador de sorte (1 = normal).
-- As raridades "Lucky" são multiplicadas e as outras diminuem para a soma continuar 100.
function Powers.GetChances(luck: number): { [string]: number }
	local luckyTotal, otherTotal = 0, 0
	for _, rarity in Powers.Rarities do
		if rarity.Lucky then
			luckyTotal += rarity.Chance * luck
		else
			otherTotal += rarity.Chance
		end
	end
	-- se as raridades com sorte passarem de 100%, encolhe todas para caber
	local luckyScale = if luckyTotal > 100 then 100 / luckyTotal else 1
	luckyTotal = math.min(luckyTotal, 100)
	local chances = {}
	for name, rarity in Powers.Rarities do
		if rarity.Lucky then
			chances[name] = rarity.Chance * luck * luckyScale
		else
			chances[name] = if otherTotal > 0 then rarity.Chance * (100 - luckyTotal) / otherTotal else 0
		end
	end
	return chances
end

-- Energia máxima deste jogador (o servidor guarda no Attribute "MaxEnergy")
function Powers.GetMaxEnergy(player: Player): number
	return player:GetAttribute("MaxEnergy") or Powers.MaxEnergy
end

-- GIROS
Powers.Spin = {
	StartingSpins = 3, -- giros de quem entra pela primeira vez
	PerLevel = 1, -- giros ganhos a cada nível
	BossReward = 3, -- giros por ajudar a derrotar o chefe
	FreeSpinInterval = 600, -- 1 giro grátis a cada 10 minutos jogando
	PityLimit = 40, -- garante um Lendário em no máximo 40 giros
	StudioBonusSpins = 20, -- giros extras só no Studio, para testar (0 = desligado)
	-- A venda de giros por Robux fica na loja: src/shared/Shop.luau
}

Powers.List = {
	Chama = {
		Rarity = "Comum",
		Theme = "Fogo", -- partículas e sons (ver src/server/VFX.luau)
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
				Explode = true, -- explosão de verdade (som + efeito do Roblox)
			},
			X = {
				Name = "Explosão Solar",
				Kind = "AreaBurst",
				Explode = true,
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
		Rarity = "Raro",
		Theme = "Raio", -- partículas e sons (ver src/server/VFX.luau)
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
		Rarity = "Comum",
		Theme = "Gelo", -- partículas e sons (ver src/server/VFX.luau)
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
		Rarity = "Épico",
		Theme = "Sombra", -- partículas e sons (ver src/server/VFX.luau)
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
				Pose = "Canalizar",
			},
		},
	},

	Vendaval = {
		Rarity = "Raro",
		Theme = "Vento", -- partículas e sons (ver src/server/VFX.luau)
		Name = "Vendaval Cortante",
		Description = "Vento rápido: alcance longo e mobilidade.",
		Color = Color3.fromRGB(140, 255, 190),
		Abilities = {
			Z = {
				Name = "Lâmina de Vento",
				Kind = "Projectile",
				Cooldown = 1.2,
				Energy = 10,
				Damage = 16,
				Range = 140,
				Speed = 170,
				Size = 1.8,
				HitRadius = 3,
				ExplosionRadius = 4,
			},
			X = {
				Name = "Tornado",
				Kind = "AreaBurst",
				Pose = "Invocar",
				AtTarget = true, -- acontece no ponto do mouse
				Range = 70,
				Cooldown = 7,
				Energy = 30,
				Damage = 28,
				Radius = 14,
				Slow = 0.4,
				SlowDuration = 2,
			},
			C = {
				Name = "Rajada",
				Kind = "Dash",
				Cooldown = 4,
				Energy = 15,
				Damage = 14,
				Distance = 50,
				HitRadius = 5,
			},
		},
	},

	Estelar = {
		Rarity = "Lendário",
		Theme = "Estrela", -- partículas e sons (ver src/server/VFX.luau)
		Name = "Coração Estelar",
		Description = "O poder das estrelas. Dano enorme.",
		Color = Color3.fromRGB(255, 220, 120),
		Abilities = {
			Z = {
				Name = "Cometa",
				Kind = "Strike",
				Explode = true,
				Cooldown = 2,
				Energy = 15,
				Damage = 38,
				Range = 100,
				Radius = 9,
				Delay = 0.4,
			},
			X = {
				Name = "Supernova",
				Kind = "AreaBurst",
				Explode = true,
				Cooldown = 8,
				Energy = 40,
				Damage = 60,
				Radius = 22,
			},
			C = {
				Name = "Colapso Gravitacional",
				Kind = "AreaBurst",
				Pose = "Canalizar",
				AtTarget = true,
				Range = 80,
				Cooldown = 10,
				Energy = 35,
				Damage = 40,
				Radius = 16,
				Slow = 0.15,
				SlowDuration = 3,
			},
		},
	},
}

-- Lista de poderes que o jogador tem, guardada como texto "Chama,Gelo"
function Powers.ParseOwned(text: string?): { [string]: boolean }
	local owned = {}
	for id in string.gmatch(text or "", "[^,]+") do
		if Powers.List[id] then
			owned[id] = true
		end
	end
	return owned
end

function Powers.SerializeOwned(owned: { [string]: boolean }): string
	local ids = {}
	for _, id in Powers.Order do
		if owned[id] then
			table.insert(ids, id)
		end
	end
	return table.concat(ids, ",")
end

-- XP necessário para passar do nível "level" para o próximo
function Powers.XpForLevel(level: number): number
	return 100 + (level - 1) * 60
end

-- Bônus de dano por nível (+5% por nível)
function Powers.LevelMultiplier(level: number): number
	return 1 + (level - 1) * 0.05
end

return Powers

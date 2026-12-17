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
--   Fissure     -> linha de espinhos que sobem do chão na direção do mouse
--   Wave        -> parede (onda) que avança e acerta tudo no caminho
--   Heal        -> cura você (e jogadores perto, se tiver Radius) ao longo do tempo
--   Zone        -> área que fica no chão causando dano várias vezes (Pull = puxa)
--   Slash       -> corte em cone na frente (Hits = vários cortes, Angle = 360 em volta)
--
-- EFEITOS EXTRAS (funcionam em qualquer Kind que causa dano):
--   Slow = 0.5, SlowDuration = 2         -> deixa lento (0 = congela)
--   Poison = { DPS = 6, Duration = 4 }   -> veneno: dano por segundo
--   Knockback = 50                       -> empurra NPCs (jogadores e chefes não)
--   Lifesteal = 0.3                      -> cura 30% do dano causado
--
-- ANIMAÇÕES: cada Kind já tem uma animação padrão (src/shared/Poses.luau).
--   Pose = "Canalizar"                -> troca por outra animação de Poses.luau
--   AnimationId = "rbxassetid://123"  -> usa uma animação SUA, feita no Animation Editor
--                                        e enviada na mesma conta/grupo dono do jogo

local Powers = {}

Powers.MaxEnergy = 100 -- energia máxima normal (o passe Energia+ aumenta)
Powers.EnergyRegen = 10 -- por segundo
-- Regras de PvP (arena e zona segura) ficam em Zones.luau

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
Powers.Order = {
	"Chama", "Gelo", "Terra", "Mare", -- Comum
	"Raio", "Vendaval", "Toxina", "Floresta", -- Raro
	"Sombra", "Carmesim", -- Épico
	"Estelar", "Vazio", -- Lendário
}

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

	Terra = {
		Rarity = "Comum",
		Theme = "Terra",
		Name = "Punho da Montanha",
		Description = "Força bruta: empurra e resiste a tudo.",
		Color = Color3.fromRGB(190, 140, 90),
		Abilities = {
			Z = {
				Name = "Pedregulho",
				Kind = "Projectile",
				Cooldown = 1.8,
				Energy = 12,
				Damage = 20,
				Range = 100,
				Speed = 85,
				Size = 3.2,
				HitRadius = 3.5,
				ExplosionRadius = 6,
				Knockback = 40, -- empurra NPCs para longe
			},
			X = {
				Name = "Fenda Sísmica",
				Kind = "Fissure",
				Cooldown = 7,
				Energy = 30,
				Damage = 26,
				Length = 45, -- comprimento da linha de espinhos
				Width = 6,
				Slow = 0.6,
				SlowDuration = 1.5,
			},
			C = {
				Name = "Pele de Granito",
				Kind = "Shield",
				Cooldown = 12,
				Energy = 25,
				Reduction = 0.5,
				Duration = 7,
			},
		},
	},

	Mare = {
		Rarity = "Comum",
		Theme = "Agua",
		Name = "Maré Viva",
		Description = "Água: ataques rápidos e cura para o time.",
		Color = Color3.fromRGB(60, 160, 255),
		Abilities = {
			Z = {
				Name = "Bala d'Água",
				Kind = "Projectile",
				Cooldown = 1,
				Energy = 8,
				Damage = 11,
				Range = 120,
				Speed = 160,
				Size = 1.4,
				HitRadius = 2.5,
				ExplosionRadius = 3.5,
			},
			X = {
				Name = "Onda Gigante",
				Kind = "Wave",
				Cooldown = 7,
				Energy = 30,
				Damage = 24,
				Width = 16,
				Height = 8,
				Speed = 55,
				Range = 60,
				Knockback = 60,
			},
			C = {
				Name = "Fonte Restauradora",
				Kind = "Heal",
				Cooldown = 14,
				Energy = 30,
				HealPercent = 0.35, -- cura 35% da vida máxima
				Duration = 3,
				Radius = 15, -- também cura jogadores perto
			},
		},
	},

	Toxina = {
		Rarity = "Raro",
		Theme = "Veneno",
		Name = "Veneno Rastejante",
		Description = "Envenena: o dano continua depois do golpe.",
		Color = Color3.fromRGB(140, 230, 60),
		Abilities = {
			Z = {
				Name = "Dardo Tóxico",
				Kind = "Projectile",
				Cooldown = 1.3,
				Energy = 10,
				Damage = 10,
				Range = 120,
				Speed = 150,
				Size = 1.2,
				HitRadius = 2.5,
				ExplosionRadius = 3,
				Poison = { DPS = 6, Duration = 4 }, -- 6 de dano por segundo, por 4s
			},
			X = {
				Name = "Nuvem Ácida",
				Kind = "Zone",
				Pose = "Invocar",
				Range = 70,
				Cooldown = 9,
				Energy = 35,
				Radius = 13,
				Duration = 4,
				Interval = 0.5,
				TickDamage = 6,
				Slow = 0.6,
				SlowDuration = 0.6,
			},
			C = {
				Name = "Rastro Venenoso",
				Kind = "Dash",
				Cooldown = 5,
				Energy = 18,
				Damage = 12,
				Distance = 40,
				HitRadius = 5,
				Poison = { DPS = 8, Duration = 3 },
			},
		},
	},

	Floresta = {
		Rarity = "Raro",
		Theme = "Natureza",
		Name = "Floresta Ancestral",
		Description = "Prende inimigos com raízes e cura aliados.",
		Color = Color3.fromRGB(90, 200, 90),
		Abilities = {
			Z = {
				Name = "Semente Explosiva",
				Kind = "Projectile",
				Cooldown = 1.5,
				Energy = 12,
				Damage = 17,
				Range = 110,
				Speed = 100,
				Size = 2,
				HitRadius = 3,
				ExplosionRadius = 7,
			},
			X = {
				Name = "Raízes Presas",
				Kind = "AreaBurst",
				Pose = "Invocar",
				AtTarget = true,
				Range = 70,
				Cooldown = 8,
				Energy = 30,
				Damage = 22,
				Radius = 12,
				Slow = 0.05, -- quase parado (sem bloco de gelo)
				SlowDuration = 2.5,
			},
			C = {
				Name = "Seiva Vital",
				Kind = "Heal",
				Cooldown = 15,
				Energy = 25,
				HealPercent = 0.45,
				Duration = 4,
				Radius = 15,
			},
		},
	},

	Carmesim = {
		Rarity = "Épico",
		Theme = "Sangue",
		Name = "Lâmina Carmesim",
		Description = "Espadachim: cortes rápidos que roubam vida.",
		Color = Color3.fromRGB(220, 30, 60),
		Abilities = {
			Z = {
				Name = "Corte Carmesim",
				Kind = "Slash",
				Cooldown = 0.9,
				Energy = 8,
				Damage = 22,
				Range = 14,
				Angle = 110, -- abertura do corte em graus
				Lifesteal = 0.15,
			},
			X = {
				Name = "Tempestade de Lâminas",
				Kind = "Slash",
				Cooldown = 8,
				Energy = 35,
				Damage = 14,
				Range = 16,
				Angle = 360, -- em volta
				Hits = 6,
				Interval = 0.12,
				Lifesteal = 0.2,
			},
			C = {
				Name = "Golpe Fantasma",
				Kind = "ShadowStep",
				Cooldown = 6,
				Energy = 25,
				Damage = 34,
				Range = 60,
				Lifesteal = 0.3,
			},
		},
	},

	Vazio = {
		Rarity = "Lendário",
		Theme = "Vazio",
		Name = "Vazio Primordial",
		Description = "Dobra o espaço: buracos negros e fendas.",
		Color = Color3.fromRGB(110, 90, 255),
		Abilities = {
			Z = {
				Name = "Lança do Vazio",
				Kind = "Projectile",
				Cooldown = 1.6,
				Energy = 14,
				Damage = 32,
				Range = 130,
				Speed = 130,
				Size = 2.2,
				HitRadius = 3,
				ExplosionRadius = 7,
			},
			X = {
				Name = "Singularidade",
				Kind = "Zone",
				Pose = "Invocar",
				Explode = true, -- explosão final de verdade
				Range = 80,
				Cooldown = 10,
				Energy = 40,
				Radius = 18,
				Duration = 3,
				Interval = 0.3,
				TickDamage = 7,
				Pull = 35, -- puxa NPCs para o centro
				FinalDamage = 45,
				Slow = 0.5,
				SlowDuration = 0.4,
			},
			C = {
				Name = "Fenda Dimensional",
				Kind = "Blink",
				Explode = true,
				Cooldown = 5,
				Energy = 20,
				Damage = 30,
				Range = 70,
				Radius = 10,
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

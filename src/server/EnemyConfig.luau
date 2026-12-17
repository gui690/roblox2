-- EnemyConfig: TODA a configuração de inimigos e do chefão fica aqui.
-- Mude vida, dano, velocidade e XP à vontade.

local EnemyConfig = {}

EnemyConfig.Types = {
	Lacaio = {
		Name = "Lacaio Sombrio",
		Health = 120,
		WalkSpeed = 14,
		Damage = 10,
		AttackRange = 5.5,
		AttackCooldown = 1.3,
		AggroRange = 45,
		XP = 40,
		Scale = 1,
		BodyColor = Color3.fromRGB(55, 35, 75),
		HeadColor = Color3.fromRGB(90, 60, 120),
	},
	Brutamontes = {
		Name = "Brutamontes",
		Health = 320,
		WalkSpeed = 11,
		Damage = 24,
		AttackRange = 8,
		AttackCooldown = 2,
		AggroRange = 40,
		XP = 90,
		Scale = 1.5,
		BodyColor = Color3.fromRGB(110, 40, 35),
		HeadColor = Color3.fromRGB(150, 60, 50),
	},
	Arqueiro = {
		Name = "Arqueiro Espectral",
		Ranged = true, -- ataca de longe com projéteis
		Health = 90,
		WalkSpeed = 13,
		Damage = 12,
		AttackRange = 45,
		KeepDistance = 16, -- foge se o jogador chegar mais perto que isso
		ProjectileSpeed = 70,
		AttackCooldown = 2.2,
		AggroRange = 55,
		XP = 55,
		Scale = 1,
		BodyColor = Color3.fromRGB(40, 90, 80),
		HeadColor = Color3.fromRGB(120, 220, 200),
	},
}

EnemyConfig.Camp = {
	Name = "Acampamento Sombrio",
	Center = Vector3.new(140, 0, -20),
	Radius = 40, -- área onde os inimigos nascem
	Leash = 80, -- não perseguem jogadores além dessa distância do centro
	RespawnTime = 8,
	Spawns = {
		{ Type = "Lacaio", Count = 5 },
		{ Type = "Arqueiro", Count = 3 },
		{ Type = "Brutamontes", Count = 2 },
	},
}

EnemyConfig.Boss = {
	Name = "Shogun do Abismo",
	Health = 3000,
	Scale = 3,
	WalkSpeed = 12,
	EnragedWalkSpeed = 17,
	Damage = 30, -- dano do golpe corpo a corpo
	ArenaCenter = Vector3.new(-150, 0, -150),
	ArenaRadius = 60,
	RespawnTime = 120,
	XPReward = 500, -- XP para TODOS que causaram dano
	Color = Color3.fromRGB(220, 30, 60),
	BodyColor = Color3.fromRGB(30, 20, 30),
	HeadColor = Color3.fromRGB(170, 25, 45),
	AttackCooldown = 2.6,
	EnragedAttackCooldown = 1.6,
	EnrageAt = 0.5, -- fica furioso com 50% da vida

	Slam = { Damage = 35, Radius = 18, Windup = 0.9 }, -- pisão em área
	Meteor = { Damage = 28, Radius = 8, Windup = 1.2, Waves = 1, EnragedWaves = 3 }, -- meteoros nos jogadores
	Charge = { Damage = 30, Distance = 55, Width = 8, Windup = 0.7 }, -- investida
	Summon = { Type = "Lacaio", Count = 3, Cooldown = 25 }, -- chama lacaios (só furioso)
}

return EnemyConfig

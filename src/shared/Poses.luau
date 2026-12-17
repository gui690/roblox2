-- Poses: animações de ataque feitas por CÓDIGO (não precisam de upload).
-- Cada animação é uma lista de quadros-chave. Em cada quadro:
--   Time = segundos para chegar na pose
--   Hold = segundos parado na pose antes do próximo quadro (opcional)
--   Pose = rotação de cada junta em graus { frente/trás, girar, para o lado }
--
-- Juntas (personagem R15): RightShoulder, LeftShoulder, RightElbow, LeftElbow,
--   Waist (cintura), Neck (pescoço), RightHip, LeftHip, RightKnee, LeftKnee
--
-- Guia rápido dos ângulos:
--   Ombro  { 90, 0, 0 } = braço esticado para frente;  { 170, 0, 0 } = braço para cima
--   Ombro direito { 0, 0, 90 } = braço aberto para o lado (no esquerdo use -90)
--   Ombro direito { 90, 30, 0 } = braço para frente, cruzando para a esquerda
--   Cotovelo { 90, 0, 0 } = dobrado
--   Cintura { -30, 0, 0 } = inclina para frente;  { 0, 30, 0 } = gira para a esquerda
--   Pescoço { 20, 0, 0 } = olha para cima
--   Quadril { 40, 0, 0 } = perna para frente;  Joelho { -60, 0, 0 } = dobrado
--
-- O último quadro deve ser { Pose = {} } para voltar ao normal (se não for, é adicionado).

local Poses = {}

Poses.List = {
	-- Lança algo com a mão direita (projéteis)
	Disparo = {
		{ Time = 0.08, Pose = {
			RightShoulder = { -30, 0, 25 },
			RightElbow = { 60, 0, 0 },
			Waist = { 0, -35, 0 },
			Neck = { 0, 25, 0 },
		} },
		{ Time = 0.07, Hold = 0.18, Pose = {
			RightShoulder = { 90, 0, 0 },
			LeftShoulder = { -20, 0, -15 },
			Waist = { -5, 20, 0 },
			Neck = { 0, -15, 0 },
			RightHip = { -10, 0, 0 },
			LeftHip = { 20, 0, 0 },
		} },
		{ Time = 0.25, Pose = {} },
	},

	-- Braços para cima e depois abre tudo (explosões em área)
	Explosao = {
		{ Time = 0.1, Pose = {
			RightShoulder = { 160, 0, 20 },
			LeftShoulder = { 160, 0, -20 },
			Waist = { 12, 0, 0 },
			Neck = { 20, 0, 0 },
		} },
		{ Time = 0.08, Hold = 0.25, Pose = {
			RightShoulder = { 20, 0, 95 },
			LeftShoulder = { 20, 0, -95 },
			Waist = { -20, 0, 0 },
			Neck = { -10, 0, 0 },
			RightHip = { 25, 0, 0 },
			LeftHip = { 25, 0, 0 },
			RightKnee = { -40, 0, 0 },
			LeftKnee = { -40, 0, 0 },
		} },
		{ Time = 0.3, Pose = {} },
	},

	-- Aponta para o céu e depois para o alvo (ataques que caem do céu)
	Invocar = {
		{ Time = 0.1, Pose = {
			RightShoulder = { 170, 0, 10 },
			LeftShoulder = { 0, 0, -20 },
			Neck = { 30, 0, 0 },
			Waist = { 8, 0, 0 },
		} },
		{ Time = 0.1, Hold = 0.2, Pose = {
			RightShoulder = { 85, 0, 0 },
			LeftShoulder = { 0, 0, -20 },
			Neck = { -5, 0, 0 },
			Waist = { -12, 0, 0 },
		} },
		{ Time = 0.3, Pose = {} },
	},

	-- Corpo inclinado, braços para trás (avanços e teleportes)
	Investida = {
		{ Time = 0.06, Hold = 0.2, Pose = {
			Waist = { -35, 0, 0 },
			Neck = { 25, 0, 0 },
			RightShoulder = { -70, 0, 15 },
			LeftShoulder = { -70, 0, -15 },
			RightHip = { 45, 0, 0 },
			RightKnee = { -60, 0, 0 },
			LeftHip = { -35, 0, 0 },
		} },
		{ Time = 0.25, Pose = {} },
	},

	-- Dois braços para frente, segurando o poder (raios contínuos, drenos)
	Canalizar = {
		{ Time = 0.1, Hold = 0.45, Pose = {
			RightShoulder = { 90, 10, 0 },
			LeftShoulder = { 90, -10, 0 },
			RightElbow = { 10, 0, 0 },
			LeftElbow = { 10, 0, 0 },
			Waist = { -8, 0, 0 },
			RightHip = { 10, 0, 0 },
			LeftHip = { -10, 0, 0 },
		} },
		{ Time = 0.25, Pose = {} },
	},

	-- Golpe em diagonal (ataques corpo a corpo)
	Corte = {
		{ Time = 0.05, Pose = {
			RightShoulder = { 150, 25, 0 },
			Waist = { 0, 25, 0 },
		} },
		{ Time = 0.08, Hold = 0.15, Pose = {
			RightShoulder = { 40, -50, 0 },
			LeftShoulder = { -30, 0, -20 },
			Waist = { -10, -30, 0 },
		} },
		{ Time = 0.25, Pose = {} },
	},

	-- Braços cruzados na frente (escudos)
	Defesa = {
		{ Time = 0.1, Hold = 0.5, Pose = {
			RightShoulder = { 95, 40, 0 },
			LeftShoulder = { 95, -40, 0 },
			RightElbow = { 70, 0, 0 },
			LeftElbow = { 70, 0, 0 },
			Waist = { -5, 0, 0 },
			Neck = { -10, 0, 0 },
		} },
		{ Time = 0.3, Pose = {} },
	},

	-- Agacha concentrando e depois libera o poder (Despertar)
	Despertar = {
		{ Time = 0.15, Pose = {
			RightShoulder = { 40, 30, 0 },
			LeftShoulder = { 40, -30, 0 },
			RightElbow = { 90, 0, 0 },
			LeftElbow = { 90, 0, 0 },
			Waist = { -25, 0, 0 },
			Neck = { -20, 0, 0 },
			RightHip = { 30, 0, 0 },
			LeftHip = { 30, 0, 0 },
			RightKnee = { -50, 0, 0 },
			LeftKnee = { -50, 0, 0 },
		} },
		{ Time = 0.12, Hold = 0.6, Pose = {
			RightShoulder = { 10, 0, 70 },
			LeftShoulder = { 10, 0, -70 },
			RightElbow = { 20, 0, 0 },
			LeftElbow = { 20, 0, 0 },
			Waist = { 15, 0, 0 },
			Neck = { 25, 0, 0 },
		} },
		{ Time = 0.4, Pose = {} },
	},
}

-- Animação padrão para cada tipo de habilidade (o campo Pose da habilidade tem prioridade)
Poses.ByKind = {
	Projectile = "Disparo",
	AreaBurst = "Explosao",
	Strike = "Invocar",
	Dash = "Investida",
	Blink = "Investida",
	Chain = "Canalizar",
	ShadowStep = "Corte",
	Shield = "Defesa",
	Fissure = "Explosao",
	Wave = "Disparo",
	Heal = "Canalizar",
	Zone = "Invocar",
	Slash = "Corte",
}

return Poses

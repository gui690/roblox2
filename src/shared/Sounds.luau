-- Sounds: TODOS os sons do jogo.
-- Cada som tem uma lista de candidatos ("Ids"). Ao entrar, o cliente testa cada um
-- e usa o PRIMEIRO que carregar. Os padrões são sons clássicos que já vêm no Roblox.
--
-- Para trocar por um som da Creator Store (Audio feito "by Roblox" é público):
--   coloque "rbxassetid://NUMERO" como PRIMEIRO item da lista.
-- Volume vai de 0 a 1+. Pitch muda o tom (1 = normal, 0.5 = mais grave).

local Sounds = {}

Sounds.List = {
	-- Habilidades
	Disparo = { Volume = 0.5, Ids = { "rbxasset://sounds/Rocket whoosh 01.wav", "rbxasset://sounds/swoosh.wav", "rbxasset://sounds/swoosh.mp3" } },
	Fogo = { Volume = 0.6, Ids = { "rbxasset://sounds/Rocket shot.wav", "rbxasset://sounds/swoosh.wav", "rbxasset://sounds/swoosh.mp3" } },
	Choque = { Volume = 0.55, Ids = { "rbxasset://sounds/electronicpingshort.wav", "rbxasset://sounds/electronicpingshort.mp3" } },
	Gelo = { Volume = 0.6, Ids = { "rbxasset://sounds/glassbreak.wav", "rbxasset://sounds/ice.mp3", "rbxasset://sounds/ice2.mp3" } },
	Sombra = { Volume = 0.6, Pitch = 0.6, Ids = { "rbxasset://sounds/swoosh.wav", "rbxasset://sounds/swoosh.mp3" } },
	Avanco = { Volume = 0.6, Ids = { "rbxasset://sounds/swordlunge.wav", "rbxasset://sounds/swordlunge.mp3" } },
	Escudo = { Volume = 0.6, Ids = { "rbxasset://sounds/unsheath.wav", "rbxasset://sounds/unsheath.mp3" } },
	Despertar = { Volume = 0.8, Ids = { "rbxasset://sounds/Launching rocket.wav", "rbxasset://sounds/flashbulb.wav", "rbxasset://sounds/flashbulb.mp3" } },

	-- Combate
	Acerto = { Volume = 0.35, Ids = { "rbxasset://sounds/hit.wav", "rbxasset://sounds/hit.mp3", "rbxasset://sounds/collide.wav" } },
	Golpe = { Volume = 0.6, Ids = { "rbxasset://sounds/swordslash.wav", "rbxasset://sounds/swordslash.mp3" } },
	Dano = { Volume = 0.5, Pitch = 0.8, Ids = { "rbxasset://sounds/hit.wav", "rbxasset://sounds/hit.mp3", "rbxasset://sounds/collide.wav" } },
	Rugido = { Volume = 1, Pitch = 0.5, Ids = { "rbxasset://sounds/bass.wav", "rbxasset://sounds/bass.mp3" } },

	-- Interface
	Tique = { Volume = 0.35, Ids = { "rbxasset://sounds/clickfast.wav", "rbxasset://sounds/clickfast.mp3", "rbxasset://sounds/button.wav" } },
	Clique = { Volume = 0.4, Ids = { "rbxasset://sounds/button.wav", "rbxasset://sounds/button.mp3" } },
	Vitoria = { Volume = 0.6, Ids = { "rbxasset://sounds/victory.wav", "rbxasset://sounds/victory.mp3" } },
}

-- Até onde (em studs) os sons 3D são ouvidos
Sounds.MaxDistance = 250

return Sounds

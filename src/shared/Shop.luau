-- Shop: configuração da LOJA (Game Passes e pacotes de giros).
--
-- COMO ATIVAR:
--  1. Publique o jogo (File > Publish to Roblox).
--  2. No Creator Hub (create.roblox.com) > seu jogo > Monetization:
--       - Passes: crie um Game Pass para cada item de Shop.Passes e defina o preço.
--       - Developer Products: crie um para cada item de Shop.Products.
--  3. Copie o ID de cada um e coloque no campo Id abaixo.
-- Itens com Id = 0 não aparecem no jogo publicado (no Studio aparecem como "ID não configurado").
-- O preço é lido do Roblox automaticamente, não precisa colocar aqui.

local Shop = {}

-- true = no Studio você "tem" todos os passes, para testar os efeitos sem comprar
Shop.StudioGiveAllPasses = false

Shop.PassOrder = { "VIP", "XPDobro", "Sorte", "Energia" }

Shop.Passes = {
	VIP = {
		Id = 0,
		Name = "VIP",
		Icon = "⭐",
		Description = "+25% de XP e etiqueta VIP dourada em cima da cabeça.",
		Color = Color3.fromRGB(255, 200, 60),
		XPMultiplier = 1.25,
	},
	XPDobro = {
		Id = 0,
		Name = "XP em Dobro",
		Icon = "📈",
		Description = "Ganhe o dobro de XP em tudo. Acumula com o VIP!",
		Color = Color3.fromRGB(90, 220, 120),
		XPMultiplier = 2,
	},
	Sorte = {
		Id = 0,
		Name = "Sorte Lendária",
		Icon = "🍀",
		Description = "Chances de Épico e Lendário em DOBRO na roleta.",
		Color = Color3.fromRGB(185, 85, 255),
		LuckMultiplier = 2,
		RandomItems = true, -- mexe em itens aleatórios: escondido onde a lei proíbe
	},
	Energia = {
		Id = 0,
		Name = "Energia+",
		Icon = "⚡",
		Description = "+50% de energia máxima e regeneração mais rápida.",
		Color = Color3.fromRGB(80, 170, 255),
		EnergyMultiplier = 1.5,
	},
}

Shop.ProductOrder = { "Giros5", "Giros15" }

Shop.Products = {
	Giros5 = {
		Id = 0,
		Name = "5 Giros",
		Icon = "🎲",
		Description = "5 giros na roleta de poderes.",
		Color = Color3.fromRGB(120, 70, 255),
		Spins = 5,
		RandomItems = true,
	},
	Giros15 = {
		Id = 0,
		Name = "15 Giros",
		Icon = "🎲",
		Description = "15 giros na roleta. Melhor oferta!",
		Color = Color3.fromRGB(255, 120, 60),
		Spins = 15,
		RandomItems = true,
	},
}

-- Efeitos dos passes (o servidor marca o Attribute "Pass_<chave>" em quem tem o passe)
local function multiplier(player: Player, field: string): number
	local result = 1
	for key, pass in Shop.Passes do
		if pass[field] and player:GetAttribute("Pass_" .. key) then
			result *= pass[field]
		end
	end
	return result
end

function Shop.XPMultiplier(player: Player): number
	return multiplier(player, "XPMultiplier")
end

function Shop.EnergyMultiplier(player: Player): number
	return multiplier(player, "EnergyMultiplier")
end

function Shop.LuckMultiplier(player: Player): number
	return multiplier(player, "LuckMultiplier")
end

return Shop

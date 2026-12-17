-- Options: opções do jogador (tela ⚙ Opções, tecla N). Ficam salvas na conta.
-- Cada opção vira o Attribute "Opt_<Id>" (true/false) no Player.
-- Elas só mudam o que VOCÊ vê: nada aqui muda o jogo para os outros.
local Options = {}

Options.Order = { "HideOtherAuras", "HideMyAura", "NoShake" }

Options.List = {
	HideOtherAuras = {
		Label = "Esconder auras dos outros jogadores",
		Description = "Brilhos e auréolas de títulos dos outros somem da sua tela.",
		Default = false,
	},
	HideMyAura = {
		Label = "Esconder a minha aura (só para mim)",
		Description = "Os outros continuam vendo a sua aura.",
		Default = false,
	},
	NoShake = {
		Label = "Desligar tremor de câmera",
		Description = "Explosões e ataques fortes não balançam mais a tela.",
		Default = false,
	},
}

function Options.Get(player: Player, id: string): boolean
	local value = player:GetAttribute("Opt_" .. id)
	if value == nil then
		return Options.List[id].Default
	end
	return value == true
end

return Options

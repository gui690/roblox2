-- AuraFilter: esconde as auras de título (AuraTitulo e Aureola) SÓ na sua tela,
-- conforme as opções "HideOtherAuras" e "HideMyAura". Mudanças feitas aqui no cliente
-- não vão para o servidor, então os outros jogadores continuam vendo normalmente.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Options = require(Shared:WaitForChild("Options"))

local player = Players.LocalPlayer

local AURA_NAMES = { "AuraTitulo", "Aureola" }

local function shouldHide(owner: Player): boolean
	if owner == player then
		return Options.Get(player, "HideMyAura")
	end
	return Options.Get(player, "HideOtherAuras")
end

local function apply(instance: Instance, hidden: boolean)
	if instance:IsA("ParticleEmitter") or instance:IsA("Light") then
		instance.Enabled = not hidden
	elseif instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

local function applyAura(aura: Instance, hidden: boolean)
	apply(aura, hidden)
	for _, descendant in aura:GetDescendants() do
		apply(descendant, hidden)
	end
end

local function refreshCharacter(owner: Player)
	local character = owner.Character
	if not character then
		return
	end
	local hidden = shouldHide(owner)
	for _, name in AURA_NAMES do
		local aura = character:FindFirstChild(name)
		if aura then
			applyAura(aura, hidden)
		end
	end
end

local function refreshAll()
	for _, owner in Players:GetPlayers() do
		refreshCharacter(owner)
	end
end

local function watchCharacter(owner: Player, character: Model)
	-- A aura é criada pelo servidor um pouco depois do personagem nascer
	character.ChildAdded:Connect(function(child)
		if table.find(AURA_NAMES, child.Name) then
			task.defer(function()
				applyAura(child, shouldHide(owner))
			end)
			-- orbes da auréola podem chegar depois da peça principal
			child.DescendantAdded:Connect(function(descendant)
				apply(descendant, shouldHide(owner))
			end)
		end
	end)
	refreshCharacter(owner)
end

local function watchPlayer(owner: Player)
	owner.CharacterAdded:Connect(function(character)
		watchCharacter(owner, character)
	end)
	if owner.Character then
		watchCharacter(owner, owner.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, owner in Players:GetPlayers() do
	watchPlayer(owner)
end

player:GetAttributeChangedSignal("Opt_HideOtherAuras"):Connect(refreshAll)
player:GetAttributeChangedSignal("Opt_HideMyAura"):Connect(refreshAll)

return {}

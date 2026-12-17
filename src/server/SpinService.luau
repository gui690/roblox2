-- SpinService: a roleta de poderes.
-- Sorteia uma raridade (chances em Powers.Rarities), depois um poder dessa raridade.
-- Garantia ("pity"): se você não tirar Lendário, o giro número Powers.Spin.PityLimit é Lendário.
-- Também dá 1 giro grátis a cada X minutos e vende giros por Robux (se configurado).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent.DataService)
local PowerService = require(script.Parent.PowerService)

local SpinService = {}

local SPIN_COOLDOWN = 2.5 -- tempo da animação da roleta no cliente
local LEGENDARY = "Lendário"

local cfg = Powers.Spin
local Notify = Net.Get("Notify")
local SpinResult = Net.Get("SpinResult")
local random = Random.new()
local lastSpin: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function rollRarity(pity: number): string
	if pity + 1 >= cfg.PityLimit then
		return LEGENDARY
	end
	local total = 0
	for _, rarity in Powers.RarityOrder do
		total += Powers.Rarities[rarity].Chance
	end
	local roll = random:NextNumber(0, total)
	for _, rarity in Powers.RarityOrder do
		roll -= Powers.Rarities[rarity].Chance
		if roll <= 0 then
			return rarity
		end
	end
	return Powers.RarityOrder[1]
end

local function rollPower(rarity: string): string
	local options = {}
	for _, id in Powers.Order do
		if Powers.List[id].Rarity == rarity then
			table.insert(options, id)
		end
	end
	if #options == 0 then
		-- nenhuma habilidade dessa raridade: sorteia qualquer uma
		options = table.clone(Powers.Order)
	end
	return options[random:NextInteger(1, #options)]
end

local function onSpin(player: Player)
	if not DataService.IsLoaded(player) then
		return
	end
	if lastSpin[player] and os.clock() - lastSpin[player] < SPIN_COOLDOWN then
		return
	end
	local spins = player:GetAttribute("Spins") or 0
	if spins <= 0 then
		Notify:FireClient(player, "Sem giros! Suba de nível, derrote o chefe ou espere o giro grátis.", Color3.fromRGB(200, 200, 200))
		return
	end
	lastSpin[player] = os.clock()
	player:SetAttribute("Spins", spins - 1)

	local pity = player:GetAttribute("Pity") or 0
	local powerId = rollPower(rollRarity(pity))
	local power = Powers.List[powerId]
	player:SetAttribute("Pity", if power.Rarity == LEGENDARY then 0 else pity + 1)

	local owned = Powers.ParseOwned(player:GetAttribute("Owned"))
	local isNew = not owned[powerId]
	if isNew then
		owned[powerId] = true
		player:SetAttribute("Owned", Powers.SerializeOwned(owned))
	end

	-- Primeiro poder do jogador: já equipa sozinho
	local autoEquipped = false
	if (player:GetAttribute("Power") or "") == "" then
		PowerService.Equip(player, powerId)
		autoEquipped = true
	end

	SpinResult:FireClient(player, powerId, isNew, autoEquipped)

	-- Recompensas e anúncios depois da animação, para não estragar a surpresa
	task.delay(SPIN_COOLDOWN, function()
		if not player.Parent then
			return
		end
		if not isNew then
			DataService.AddXP(player, Powers.Rarities[power.Rarity].DuplicateXP)
		end
		if power.Rarity == LEGENDARY then
			Notify:FireAllClients(
				("⭐ %s tirou o poder LENDÁRIO %s!"):format(player.DisplayName, power.Name),
				Powers.Rarities[LEGENDARY].Color
			)
		end
	end)
end

-- Alguns países proíbem vender itens aleatórios por dinheiro: o Roblox avisa por aqui.
local function paidRandomItemsRestricted(player: Player): boolean
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok then
		return true -- na dúvida, não vende
	end
	return info.ArePaidRandomItemsRestricted == true
end

local function onBuySpins(player: Player)
	if cfg.ProductId == 0 then
		return
	end
	if paidRandomItemsRestricted(player) then
		Notify:FireClient(player, "A compra de giros não está disponível na sua região.", Color3.fromRGB(200, 200, 200))
		return
	end
	MarketplaceService:PromptProductPurchase(player, cfg.ProductId)
end

-- Entrega a compra de giros. Só confirma ao Roblox depois de SALVAR,
-- e guarda o ID da compra para nunca entregar a mesma duas vezes.
local function processReceipt(info): Enum.ProductPurchaseDecision
	if info.ProductId ~= cfg.ProductId then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player or not DataService.WaitForLoad(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- o Roblox tenta de novo depois
	end
	local purchaseId = tostring(info.PurchaseId)
	if DataService.HasReceipt(player, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	DataService.AddSpins(player, cfg.ProductSpins)
	DataService.AddReceipt(player, purchaseId)
	if DataService.Enabled and not DataService.Save(player) then
		-- não salvou: desfaz e deixa o Roblox tentar de novo mais tarde
		DataService.AddSpins(player, -cfg.ProductSpins)
		DataService.RemoveReceipt(player, purchaseId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Notify:FireClient(player, ("Obrigado! +%d giros"):format(cfg.ProductSpins), Color3.fromRGB(120, 255, 140))
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function SpinService.Start()
	Net.Get("Spin").OnServerEvent:Connect(onSpin)
	Net.Get("BuySpins").OnServerEvent:Connect(onBuySpins)
	if cfg.ProductId ~= 0 then
		MarketplaceService.ProcessReceipt = processReceipt
	end

	Players.PlayerRemoving:Connect(function(player)
		lastSpin[player] = nil
	end)

	-- Giro grátis por tempo jogado (o cliente mostra a contagem com "FreeSpinAt")
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				if DataService.IsLoaded(player) then
					local at = player:GetAttribute("FreeSpinAt")
					if not at then
						player:SetAttribute("FreeSpinAt", now() + cfg.FreeSpinInterval)
					elseif now() >= at then
						DataService.AddSpins(player, 1)
						player:SetAttribute("FreeSpinAt", now() + cfg.FreeSpinInterval)
						Notify:FireClient(player, "🎁 Você ganhou 1 giro grátis!", Color3.fromRGB(120, 255, 140))
					end
				end
			end
		end
	end)
end

return SpinService

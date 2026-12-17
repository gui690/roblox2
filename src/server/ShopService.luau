-- ShopService: loja com Game Passes e pacotes de giros (Developer Products).
-- * Quem tem um passe ganha o Attribute "Pass_<chave>" (ex.: Pass_VIP); os efeitos
--   (XP, sorte, energia) leem esses Attributes (ver src/shared/Shop.luau).
-- * Compras de giros só são confirmadas ao Roblox depois de SALVAR, e cada compra
--   é registrada para nunca ser entregue duas vezes.
-- * Itens que mexem com sorte/itens aleatórios ficam escondidos nos países onde o
--   Roblox proíbe vendê-los (PolicyService).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Shop = require(Shared:WaitForChild("Shop"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent.DataService)

local ShopService = {}

local Notify = Net.Get("Notify")
local GOLD = Color3.fromRGB(255, 215, 80)

local function passKeyById(passId: number): string?
	for key, pass in Shop.Passes do
		if pass.Id ~= 0 and pass.Id == passId then
			return key
		end
	end
	return nil
end

local function productById(productId: number)
	for _, product in Shop.Products do
		if product.Id ~= 0 and product.Id == productId then
			return product
		end
	end
	return nil
end

-- Itens aleatórios pagos são proibidos em alguns países: o Roblox avisa por aqui.
local function randomItemsRestricted(player: Player): boolean
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok then
		return true -- na dúvida, não vende
	end
	return info.ArePaidRandomItemsRestricted == true
end

-- Recalcula o que depende dos passes (energia máxima)
local function applyPassEffects(player: Player)
	local maxEnergy = math.floor(Powers.MaxEnergy * Shop.EnergyMultiplier(player))
	player:SetAttribute("MaxEnergy", maxEnergy)
end

local function grantPass(player: Player, key: string)
	player:SetAttribute("Pass_" .. key, true)
	applyPassEffects(player)
end

local function ownsPass(player: Player, pass): boolean
	if pass.Id == 0 then
		return false
	end
	for attempt = 1, 3 do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
		end)
		if ok then
			return owns
		end
		task.wait(attempt)
	end
	return false
end

local function loadPasses(player: Player)
	local giveAll = Shop.StudioGiveAllPasses and RunService:IsStudio()
	for key, pass in Shop.Passes do
		if giveAll or ownsPass(player, pass) then
			grantPass(player, key)
		end
	end
	applyPassEffects(player)
end

local function onBuy(player: Player, kind: unknown, key: unknown)
	if typeof(kind) ~= "string" or typeof(key) ~= "string" then
		return
	end
	local item = if kind == "Pass" then Shop.Passes[key] elseif kind == "Product" then Shop.Products[key] else nil
	if not item then
		return
	end
	if item.Id == 0 then
		Notify:FireClient(player, "Este item ainda não tem ID configurado (veja Shared/Shop).", Color3.fromRGB(200, 200, 200))
		return
	end
	if kind == "Pass" and player:GetAttribute("Pass_" .. key) then
		return -- já tem
	end
	if item.RandomItems and randomItemsRestricted(player) then
		Notify:FireClient(player, "Este item não está disponível na sua região.", Color3.fromRGB(200, 200, 200))
		return
	end
	if kind == "Pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.Id)
	else
		MarketplaceService:PromptProductPurchase(player, item.Id)
	end
end

local function processReceipt(info): Enum.ProductPurchaseDecision
	local product = productById(info.ProductId)
	if not product then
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

	DataService.AddSpins(player, product.Spins)
	DataService.AddReceipt(player, purchaseId)
	if DataService.Enabled and not DataService.Save(player) then
		-- não salvou: desfaz e deixa o Roblox tentar de novo mais tarde
		DataService.AddSpins(player, -product.Spins)
		DataService.RemoveReceipt(player, purchaseId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Notify:FireClient(player, ("Obrigado! +%d giros 🎲"):format(product.Spins), Color3.fromRGB(120, 255, 140))
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ShopService.Start()
	Net.Get("Buy").OnServerEvent:Connect(onBuy)
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		local key = passKeyById(passId)
		if key then
			grantPass(player, key)
			local pass = Shop.Passes[key]
			Notify:FireClient(player, ("%s Você comprou %s! Obrigado!"):format(pass.Icon, pass.Name), GOLD)
			if key == "VIP" then
				Notify:FireAllClients(("⭐ %s agora é VIP!"):format(player.DisplayName), GOLD)
			end
		end
	end)

	local function setup(player: Player)
		if DataService.WaitForLoad(player) then
			loadPasses(player)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
end

return ShopService

-- Cliente: lê o teclado/toque, mira com o mouse e envia os pedidos ao servidor.
-- O servidor valida tudo; aqui é só entrada e interface.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Powers = require(Shared:WaitForChild("Powers"))
local Net = require(Shared:WaitForChild("Net"))
local Hud = require(script:WaitForChild("Hud"))
require(script:WaitForChild("Effects")) -- sons e tremor de câmera
local PowerMenu = require(script:WaitForChild("PowerMenu"))
local ShopMenu = require(script:WaitForChild("ShopMenu"))
local QuestMenu = require(script:WaitForChild("QuestMenu"))
local AchievementMenu = require(script:WaitForChild("AchievementMenu"))
local OptionsMenu = require(script:WaitForChild("OptionsMenu"))
require(script:WaitForChild("AuraFilter")) -- esconde auras conforme as opções

local player = Players.LocalPlayer

local Cast = Net.Get("Cast")
local Awaken = Net.Get("Awaken")

-- Ponto do mundo para onde o jogador está mirando
local function getAimPosition(): Vector3
	local camera = workspace.CurrentCamera
	local screenPoint: Vector2
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		-- Celular: mira no centro da tela
		screenPoint = camera.ViewportSize / 2
	else
		screenPoint = UserInputService:GetMouseLocation()
	end
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local effects = workspace:FindFirstChild("Efeitos")
	if effects then
		table.insert(ignore, effects)
	end
	params.FilterDescendantsInstances = ignore

	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 500
end

local function useKey(key: string)
	if PowerMenu.IsVisible() or ShopMenu.IsVisible() or QuestMenu.IsVisible() or AchievementMenu.IsVisible() or OptionsMenu.IsVisible() then
		return
	end
	if key == Powers.Awakening.Key then
		Awaken:FireServer()
		return
	end
	if (player:GetAttribute("Power") or "") == "" then
		PowerMenu.SetVisible(true)
		return
	end
	Cast:FireServer(key, getAimPosition())
end

-- Abrir uma tela fecha as outras
local menus = { PowerMenu, ShopMenu, QuestMenu, AchievementMenu, OptionsMenu }
local function closeOthers(keep: any)
	for _, menu in menus do
		if menu ~= keep then
			menu.SetVisible(false)
		end
	end
end
local function togglePowers()
	PowerMenu.Toggle()
	if PowerMenu.IsVisible() then
		closeOthers(PowerMenu)
	end
end
ShopMenu.OnOpen(function()
	closeOthers(ShopMenu)
end)
QuestMenu.OnOpen(function()
	closeOthers(QuestMenu)
end)
AchievementMenu.OnOpen(function()
	closeOthers(AchievementMenu)
end)
OptionsMenu.OnOpen(function()
	closeOthers(OptionsMenu)
end)
PowerMenu.OnShopRequested(function()
	ShopMenu.SetVisible(true)
end)

local keyMap: { [Enum.KeyCode]: string } = {}
for _, key in Powers.Keys do
	keyMap[(Enum.KeyCode :: any)[key]] = key
end
keyMap[(Enum.KeyCode :: any)[Powers.Awakening.Key]] = Powers.Awakening.Key

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return -- digitando no chat, etc.
	end
	if input.KeyCode == Enum.KeyCode.P then
		togglePowers()
		return
	end
	if input.KeyCode == Enum.KeyCode.L then
		ShopMenu.Toggle()
		return
	end
	if input.KeyCode == Enum.KeyCode.M then
		QuestMenu.Toggle()
		return
	end
	if input.KeyCode == Enum.KeyCode.K then
		AchievementMenu.Toggle()
		return
	end
	if input.KeyCode == Enum.KeyCode.N then
		OptionsMenu.Toggle()
		return
	end
	local key = keyMap[input.KeyCode]
	if key then
		useKey(key)
	end
end)

Hud.OnSlotClicked(useKey)
Hud.OnChangePowerClicked(togglePowers)

Net.Get("Notify").OnClientEvent:Connect(function(text, color)
	Hud.Notify(text, color)
end)
Net.Get("DamageNumber").OnClientEvent:Connect(function(position, amount, color)
	Hud.DamageNumber(position, amount, color)
end)

-- Primeira vez no jogo: abre a roleta quando os dados carregarem
task.spawn(function()
	while player:GetAttribute("Power") == nil do
		player:GetAttributeChangedSignal("Power"):Wait()
	end
	if player:GetAttribute("Power") == "" then
		PowerMenu.SetVisible(true)
	end
end)

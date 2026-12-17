-- Net: cria (no servidor) e busca (no cliente) os RemoteEvents do jogo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local REMOTES = {
	"Cast", -- cliente -> servidor: (tecla, posicaoAlvo)
	"SelectPower", -- cliente -> servidor: equipar um poder que já tem (idDoPoder)
	"Awaken", -- cliente -> servidor: ativar o Despertar
	"Notify", -- servidor -> cliente: (texto, cor?)
	"DamageNumber", -- servidor -> cliente: (posicao, dano, cor)
	"Spin", -- cliente -> servidor: girar a roleta
	"SpinResult", -- servidor -> cliente: (idDoPoder, eNovo, equipouSozinho)
	"Buy", -- cliente -> servidor: comprar na loja ("Pass" ou "Product", chave)
	"Effect", -- servidor -> clientes: ("Sound", nome, posicao, tom) ou ("Shake", posicao, forca, raio)
	"ClaimQuest", -- cliente -> servidor: resgatar a recompensa da missão (indice)
	"SetOption", -- cliente -> servidor: mudar uma opção (id, true/false)
	"EquipTitle", -- cliente -> servidor: usar o título de uma conquista (id, ou "" para tirar)
	"ClaimQuestBonus", -- cliente -> servidor: resgatar o bônus de completar todas as missões do dia
}

local folder: Folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in REMOTES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

local Net = {}

function Net.Get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

return Net

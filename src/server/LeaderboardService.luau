-- LeaderboardService: placares no mapa com o TOP 10 de TODOS os servidores
-- (OrderedDataStore). Se o DataStore não estiver disponível (ex.: Studio sem acesso
-- à API), mostra o ranking só de quem está neste servidor.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)

local LeaderboardService = {}

local REFRESH_TIME = 60 -- segundos entre atualizações dos placares
local PUSH_TIME = 120 -- segundos entre envios das pontuações de quem está online
local TOP = 10

type Board = {
	Key: string, -- nome do OrderedDataStore
	Title: string,
	Color: Color3,
	-- pontuação gravada (precisa ser número inteiro)
	Score: (Player) -> number,
	-- texto mostrado no placar a partir da pontuação
	Format: (number) -> string,
}

local BOARDS: { Board } = {
	{
		Key = "Ranking_Nivel_v1",
		Title = "🏆 TOP NÍVEL",
		Color = Color3.fromRGB(255, 200, 60),
		-- nível vale mais que XP: Nv.10 com 5 XP fica acima de Nv.9 com 900 XP
		Score = function(player)
			local level = player:GetAttribute("Level") or 1
			local xp = math.clamp(math.floor(player:GetAttribute("XP") or 0), 0, 999999)
			return level * 1000000 + xp
		end,
		Format = function(score)
			return "Nv. " .. math.floor(score / 1000000)
		end,
	},
	{
		Key = "Ranking_Abates_v1",
		Title = "⚔ TOP ABATES",
		Color = Color3.fromRGB(255, 90, 90),
		Score = function(player)
			return math.floor(player:GetAttribute("Kills") or 0)
		end,
		Format = function(score)
			return tostring(score)
		end,
	},
	{
		Key = "Ranking_Arena_v1",
		Title = "🥊 TOP ARENA",
		Color = Color3.fromRGB(255, 120, 60),
		Score = function(player)
			return math.floor(player:GetAttribute("PvPKills") or 0)
		end,
		Format = function(score)
			return tostring(score)
		end,
	},
	{
		Key = "Ranking_Chefes_v1",
		Title = "👹 TOP CHEFES",
		Color = Color3.fromRGB(200, 90, 255),
		Score = function(player)
			return math.floor(player:GetAttribute("BossKills") or 0)
		end,
		Format = function(score)
			return tostring(score)
		end,
	},
}

local stores: { [string]: OrderedDataStore } = {}
local available = true
for _, board in BOARDS do
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.Key)
	end)
	if ok then
		stores[board.Key] = store
	else
		available = false
	end
end

---------------------------------------------------------------------------
-- Nomes (com cache, pois a busca é lenta)

local nameCache: { [number]: string } = {}
local function nameOf(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local online = Players:GetPlayerByUserId(userId)
	if online then
		nameCache[userId] = online.Name
		return online.Name
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and name then
		nameCache[userId] = name
		return name
	end
	return "Jogador " .. userId
end

---------------------------------------------------------------------------
-- Placares físicos

type Display = { Rows: { { Name: TextLabel, Value: TextLabel } }, Footer: TextLabel }
local displays: { [string]: Display } = {}

local RANK_COLORS = {
	Color3.fromRGB(255, 215, 80), -- ouro
	Color3.fromRGB(210, 215, 225), -- prata
	Color3.fromRGB(215, 140, 80), -- bronze
}

local function buildBoard(board: Board, cframe: CFrame, parent: Instance)
	local part = Instance.new("Part")
	part.Name = "Placar_" .. board.Key
	part.Anchored = true
	part.Size = Vector3.new(14, 18, 1)
	part.CFrame = cframe
	part.Color = Color3.fromRGB(18, 18, 26)
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent

	local frame = Instance.new("Part")
	frame.Name = "Moldura"
	frame.Anchored = true
	frame.Size = Vector3.new(14.6, 18.6, 0.8)
	frame.CFrame = cframe * CFrame.new(0, 0, 0.2)
	frame.Color = board.Color
	frame.Material = Enum.Material.Neon
	frame.Parent = parent

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = part

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 90)
	title.BackgroundColor3 = board.Color
	title.BackgroundTransparency = 0.2
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.4
	title.Text = board.Title
	title.Parent = gui

	local rows = {}
	local rowHeight = 52
	for i = 1, TOP do
		local y = 100 + (i - 1) * rowHeight
		local rankColor = RANK_COLORS[i] or Color3.fromRGB(180, 180, 195)

		local rank = Instance.new("TextLabel")
		rank.Position = UDim2.fromOffset(12, y)
		rank.Size = UDim2.fromOffset(60, rowHeight - 6)
		rank.BackgroundTransparency = 1
		rank.Font = Enum.Font.GothamBlack
		rank.TextScaled = true
		rank.TextColor3 = rankColor
		rank.Text = "#" .. i
		rank.Parent = gui

		local name = Instance.new("TextLabel")
		name.Position = UDim2.fromOffset(80, y)
		name.Size = UDim2.new(1, -240, 0, rowHeight - 6)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.GothamBold
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = if i <= 3 then rankColor else Color3.new(1, 1, 1)
		name.Text = "-"
		name.Parent = gui

		local value = Instance.new("TextLabel")
		value.AnchorPoint = Vector2.new(1, 0)
		value.Position = UDim2.new(1, -14, 0, y)
		value.Size = UDim2.fromOffset(150, rowHeight - 6)
		value.BackgroundTransparency = 1
		value.Font = Enum.Font.GothamBold
		value.TextScaled = true
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextColor3 = Color3.fromRGB(220, 220, 235)
		value.Text = ""
		value.Parent = gui

		table.insert(rows, { Name = name, Value = value })
	end

	local footer = Instance.new("TextLabel")
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 0, 1, -6)
	footer.Size = UDim2.new(1, 0, 0, 34)
	footer.BackgroundTransparency = 1
	footer.Font = Enum.Font.Gotham
	footer.TextScaled = true
	footer.TextColor3 = Color3.fromRGB(150, 150, 170)
	footer.Text = "Carregando..."
	footer.Parent = gui

	displays[board.Key] = { Rows = rows, Footer = footer }
end

---------------------------------------------------------------------------
-- Leitura e escrita

type Entry = { UserId: number, Score: number }
local warned: { [string]: boolean } = {}

local function fetchGlobal(board: Board): { Entry }?
	local store = stores[board.Key]
	if not store then
		return nil
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if not ok then
		if not warned[board.Key] then
			warned[board.Key] = true
			warn("[Ranking] não foi possível ler " .. board.Key .. " (usando ranking do servidor): " .. tostring(page))
		end
		return nil
	end
	local list = {}
	for _, item in page do
		local userId = tonumber(item.key)
		if userId then
			table.insert(list, { UserId = userId, Score = item.value })
		end
	end
	return list
end

-- Ranking só com quem está online (plano B quando não há DataStore)
local function fetchServer(board: Board): { Entry }
	local list = {}
	for _, player in Players:GetPlayers() do
		if DataService.IsLoaded(player) then
			table.insert(list, { UserId = player.UserId, Score = board.Score(player) })
		end
	end
	table.sort(list, function(a, b)
		return a.Score > b.Score
	end)
	while #list > TOP do
		table.remove(list)
	end
	return list
end

local function pushScores(player: Player)
	if not available or not DataService.CanSave(player) then
		return -- não envia dados de quem não carregou direito
	end
	for _, board in BOARDS do
		local store = stores[board.Key]
		local score = board.Score(player)
		if store and score > 0 then
			pcall(function()
				store:SetAsync(tostring(player.UserId), score)
			end)
		end
	end
end

local function refresh()
	local crownHolders: { [number]: boolean } = {}
	for _, board in BOARDS do
		local display = displays[board.Key]
		local entries = fetchGlobal(board)
		local isGlobal = entries ~= nil
		if not entries then
			entries = fetchServer(board)
		end

		for i, row in display.Rows do
			local entry = entries[i]
			if entry then
				row.Name.Text = nameOf(entry.UserId)
				row.Value.Text = board.Format(entry.Score)
			else
				row.Name.Text = "-"
				row.Value.Text = ""
			end
		end
		display.Footer.Text = if isGlobal
			then "Todos os servidores • atualiza a cada minuto"
			else "Só este servidor (ranking global indisponível)"

		if entries[1] and entries[1].Score > 0 then
			crownHolders[entries[1].UserId] = true
		end
	end

	-- Coroa 👑 na etiqueta de quem é Top 1 em algum placar
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Crown", if crownHolders[player.UserId] then true else nil)
	end
end

function LeaderboardService.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Placares"
	folder.Parent = workspace

	-- Atrás do spawn, virados para ele
	local spacing = 18
	for i, board in BOARDS do
		local x = (i - (#BOARDS + 1) / 2) * spacing
		local position = Vector3.new(x, 10, 58)
		buildBoard(board, CFrame.lookAt(position, position + Vector3.new(0, 0, -1)), folder)
	end

	Players.PlayerRemoving:Connect(pushScores)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(pushScores, player)
		end
	end)

	task.spawn(function()
		while true do
			refresh()
			task.wait(REFRESH_TIME)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(PUSH_TIME)
			for _, player in Players:GetPlayers() do
				pushScores(player)
			end
		end
	end)
end

return LeaderboardService

-- Ponto de entrada do servidor: inicia todos os serviços.
local DataService = require(script.DataService)
local PowerService = require(script.PowerService)
local DummyService = require(script.DummyService)

DataService.Start()
PowerService.Start()
DummyService.Start()

print("[PoderesAnime] servidor iniciado")

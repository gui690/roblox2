-- Ponto de entrada do servidor: inicia todos os serviços.
local DataService = require(script.DataService)
local PowerService = require(script.PowerService)
local DummyService = require(script.DummyService)
local MapService = require(script.MapService)
local EnemyService = require(script.EnemyService)
local BossService = require(script.BossService)
local SpinService = require(script.SpinService)

DataService.Start()
PowerService.Start()
SpinService.Start()
MapService.Start()
DummyService.Start()
EnemyService.Start()
BossService.Start()

print("[PoderesAnime] servidor iniciado")

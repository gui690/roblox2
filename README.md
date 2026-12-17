# Poderes Anime (Roblox)

Jogo de Roblox de combate com poderes no estilo anime. Os poderes são originais:
você escolhe um, treina nos bonecos, sobe de nível e libera o **Despertar**.

## Como abrir

### Jeito rápido (sem instalar nada)
1. Baixe o arquivo **`PoderesAnime.rbxlx`** deste repositório.
2. Dê dois cliques nele (ou, no Roblox Studio, use *File > Open from File*).
3. Aperte **Play** (F5).

### Jeito profissional (com Rojo, para editar o código no VS Code)
1. Instale o [Rojo](https://rojo.space) (programa + plugin do Studio).
2. Nesta pasta, rode `rojo serve`.
3. No Studio, abra um lugar vazio, clique no plugin do Rojo e em **Connect**.
4. Tudo que você salvar em `src/` vai aparecer no Studio na hora.

Para gerar o `.rbxlx` de novo depois de mudar o código: `rojo build -o PoderesAnime.rbxlx`.

> Para o **salvamento de nível/XP** funcionar no Studio: *Game Settings > Security >
> Enable Studio Access to API Services*. (No jogo publicado funciona sozinho.)

## Controles

| Tecla | Ação |
|---|---|
| **Z / X / C** | Habilidades do seu poder (miram onde está o mouse) |
| **F** | Despertar (a partir do nível 5): dano x1,5 e energia em dobro por 15s |
| **P** | Abrir/fechar a escolha de poder |

No celular, toque nos botões da barra de baixo (a mira é o centro da tela).

## Poderes

| Poder | Z | X | C |
|---|---|---|---|
| 🔥 **Chama Infernal** | Bola de Fogo (projétil explosivo) | Explosão Solar (área) | Impulso Flamejante (avanço com dano) |
| ⚡ **Tempestade Viva** | Raio Celeste (raio do céu no mouse) | Corrente Voltaica (pula entre inimigos) | Passo Relâmpago (teleporte) |
| ❄️ **Gelo Eterno** | Lança de Gelo (deixa lento) | Prisão Glacial (congela em área) | Muralha Cristalina (escudo -60% de dano) |
| 🌑 **Sombra Faminta** | Orbe Sombrio (projétil) | Passo Sombrio (aparece atrás do inimigo) | Dreno Vital (área que rouba vida) |

## Inimigos e Chefão

Siga os caminhos de pedra a partir do spawn:

- **⚔ Acampamento Sombrio** (à direita): inimigos que andam, perseguem e atacam, e renascem depois de 8s.
  - **Lacaio Sombrio**: rápido, ataca corpo a corpo (+40 XP)
  - **Brutamontes**: grande, lento e bate forte (+90 XP)
  - **Arqueiro Espectral**: atira de longe e foge se você chegar perto (+55 XP)
- **👹 Arena do Chefe** (à esquerda): o **Shogun do Abismo** (3000 de vida), com barra de vida no topo da tela.
  - **Pisão**: círculo vermelho em volta dele, saia de dentro!
  - **Meteoros**: círculos aparecem embaixo de cada jogador, então corra.
  - **Investida**: uma linha vermelha mostra o caminho, então saia da frente.
  - Com 50% de vida fica **FURIOSO**: mais rápido, mais meteoros e chama lacaios.
  - **Todos** que causaram dano ganham +500 XP. Ele volta 2 minutos depois.
  - Se todo mundo sair da arena, ele volta ao centro e recupera a vida.

Dica: o Gelo deixa inimigos lentos e congela os normais, mas o chefe só fica um pouco mais lento.

Cada habilidade gasta **energia** (regenera sozinha) e tem **tempo de recarga**.
Causar dano dá XP; cada nível aumenta o dano em 5%.

## Como o código está organizado

```
src/
  shared/            (ReplicatedStorage.Shared — servidor e cliente leem)
    Powers.luau      ← TODA a configuração: poderes, dano, recarga, energia, níveis
    Net.luau         ← RemoteEvents
  server/            (ServerScriptService.Server)
    init.server.luau ← inicia tudo
    PowerService     ← valida e executa as habilidades (anti-trapaça)
    Abilities        ← o comportamento de cada tipo de habilidade
    Combat           ← alvos, dano, lentidão/congelamento, XP
    DataService      ← salva nível, XP e poder (DataStore)
    DummyService     ← bonecos de treino
    EnemyConfig      ← TODA a configuração de inimigos e do chefão (vida, dano, XP...)
    EnemyService     ← inteligência dos inimigos do acampamento
    BossService      ← o chefão e seus ataques
    EnemyUtil        ← criar personagem R15, animações, ferir jogadores
    MapService       ← acampamento, arena, placas e caminhos
    VFX              ← efeitos visuais
  client/            (StarterPlayerScripts.Client)
    init.client.luau ← teclado, toque e mira
    Hud              ← interface (barras, botões, escolha de poder)
```

O servidor decide tudo (dano, recarga, energia); o cliente só manda "apertei Z mirando aqui".
Assim um exploiter não consegue dar dano infinito.

### Criando um poder novo
Em `src/shared/Powers.luau`, copie um bloco (ex.: `Chama = { ... }`), mude o nome,
a cor e os números, e adicione o id em `Powers.Order`. Use qualquer `Kind` que já existe
(`Projectile`, `AreaBurst`, `Strike`, `Dash`, `Blink`, `Chain`, `ShadowStep`, `Shield`).
Para um comportamento totalmente novo, crie uma função com esse nome em `src/server/Abilities.luau`.

## Ideias para os próximos passos
- Animações de ataque e efeitos com partículas/sons
- Mapa com arena PvP e zona segura
- Sistema de "girar" poderes aleatórios (gacha) com raridades
- Loja com Game Pass e ranking (leaderstats)

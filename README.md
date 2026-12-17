# Poderes Anime (Roblox)

Jogo de Roblox de combate com poderes no estilo anime. Os poderes são originais:
você **gira a roleta** para ganhar poderes de raridades diferentes, treina nos bonecos,
enfrenta inimigos e o chefão, sobe de nível e libera o **Despertar**.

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
| **P** | Abrir/fechar a tela de Poderes (roleta e coleção) |
| **L** | Abrir/fechar a Loja |
| **M** | Abrir/fechar as Missões diárias |
| **K** | Abrir/fechar as Conquistas e títulos |
| **N** | Abrir/fechar as Opções |

No celular, toque nos botões da barra de baixo (a mira é o centro da tela).

## Roleta de poderes

Aperte **P** (ou o botão **🎲 Poderes**) e clique em **GIRAR**. Cada giro sorteia um poder:

| Raridade | Chance | Poderes |
|---|---|---|
| Comum | 55% | Chama Infernal, Gelo Eterno, Punho da Montanha, Maré Viva |
| Raro | 30% | Tempestade Viva, Vendaval Cortante, Veneno Rastejante, Floresta Ancestral |
| Épico | 12% | Sombra Faminta, Lâmina Carmesim |
| **Lendário** | **3%** | **Coração Estelar, Vazio Primordial** |

A chance de cada raridade é dividida entre os poderes dela (ex.: cada Lendário tem 1,5%).

- Poder novo entra na sua **coleção**, e você equipa qualquer um que já tenha.
- Poder repetido vira XP (Comum +40, Raro +80, Épico +160, Lendário +400).
- **Garantia:** sem tirar Lendário, o 40º giro é Lendário com certeza (o contador aparece na tela).
- Quando alguém tira Lendário, o servidor inteiro fica sabendo.

**Como ganhar giros:** 3 ao entrar pela primeira vez · +1 por nível · +3 por derrotar o chefe ·
+1 grátis a cada 10 minutos jogando. No **Studio** você ganha +20 giros extras para testar
(mude `StudioBonusSpins` para 0 para desligar).

Pacotes de giros por Robux ficam na **Loja** (veja abaixo).

Todos esses números (chances, giros, garantia) ficam em `src/shared/Powers.luau`.

## Poderes

| Poder | Z | X | C |
|---|---|---|---|
| 🔥 **Chama Infernal** | Bola de Fogo (projétil explosivo) | Explosão Solar (área) | Impulso Flamejante (avanço com dano) |
| ⚡ **Tempestade Viva** | Raio Celeste (raio do céu no mouse) | Corrente Voltaica (pula entre inimigos) | Passo Relâmpago (teleporte) |
| ❄️ **Gelo Eterno** | Lança de Gelo (deixa lento) | Prisão Glacial (congela em área) | Muralha Cristalina (escudo -60% de dano) |
| 🌑 **Sombra Faminta** | Orbe Sombrio (projétil) | Passo Sombrio (aparece atrás do inimigo) | Dreno Vital (área que rouba vida) |
| 🌪 **Vendaval Cortante** | Lâmina de Vento (projétil rápido) | Tornado (área no mouse, deixa lento) | Rajada (avanço longo) |
| ⭐ **Coração Estelar** | Cometa (meteoro no mouse) | Supernova (explosão enorme) | Colapso Gravitacional (área no mouse, quase congela) |
| 🪨 **Punho da Montanha** | Pedregulho (projétil que empurra) | Fenda Sísmica (linha de espinhos de pedra) | Pele de Granito (escudo -50% por 7s) |
| 🌊 **Maré Viva** | Bala d'Água (rápida e barata) | Onda Gigante (parede de água que empurra) | Fonte Restauradora (cura você e aliados perto) |
| 🧪 **Veneno Rastejante** | Dardo Tóxico (envenena) | Nuvem Ácida (área que fica no chão) | Rastro Venenoso (avanço que envenena) |
| 🌿 **Floresta Ancestral** | Semente Explosiva (projétil em área) | Raízes Presas (prende no lugar) | Seiva Vital (cura forte em grupo) |
| 🗡 **Lâmina Carmesim** | Corte Carmesim (corte rápido, rouba vida) | Tempestade de Lâminas (6 cortes em volta) | Golpe Fantasma (aparece atrás e rouba vida) |
| 🌌 **Vazio Primordial** | Lança do Vazio (projétil fortíssimo) | Singularidade (buraco negro que puxa e explode) | Fenda Dimensional (teleporte explosivo) |

Efeitos especiais: **veneno** continua causando dano por alguns segundos; **empurrão** e **puxão**
só movem NPCs (jogadores e o chefe não são arremessados); as **curas** também funcionam em aliados perto.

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

## Loja (Game Passes e giros)

Aperte **L** ou o botão **🛒 Loja**.

| Game Pass | Efeito |
|---|---|
| ⭐ **VIP** | +25% de XP e etiqueta **[VIP]** dourada; o servidor anuncia quando alguém vira VIP |
| 📈 **XP em Dobro** | 2× XP em tudo (com o VIP: 2,5×) |
| 🍀 **Sorte Lendária** | Épico e Lendário com chance em dobro na roleta (12%→24% e 3%→6%) |
| ⚡ **Energia+** | +50% de energia máxima e regeneração |

Pacotes de giros (Developer Products): **5 Giros** e **15 Giros**.

### Como ativar a loja
1. Publique o jogo (*File > Publish to Roblox*).
2. No [Creator Hub](https://create.roblox.com), abra seu jogo e vá em **Monetization**:
   - **Passes:** crie os 4 Game Passes e defina o preço de cada um.
   - **Developer Products:** crie os 2 pacotes de giros e defina o preço.
3. Copie cada ID para o campo `Id` correspondente em **`src/shared/Shop.luau`**.

O preço aparece sozinho na loja, porque é lido do Roblox. Itens com `Id = 0` ficam escondidos no jogo
publicado, e no Studio aparecem como "ID não configurado".

**Testar os efeitos sem comprar:** em `Shop.luau`, coloque `StudioGiveAllPasses = true`. Isso só
vale no Studio.

**Regras do Roblox que o jogo já cumpre:**
- A roleta mostra a chance real de cada poder, já contando a Sorte Lendária de quem tem o passe.
- A Sorte Lendária e os giros ficam escondidos nos países onde é proibido vender itens aleatórios.
- A compra de giros só é confirmada depois de salvar, e a mesma compra nunca é entregue duas vezes.

## Animações de ataque

Cada habilidade tem uma animação feita **por código**: o jogo gira as juntas do personagem
por quadros-chave, sem precisar enviar nenhum arquivo. O personagem continua andando enquanto ataca.

| Animação | Usada em |
|---|---|
| **Disparo** (lança com a mão) | projéteis; arqueiros inimigos |
| **Explosao** (braços para cima e abre tudo) | ataques em área; pisão do chefe |
| **Invocar** (aponta para o céu e depois para o alvo) | Raio Celeste, Cometa, Tornado; meteoros do chefe |
| **Investida** (corpo inclinado) | avanços e teleportes; investida do chefe |
| **Canalizar** (dois braços para frente) | Corrente Voltaica, Dreno Vital, Colapso Gravitacional |
| **Corte** (golpe em diagonal) | Passo Sombrio |
| **Defesa** (braços cruzados) | Muralha Cristalina |
| **Despertar** (concentra e libera) | Despertar; chefe ao aparecer, ficar furioso e chamar reforços |

> ⚠ As animações precisam de personagens **R15**. Em *Game Settings > Avatar*, escolha **R15**.
> Com R6 o jogo funciona normalmente, só que sem essas animações.

**Mudar ou criar animações:** edite `src/shared/Poses.luau`. O topo do arquivo explica cada junta
e ângulo. Para trocar a animação de uma habilidade, use `Pose = "Nome"` nela, em `Powers.luau`.

**Usar animações suas, feitas no Animation Editor do Studio:** envie a animação na **mesma conta ou
grupo dono do jogo** e coloque `AnimationId = "rbxassetid://NUMERO"` na habilidade (ou em
`Powers.Awakening`). O Roblox não deixa usar animações enviadas por outras pessoas.

## Ranking

- **Lista de jogadores (leaderstats):** colunas **Nível**, **Abates**, **Chefes** e **Poder**.
  - Abates contam inimigos e jogadores derrotados (bonecos de treino não contam).
  - Chefes conta cada vez que você ajudou a derrotar o chefão.
- **Placares no mapa** (atrás do spawn): **Top Nível**, **Top Abates**, **Top Arena** e **Top Chefes**, com o
  TOP 10 de **todos os servidores**. Eles se atualizam a cada minuto.
  - As pontuações são enviadas a cada 2 minutos e quando o jogador sai.
  - No Studio sem acesso à API, os placares mostram só quem está no servidor
    (o rodapé avisa "Só este servidor").
- **Etiqueta em cima da cabeça:** nível e poder equipado, na cor do poder. Quem é **#1** em algum
  placar ganha uma 👑, e durante o Despertar o nome do poder fica entre ★.

Para criar outro placar, copie um item de `BOARDS` em `src/server/LeaderboardService.luau`.

## Arena PvP e zona segura

- **🛡 Zona Segura** (o domo verde em volta do spawn e dos placares): ninguém leva dano de jogadores
  nem de inimigos, e a vida se recupera rápido. Os inimigos também param de perseguir quem entra nela.
- **⚔ Arena PvP** (siga o caminho vermelho que passa pelos bonecos de treino): só aqui os poderes
  acertam outros jogadores, e só se **os dois** estiverem dentro da arena. Tem muro com 4 entradas
  e blocos para se proteger dos projéteis.
- No canto da tela aparece em que zona você está, e um aviso quando entra ou sai da arena.
- **Recompensas por abate na arena:** +60 XP, mais +20 XP por abate seguido (até +200).
  - Sequências de 3, 5, 10, 15 e 20 abates são anunciadas para o servidor inteiro.
  - Quem encerra a sequência de alguém (3 ou mais) ganha +50 XP por abate da sequência.
  - A sequência acaba quando você morre.
- Os abates na arena contam para o placar **🥊 TOP ARENA** e ficam salvos.

**Mudar as regras:** em **`src/shared/Zones.luau`**, troque `PvPMode`:
`"Arena"` (padrão), `"Livre"` (PvP em todo o mapa, menos na zona segura) ou `"Desligado"`.
No mesmo arquivo dá para mudar o tamanho e o lugar das zonas, a cura e as recompensas.

## Missões diárias

Aperte **M** ou o botão **📜 Missões**. Todo dia você recebe **3 missões** sorteadas, por exemplo:

| Missão | Recompensa |
|---|---|
| Derrote 15 inimigos | +300 XP e +1 giro |
| Derrote 5 Arqueiros Espectrais / 3 Brutamontes | +250 a 300 XP e +1 giro |
| Cause 3000 de dano | +250 XP |
| Use habilidades 50 vezes | +200 XP e +1 giro |
| Gire a roleta 2 vezes | +150 XP |
| Ajude a derrotar o Shogun do Abismo (nível 3+) | +600 XP e +2 giros |
| Use o Despertar 2 vezes (nível 5+) | +300 XP e +1 giro |

- Quando uma missão termina, aparece um aviso e o botão ganha um **!** vermelho. Clique em **Resgatar**.
- Resgatou as 3? Ganhe o **bônus diário**: +300 XP e +2 giros, mais **+1 giro por dia seguido**
  (🔥 sequência, até +3). Se pular um dia, a sequência volta a zero.
- As missões trocam todo dia às **00:00 de Brasília** (03:00 UTC). A tela mostra quanto falta.
- Dano em bonecos de treino não conta. O progresso fica salvo junto com o resto dos dados.

Para mudar as missões, edite **`src/shared/Quests.luau`**: cada missão tem um texto, um tipo
(`KillEnemy`, `Damage`, `Ability`, `Spin`, `Boss`, `Awaken`), uma meta e a recompensa.
Para trocar o horário de virada, mude `ResetHourUTC`.

## Conquistas e títulos

Aperte **K** ou o botão **🏅 Conquistas**. São **21 conquistas** em 4 níveis
(**Bronze**, **Prata**, **Ouro** e **Mítico**), cada uma com barra de progresso:

| Categoria | Exemplos | Títulos |
|---|---|---|
| Nível | nível 5, 15, 30 e 50 | Aprendiz, Veterano, Mestre dos Poderes, Lenda Viva |
| Abates | 50, 300 e 1000 abates | Exterminador, Ceifador |
| Chefe | derrotar o chefe 1, 10 e 50 vezes | Caçador de Chefes, Pesadelo do Abismo |
| Arena PvP | 10 e 100 abates, sequência de 5 e 10 | Gladiador, Campeão da Arena, Imparável, Intocável |
| Coleção | 6 poderes, todos os poderes, 1 Lendário | Colecionador, Mestre Elemental, Escolhido pelas Estrelas |
| Roleta | girar 50 e 300 vezes | Mestre da Roleta |
| Missões | completar 10 e 60 missões diárias | Incansável |

- Ao desbloquear, você ganha **XP e giros** na hora. As conquistas de Ouro e Mítico são anunciadas
  para o servidor inteiro.
- **Títulos:** clique em **Usar título** e ele aparece em cima da sua cabeça, na cor da conquista
  (ex.: «Caçador de Chefes»). Dá para trocar ou tirar quando quiser.
- **Auras:** títulos de **Ouro** dão um brilho dourado em volta do personagem. Títulos **Míticos**
  dão aura completa com partículas, luz e uma **auréola de orbes** em cima da cabeça:
  - «Lenda Viva»: estrelas douradas · «Pesadelo do Abismo»: sombras carmesim
  - «Intocável»: faíscas azuis · «Mestre Elemental»: aura que alterna as cores de todos os poderes
- Quem já jogava antes recebe na hora as conquistas que já tinha cumprido, com as recompensas.
- Conquistas, título e os contadores novos (giros feitos, missões completas, melhor sequência na
  arena) ficam salvos.

Para criar uma conquista, copie uma linha de **`src/shared/Achievements.luau`**, mude o nome,
a meta e a recompensa, e coloque o id em `Achievements.Order`. Em conquistas Míticas, `AuraTheme`
e `AuraColor` escolhem o visual da aura (e `Rainbow = true` faz ela mudar de cor). Para contar algo novo, crie um
contador em `COUNTERS` (`DataService`) e uma função em `Achievements.Stats`.

## Opções

Aperte **N** ou o botão **⚙ Opções**. Cada opção é um interruptor, e a escolha fica salva na sua conta:

| Opção | O que faz |
|---|---|
| Esconder auras dos outros jogadores | Brilhos e auréolas de títulos dos outros somem da **sua** tela |
| Esconder a minha aura (só para mim) | Você deixa de ver a sua aura, mas os outros continuam vendo |
| Desligar tremor de câmera | Explosões e ataques fortes não balançam mais a tela |

As opções só mudam o que você vê: não mudam nada para os outros jogadores.
Para criar uma opção nova, adicione em **`src/shared/Options.luau`** e leia com
`Options.Get(player, "SuaOpcao")` no cliente.

## Sons e partículas

- Cada poder tem um **tema** de partículas (`Theme` em `Powers.luau`): Fogo, Raio, Gelo, Vento,
  Sombra, Estrela, Terra, Água, Veneno, Sangue, Natureza e Vazio. Os projéteis deixam rastro, os impactos soltam faíscas, e há poeira no chão.
- Bola de Fogo, Explosão Solar, Cometa, Supernova, Singularidade, Fenda Dimensional e os ataques do chefe usam **explosões de verdade**
  do Roblox, com som e efeito embutidos. Elas não causam dano extra: o dano continua sendo do nosso sistema.
- **Tremor de câmera** em impactos fortes: Despertar, explosões e todos os ataques do chefe.
- Sons de interface: tique da roleta, som por raridade e som de subir de nível.

**Trocar sons:** abra `src/shared/Sounds.luau`. Cada som tem uma lista de IDs. O jogo testa
cada um ao entrar e usa o primeiro que carregar. Os padrões são sons clássicos que vêm dentro do Roblox.
Para usar um som da **Creator Store** (os feitos "by Roblox" são públicos), coloque
`"rbxassetid://NUMERO"` como **primeiro** item da lista. Se nenhum som de uma lista carregar,
aparece um aviso `[Sons]` no Output dizendo qual.

**Criar um tema de partículas:** em `src/server/VFX.luau`, copie um item de `PRESETS` e use o nome no `Theme` do poder.

## Como o código está organizado

```
src/
  shared/            (ReplicatedStorage.Shared — servidor e cliente leem)
    Powers.luau      ← TODA a configuração: poderes, raridades, giros, dano, recarga, energia, níveis
    Shop.luau        ← Game Passes e pacotes de giros (coloque os IDs aqui)
    Quests.luau      ← missões diárias: tipos, metas e recompensas
    Achievements.luau ← conquistas, metas, recompensas e títulos
    Options.luau     ← opções do jogador (tela ⚙)
    Sounds.luau      ← lista de sons (troque os IDs aqui)
    Zones.luau       ← zona segura, arena PvP e regras de PvP
    Poses.luau       ← animações de ataque por código (quadros-chave)
    Net.luau         ← RemoteEvents
  server/            (ServerScriptService.Server)
    init.server.luau ← inicia tudo
    PowerService     ← valida e executa as habilidades (anti-trapaça)
    Abilities        ← o comportamento de cada tipo de habilidade
    Combat           ← alvos, dano, lentidão/congelamento, XP
    DataService      ← salva nível, XP, poder, coleção, giros, contadores, missões, conquistas, título e opções (DataStore)
    LeaderstatsService ← colunas da lista de jogadores e etiqueta em cima da cabeça (com título)
    LeaderboardService ← placares globais TOP 10 no mapa
    SpinService      ← roleta: sorteio, garantia e giro grátis
    ShopService      ← loja: Game Passes, compra de giros e regras do Roblox
    QuestService     ← missões diárias: sorteio do dia, progresso, resgate e sequência
    ZoneService      ← zona segura (cura) e arena PvP (abates, sequências, anúncios)
    AchievementService ← desbloqueia conquistas, dá recompensas, troca o título e a aura
    DummyService     ← bonecos de treino
    EnemyConfig      ← TODA a configuração de inimigos e do chefão (vida, dano, XP...)
    EnemyService     ← inteligência dos inimigos do acampamento
    BossService      ← o chefão e seus ataques
    EnemyUtil        ← criar personagem R15, animações, ferir jogadores
    MapService       ← zona segura, arena PvP, acampamento, arena do chefe, placas e caminhos
    VFX              ← efeitos: formas neon, partículas por tema, explosões, sons, tremor
  client/            (StarterPlayerScripts.Client)
    init.client.luau ← teclado, toque e mira
    Effects          ← toca os sons, treme a câmera e dispara as animações
    PoseAnimator     ← motor que toca as poses girando as juntas do personagem
    Hud              ← interface (barras, botões, avisos, barra do chefe, zona atual)
    PowerMenu        ← tela de Poderes: roleta e coleção
    ShopMenu         ← tela da Loja
    QuestMenu        ← tela das Missões diárias
    AchievementMenu  ← tela de Conquistas e títulos
    OptionsMenu      ← tela de Opções
    AuraFilter       ← esconde auras de título só na sua tela, conforme as opções
    UI               ← ajudantes para criar interface
```

O servidor decide tudo (dano, recarga, energia); o cliente só manda "apertei Z mirando aqui".
Assim um exploiter não consegue dar dano infinito.

### Criando um poder novo
Em `src/shared/Powers.luau`, copie um bloco (ex.: `Chama = { ... }`), mude o nome,
a raridade (`Rarity`), a cor e os números, e adicione o id em `Powers.Order`.
Ele entra na roleta sozinho. Use qualquer `Kind` que já existe
(`Projectile`, `AreaBurst`, `Strike`, `Dash`, `Blink`, `Chain`, `ShadowStep`, `Shield`,
`Fissure`, `Wave`, `Heal`, `Zone`, `Slash`) e os efeitos extras `Slow`, `Poison`, `Knockback`
e `Lifesteal` (a lista completa com exemplos fica no topo de `Powers.luau`).
Para um visual novo, crie um tema de partículas em `PRESETS` no `src/server/VFX.luau`.
Para um comportamento totalmente novo, crie uma função com esse nome em `src/server/Abilities.luau`.

## Ideias para os próximos passos
- Missão diária de arena e modo "Rei da Arena" com recompensa a cada minuto no topo
- Auréola girando (animada no cliente) e mais opções, como volume dos efeitos
- Segundo chefão

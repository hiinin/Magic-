# Lobby e NPCs

O lobby é o mapa em que o jogo abre (F5). Segue os seus desenhos: um salão
com cada coisa no canto que você marcou, e o gamble numa sala separada.

![O lobby inteiro](imagens/hub_mapa.png)

| No desenho | No jogo |
|---|---|
| Ferreiro, em cima à esquerda | Forja com o titã. Atrás dele sobe um paredão de basalto com a fornalha acesa, uma cabeça de pedra que cospe a lava, engrenagens, chaminés e armas gigantes penduradas |
| Start game, em cima no meio | Portão de pedra com luz na fresta. Perto dele aparece **E: Iniciar o jogo**; a tecla abre as duas folhas e mostra a passagem. **A partida ainda não começa**; ele fecha quando o mago vai embora |
| NPC da árvore elemental, em cima à direita | A deusa, numa capela recuada com **dois andares de vitrais**, separados por um balcão com lampiões e hera: a ponta das janelas fica um pouco atrás do portão. Perto dela aparece **E: Árvore de elementos** |
| Meio do salão (pedido depois) | A fonte: duas mãos de osso seguram um cristal que derrama água em seis quedas. Perto dela aparece **E: Árvore de passivas** ([arvore-basica.md](arvore-basica.md)) |
| Dummys, na sala nova embaixo | O treino: um pátio de Velho Oeste abandonado, com três bonecos juntos e um sozinho |
| Gamble, numa sala separada à esquerda | O calabouço da Morte, no fim de um corredor com porta |
| Spawn, embaixo à direita | O círculo dos magos, com onze fachos de luz azul, grossos e finos, entrando na diagonal, de baixo à direita |

O **mercador** não estava no desenho: fica na **sala de tralhas**, no fim da
passagem à direita, na frente das estantes. Da deusa dá para ir direto até lá: não
há mais parede na frente da capela. A sala é redonda, com parede curva.
As estantes acompanham o fundo da sala, da entrada até a direita, com até nove
prateleiras cheias e uma escada encostada.
Os montes de coisas (baús, relógio, roda, livros, frascos) acompanham a parede
inteira, e o meio fica livre para o mago. Cai pólen amarelo do alto, devagar, na
sala toda.
A sala tem um filtro amarelado bem leve, que some na passagem. A força dele é
`warm_amount` no nó `PixelCamera` de `hub.tscn` (0 desliga).

![As estantes do mercador](imagens/hub_mercador.png)

![A sala de tralhas](imagens/hub_tralhas.png)

![A capela da deusa](imagens/hub_deusa.png)

![A forja](imagens/hub_forja.png)

![A fonte](imagens/hub_fonte.png)

![O portão aberto](imagens/hub_portao_aberto.png)

## Os NPCs

![Os quatro em movimento](imagens/vendedores.gif)

| Quem | Como é |
|---|---|
| **Titã ferreiro** | Gigante acorrentado dentro da lava, com elmo de ferro, fornalha atrás das costelas e um braço mecânico. Martela a bigorna |
| **Deusa da árvore** | Máscara de ouro sem rosto. Os galhos nascem da cabeça dela com frutos de gelo, raio e fogo, e um sol gira atrás |
| **Penhorista** | Mercador de capuz, chifres e pernas de bode, com uma mochila que tem olho e dentes. **Quando o mago chega perto, abre o casaco** e mostra a mercadoria |
| **A Morte** | Cuida da aposta. Manto rasgado, foice e uma ampulheta na cintura. Três dados de osso giram na frente dela e, a cada 5 segundos, rolam e param |

- **Quase sem interface por enquanto.** A deusa abre a árvore de elementos com E, e a fonte abre a de passivas. Os outros só olham para o mago e reagem; nenhuma loja abre e não aparece placa com nome.
- **O cristal das árvores está escondido por enquanto.** Não aparece, não segura o mago e não abre com F. Para trazer de volta, ligue `visible` no nó `TreeCrystal` de `hub.tscn`.
- **As teclas 1, 2 e 3 saíram**, junto com os três quadrados da barra. Os elementos se escolhem só na deusa; o Tab não abre mais a árvore.

## O calabouço

![O calabouço da Morte](imagens/hub_calabouco.png)

- **Porta:** abre sozinha quando o mago chega perto e fecha quando ele se afasta. Fechada, ela segura mago e tiro.
- **Mesa:** um sarcófago com dados, fichas de osso e a ampulheta.
- **Chão:** uma roda com as seis faces do dado; uma acende por vez.
- **Em volta:** celas com olhos no escuro, gaiolas, ossos e lápides de quem perdeu.

![O corredor e a porta](imagens/hub_corredor.png)

## O treino

![O treino](imagens/hub_treino.png)

- **Portinha:** de saloon, no corredor. Abre para o lado em que o mago empurra e fica balançando até parar. Não segura mago nem tiro.
- **Sala:** rocha toda recortada em volta, chão de poeira, cerca de tábuas quebradas, carroça sem roda, feno, alvos, cartazes e uma árvore seca.
- **Plaquinha embaixo de cada boneco:** **DPS** e **Total** da luta. Cada boneco conta o seu.
- **Quando a conta recomeça:** depois de 4 segundos sem levar dano a luta acaba. O resultado fica na placa, mais apagado, até o próximo golpe.
- **Números de dano:** os golpes seguidos no mesmo boneco se somam num número só, que depois sobe um degrau e dá lugar ao próximo. São no máximo três por boneco, nunca um em cima do outro, e o clarão das magias não os apaga.

![A portinha](imagens/hub_portinha.png)

Para mexer: `REST` em `training_dummy.gd` (segundos até a luta acabar) e `JOIN` em `damage_number.gd` (por quanto tempo os golpes se somam).

## Guardado, fora do mapa

Não estavam no desenho, então saíram, mas o código está pronto para voltar:

- **Estátuas dos magos:** saíram do círculo; estão no histórico do git, em `mage_circle.gd`.
- **Fonte antiga, com o geodo roxo:** `systems/map/hub/fonte.gd` e `_fountain` em `hub_props.gd`.
- **Escriba** (Grimório e conquistas): `kind = &"escriba"` em `vendor.gd` e `_library` em `hub_props.gd`.
- **Placas com nome e fala:** `systems/map/hub/hub_labels.gd`.
- **A caverna antiga:** `systems/map/world.tscn`, boa base para o primeiro mapa da partida.

## De onde veio

Peguei o clima das referências, não os desenhos: nenhum modelo ou textura foi copiado.

| Referência | O que ficou aqui |
|---|---|
| SWORN (suas imagens) e [a sombra de Mignola](https://mycomicscollection.com/en/blog/shadow-mignola-not-shadow-form/) | Sombra preta pesada e uma cor forte por canto |
| Mercador do Resident Evil 4 (sua imagem) | Capuz, lenço no rosto, mochila enorme e o gesto de abrir o casaco |
| O titã ferreiro do God of War (seu pedido) | Gigante preso na própria forja |

## Arquivos

| O quê | Onde |
|---|---|
| NPCs | `entities/vendors/` |
| Mapa, móveis, porta e círculo | `systems/map/hub/` |
| Sala de tralhas e estantes | `systems/map/hub/hub_junk.gd` |
| O alto da forja | `systems/map/hub/hub_forge_wall.gd` |
| O treino e o contorno dele | `systems/map/hub/hub_yard.gd` |
| Portinha de saloon | `systems/map/hub/saloon_door.gd` |
| Placa de DPS e números de dano | `systems/ui/dummy_meter.gd` e `systems/ui/damage_layer.gd` |
| Andares da capela | `STOREYS` em `systems/map/hub/hub_props.gd` |
| Posição de cada coisa | `systems/map/hub/hub.tscn` |
| Refazer as fotos | `godot --path . --script res://tools/hub_sheet.gd` |
| Teste | `godot --path . --script res://tools/test_hub.gd` (o treino: `test_training.gd`) |

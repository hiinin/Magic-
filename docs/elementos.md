# Elementos

Três elementos, três fusões e uma regra: **no máximo dois ao mesmo tempo**.
O que já está no jogo é a escolha (ligar e desligar) com todos os golpes e
efeitos, para testar. Ainda não há XP nem desbloqueio de nós.

![Árvore de elementos](imagens/arvore_elementos.png)

## Como testar

| Tecla | O que faz |
|---|---|
| **Tab** | Abre esta árvore direto (pausa o jogo) |
| **Clique** | Ataque (com 2 elementos, é outro) |
| **Q / E** | Habilidades (com 2 elementos, são outras) |
| **R** | Suprema (1 elemento) ou fusão (2 elementos) |
| **Shift** | Dash, que também muda com o elemento |

Todas as teclas podem ser trocadas em Esc > Configurações > Atalhos. Há seis
bonecos de treino na caverna para ver o dano em área.

## Por que querer 1, e por que querer 2

| | **1 elemento (puro)** | **2 elementos (fusão)** |
|---|---|---|
| Dano | +40% em tudo | normal |
| Cajado | um, maior, com coroa de cristais girando | um em cada mão |
| Ataque | versão melhorada | **outro golpe**, com os dois cajados juntos |
| Teclas | Q, E e **Suprema** | a Q de cada elemento, **transformada pelo outro**, e a **fusão** |
| Extra | passiva de Pureza | reação automática entre as marcas |

O puro dá os maiores golpes. A fusão dá mais dano contínuo em área, porque as
reações estouram sozinhas.

## A barra de poderes

Fica sempre no meio, embaixo. Cada poder tem ícone próprio e uma moldura do
elemento (chamas, cristais, raios, nuvens). **Pronto, ele fica erguido e
colorido; em recarga, desce, fica cinza e mostra os segundos.** Quando volta, sobe
com um clarão.

![A barra com um poder em recarga](imagens/barra_poderes.png)

![Todos os ícones](imagens/icones_poderes.png)

Os ícones e as molduras são pintados por código em `systems/ui/ui_icons.gd`.

## Os três elementos

| | **Raio** | **Fogo** | **Gelo** |
|---|---|---|---|
| Ataque | Faísca que pula para 2 alvos | Bola de fogo que explode | Lança que atravessa 2 |
| Marca | Choque: +20% de dano | Queimadura, até 5 acúmulos | 3 marcas congelam (+50% de dano) |
| Q | Descarga: raio do teto | Nova de Brasas: anel | Estacas em linha |
| Dash | Fio elétrico | Chão em chamas | Chão gelado |
| Pureza | Condutor: rápido, dash em 1 s | Coração em Brasa: 10 acúmulos | Inverno Eterno: estilhaços em órbita |
| E (puro) | Esfera Voltaica | Muralha de Fogo | Nevasca |
| Ataque+ (puro) | pula para 5 alvos | explosão maior, chão queima | três lanças |
| R (puro) | Tempestade do Juízo | Meteoro | Zero Absoluto |

## As fusões

Juntar dois elementos troca todos os golpes:

| | **Plasma** (raio + fogo) | **Vapor** (fogo + gelo) | **Tormenta Glacial** (gelo + raio) |
|---|---|---|---|
| Ataque | **Esfera de Plasma**: explode e solta arcos em 2 vizinhos | **Sopro Escaldante**: jato contínuo em cone, curto e largo | **Disco Glacial**: atravessa todos, vai e volta |
| Reação automática | Sobrecarga: explosão em área | Choque Térmico: nuvem que escalda | Supercondução: arcos para os vizinhos |
| R | Feixe de Plasma que segue a mira | Gêiseres Escaldantes | Vórtice Glacial que avança |
| Dash | chamas de plasma ligadas por um fio | trilha de névoa | cristais eletrificados |

A Q de cada elemento, transformada pelo outro:

| Era | Com o outro elemento vira |
|---|---|
| Descarga (raio) | + fogo: **Relâmpago em Brasa**, incendeia e deixa uma poça de plasma |
| | + gelo: **Trovão Congelante**, o chão em volta congela em coroas de cristal |
| Nova de Brasas (fogo) | + raio: **Coroa de Plasma**, o anel de chamas descarrega em raios |
| | + gelo: **Nova Escaldante**, estouro de vapor que deixa névoa |
| Estacas (gelo) | + fogo: **Estacas Ferventes**, meio segundo depois viram colunas de vapor |
| | + raio: **Jaula Elétrica**, cinco cristais prendem a área com raios |

A do primeiro elemento ligado fica na Q, a do segundo na E.

## Os sete magos

Cada combinação é um personagem, com corpo, andar e golpe próprios. O andar é
só visual: a velocidade não muda por causa dele.

![Os sete magos, de frente e de costas](imagens/magos_elementos.png)

| Mago | Aparência | Andar |
|---|---|---|
| **Velho Errante** (sem elemento) | chapelão, barba, corcunda e mochila | manca, com o cajado de bengala |
| **Tempestuoso** (raio) | cabelo espetado e cachecol | corre inclinado, cajado para trás |
| **Piromante** (fogo) | largo, elmo de chifres, cabeça em chamas | pisa forte e levanta brasas |
| **Criomante** (gelo) | coroa de gelo e vestido até o chão | patina de um lado para o outro |
| **Mago de Plasma** | um olho só, reator no peito, trapos | possuído, aos trancos, arrastando os cajados |
| **Mago do Vapor** | gorro, pijama e caldeira nas costas | dormindo; acorda quando ataca |
| **Mago da Tormenta** | chifres de gelo e capa rasgada | voa em cima de um ciclone |

![Andares](imagens/magos_andares.gif)

### O impacto das magias

- **Ataque básico:** o corpo já sai no ponto máximo do golpe, segura um instante
  e toma um coice. Não atrasa o disparo.
- **Q, E e R:** o mago se arma por 0,12 s (0,22 s na R), descarrega e segura a
  pose. São três gestos: cravar o cajado no chão, empurrar ou erguer os braços.
- Na descarga a tela dá um tranco, o corpo acende, pedrinhas pulam e ele finca
  o pé (anda a 35% por um instante; o dash continua livre).
- Trocar de elemento enquanto ele se arma cancela a magia.

![Golpes](imagens/magos_golpes.gif)

Onde mexer: `GESTURES` e `WINDUP` em `element_caster.gd`, `STRIKES` em
`mage_model.gd`, os andares em `mage_gaits.gd` e os corpos em `mage_outfits.gd`.

## Demonstrações (gravadas do jogo)

![Raio](imagens/elemento_raio.gif)
![Fogo](imagens/elemento_fogo.gif)
![Gelo](imagens/elemento_gelo.gif)
![Plasma](imagens/elemento_plasma.gif)
![Vapor](imagens/elemento_vapor.gif)
![Tormenta Glacial](imagens/elemento_tormenta.gif)

## Área das magias

Tudo já está pronto para uma melhoria de área no futuro. Existe **um número só**
(1 = normal, 1,5 = 50% maior) e ele aumenta junto o alcance do dano e o desenho.
A melhoria em si ainda não existe.

- **Para testar:** abra `entities/player/player.tscn` e mude
  **Habilidades > Spell Area** no Inspector.
- **No código, tudo de uma vez:** `player.spell_area = 1.5`.
- **No código, um golpe só:** `player.caster.area_bonus[&"fogo_r"] = 0.3` (30%
  maior). Os nomes são os de `COOLDOWNS` em `systems/elements/elements.gd`, mais
  `&"ataque"` e `&"dash"`. Os dois valores se multiplicam.

O teste automático põe um boneco logo depois do alcance normal de cada golpe: com
1 ele não pode levar dano, com 1,5 tem que levar. Quem criar um golpe novo deve
receber `area` e usar nas duas coisas: no dano e no efeito.

A área não muda a distância do ataque (9 blocos) nem quanto tempo as coisas duram.

## Números do ajuste

Dano por segundo do ataque. "Num alvo" é calculado no papel; "nos 6 bonecos" foi
medido no teste. **Ainda não foi testado em combate**, porque não há inimigos que
nascem sozinhos.

| Build | Num alvo | Com a marca ou a reação | Nos 6 bonecos |
|---|---|---|---|
| Mana pura | 29 | | |
| Raio puro | 48 (e pula para 5) | ~60 | 234 |
| Fogo puro | 47 em área | ~75 queimando | 72 |
| Gelo puro | 40 (mais lanças de perto) | ~60 congelado | 75 |
| Plasma | 38 em área | ~67 | 166 |
| Vapor | 35 em todos no cone | ~64 | 65 (só 1 estava no cone) |
| Tormenta | 38 em todos na linha | ~55, e mais em grupo | 201 |

Quem leva uma reação espera 1,2 s para disparar a sua. Sem isso, num grupo grande
cada golpe viraria uma explosão por inimigo.

Recargas: Q 5 a 8 s, E 6 a 10 s, Suprema 20 a 22 s, fusão 12 a 14 s. Ficam em
`systems/elements/elements.gd`.

## Referências

- Hades: bônus lendário pede vários de um deus, bônus duo pede dois deuses
  ([Prima Games](https://primagames.com/gaming/hades-guide-legendary-heroic-duo-boons)).
  É a base do "puro contra fusão".
- Genshin Impact: marcas que reagem, como sobrecarga e supercondução
  ([Icy Veins](https://icy-veins.com/genshin-impact/elements-and-elemental-reactions)).
- Magicka: elementos que se combinam em outro, como o vapor
  ([StrategyWiki](https://strategywiki.org/wiki/Magicka/Elements)).
- [The Spell Brigade](referencias/the-spell-brigade.md): reações entre elementos.

## O que falta decidir

- Como os nós são desbloqueados numa partida (nível, objetivo ou loja).
- Se a escolha do elemento trava até o fim da partida.
- Mais elementos (terra, sombra, luz) e as fusões deles.

## Os efeitos

As animações foram feitas com o [PixelFX](https://github.com/patch-gg/pixelfx)
(licença MIT, aviso em `art/fx/LICENCA-pixelfx.txt`), nas cores de cada elemento e
no tamanho dos pixels do jogo. O jogo só usa as imagens prontas de `art/fx/`.

Para mudar ou criar uma, edite `tools/pixelfx/recipes.mjs` (cores e tamanhos) ou
`effects.mjs` (os desenhos) e gere de novo:

    git clone https://github.com/patch-gg/pixelfx <pasta>
    node tools/pixelfx/make_sheets.mjs <pasta>

O desenho nunca é esticado, senão os pixels ficariam tortos. Área maior usa a
versão maior do mesmo efeito (`_p`, `_m`, `_g`) e mais cópias.

## Onde fica o código

| Pasta ou arquivo | O que tem |
|---|---|
| `systems/elements/elements.gd` | nomes, textos, cores e recargas |
| `entities/spells/` | os golpes: `fire`, `frost` e `storm` (puros), `plasma`, `steam` e `tempest` (fusões) |
| `entities/player/element_caster.gd` | teclas, recargas, área e qual golpe sai |
| `systems/combat/` | dano, marcas e reações |
| `systems/fx/sheet_fx.gd` | toca as animações no mundo |
| `systems/ui/element_tree.gd` | a árvore |

Testes: `tools/test_elements.gd` (dá para rodar uma parte só, como `plasma`). GIFs:
`tools/elements_gif.gd` e `tools/make_gif.js`.

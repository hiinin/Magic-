# Elementos

Três elementos, três fusões e uma regra: **no máximo dois ao mesmo tempo**.
O que já está no jogo é a escolha (ligar e desligar) com todos os golpes e
efeitos, para testar. Ainda não há XP nem desbloqueio de nós.

![Árvore de elementos](imagens/arvore_elementos.png)

## Como testar

| Tecla | O que faz |
|---|---|
| **Tab** | Abre a árvore (pausa o jogo) |
| **1 / 2 / 3** | Liga e desliga Raio / Fogo / Gelo |
| **Clique** | Ataque |
| **Q / E** | Habilidades |
| **R** | Suprema (1 elemento) ou fusão (2 elementos) |
| **Shift** | Dash, que também muda com o elemento |

Todas as teclas podem ser trocadas em Esc > Configurações > Atalhos. Há seis
bonecos de treino na caverna para ver o dano em área.

## Por que querer 1, e por que querer 2

| | **1 elemento (puro)** | **2 elementos (fusão)** |
|---|---|---|
| Dano | +40% em tudo | normal |
| Cajado | um, maior, com coroa de cristais girando | um em cada mão |
| Ataque | versão melhorada | os dois alternados, mais rápido |
| Teclas | Q, E e **Suprema** | Q de um, E do outro e **fusão** |
| Extra | passiva de Pureza | reação automática entre as marcas |

O puro dá os maiores golpes. A fusão dá mais dano contínuo em área, porque as
reações estouram sozinhas.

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

| Fusão | Reação automática | Habilidade R |
|---|---|---|
| **Plasma** (raio + fogo) | Sobrecarga: explosão em área | Feixe de Plasma que segue a mira |
| **Vapor** (fogo + gelo) | Choque Térmico: nuvem que escalda | Gêiseres Escaldantes |
| **Tormenta Glacial** (gelo + raio) | Supercondução: arcos para os vizinhos | Vórtice que avança |

![O mago em cada elemento](imagens/magos_elementos.png)

Da esquerda para a direita: Raio, Fogo, Gelo, Plasma, Vapor, Tormenta.

## Demonstrações (gravadas do jogo)

![Raio](imagens/elemento_raio.gif)
![Fogo](imagens/elemento_fogo.gif)
![Gelo](imagens/elemento_gelo.gif)
![Fusões](imagens/elemento_fusoes.gif)

## Números do primeiro ajuste

Dano por segundo do ataque num alvo, calculado no papel. **Ainda não foi
testado em combate**, porque não há inimigos que spawnam.

| Build | Ataque | Com a marca |
|---|---|---|
| Mana pura | 29 | |
| Raio puro | 50 (e pula para 5) | ~60 |
| Fogo puro | 47 em área | ~75 queimando |
| Gelo puro | 40 (mais lanças de perto) | ~60 congelado |
| Fusão | ~45 | ~75 a 80 com as reações |

Recargas: Q 5 a 6 s, E 9 a 10 s, Suprema 20 a 22 s, fusão 12 a 14 s. Ficam em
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

## Onde fica o código

`systems/elements/` (dados), `entities/spells/` (golpes),
`entities/player/element_caster.gd` (teclas e recargas), `systems/combat/`
(marcas e reações), `systems/ui/element_tree.gd` (a árvore). Testes:
`tools/test_elements.gd`. GIFs: `tools/elements_gif.gd` e `tools/make_gif.js`.

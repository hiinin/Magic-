# Elementos

Três elementos, três fusões e uma regra: **no máximo dois ao mesmo tempo**.
O que já está no jogo é a escolha, estrela por estrela, com todos os golpes e
efeitos, para testar. Ainda não há XP: acender é de graça.

![Céu dos elementos](imagens/arvore_elementos.png)

## O céu dos elementos

São três céus, um dentro do outro. Clique para entrar; **Esc** ou **Voltar** para sair.

1. **O céu:** as seis constelações em volta da Mana Pura.
2. **Dentro de uma constelação:** a classe no meio e as seis habilidades em volta: ataque, dash,
   marca (na fusão, a reação), Q, E e R. Embaixo fica uma frase sobre a classe.
3. **Dentro de uma habilidade:** quatro caminhos de três estrelas. O painel da direita mostra o
   que cada uma faz e os números de antes e depois.

![Dentro do Fogo](imagens/arvore_constelacao.png)

![Dentro da Q do Fogo](imagens/arvore_habilidade.png)

As regras:

- **Escolher a classe já liga tudo:** o bônus dela e as seis habilidades. As estrelas só melhoram.
- **São 24 estrelas, para usar onde quiser:** encher duas habilidades (são 12 em cada) ou pôr um
  pouco em cada.
- **Harmonia:** cada habilidade com 3 estrelas ou mais, depois da primeira, dá +15% de dano em
  tudo. Por isso melhorar várias rende tanto quanto encher uma.
- **Cada caminho acende em ordem.** As duas primeiras estrelas mudam um número; a terceira muda
  o golpe. Clicar na terceira (ou na segunda) acende junto as de antes.
- **Clique acende, clique de novo apaga**, junto com as seguintes do mesmo caminho. Acender uma
  estrela de um elemento já escolhe a classe dele.
- **Com dois elementos vale a fusão:** as seis habilidades dela, o bônus dela e as marcas dos
  dois elementos. As outras estrelas deles **adormecem**: contam nas 24, mas só voltam a valer
  com um elemento só.
- **Limpar** apaga só o que está na tela: tudo, a constelação ou a habilidade.

| Caminho | 1ª e 2ª estrelas | 3ª estrela |
|---|---|---|
| **Cadência** | ataca, volta ou recarrega mais cedo; na Q, na E e na R, gasta menos mana também | devolve tempo quando você joga do jeito certo |
| **Área** | o golpe fica maior, no desenho e no dano | pega bem mais gente |
| **Dano** | mais dano | um golpe forte em certa hora |
| **Efeito** | chance de repetir de graça: um golpe a mais, um dash sem recarga, a magia outra vez | o golpe vira outro |

## Um elemento ou dois?

Tanto faz para a força: sem estrela nenhuma, as seis classes valem o mesmo. O que muda é onde
cada uma brilha. São números de dano por segundo, medidos por um robô
([como](balanceamento.md#os-elementos-como-os-números-foram-achados)):

| Classe | Bônus de escolher | Um alvo | Grupo de 6 | 20 espalhados | Tempo preso |
|---|---|---|---|---|---|
| **Fogo** | +10% de dano e +10% de área | 126 | 427 | 381 | não prende |
| **Raio** | +10% de cadência e +10% de velocidade | 136 | 375 | 350 | não prende |
| **Gelo** | +10% de dano e −10% de recarga | 115 | 326 | 327 | 57% |
| **Plasma** | +10% de dano e +10% de cadência | 113 | 454 | 432 | não prende |
| **Fogo Verdadeiro** | +10% de área e −10% de recarga | 82 | 372 | 447 | 70% |
| **Tormenta Glacial** | +10% de área e +10% de velocidade | 90 | 449 | 335 | 60% |

- **Com um elemento** são seis habilidades para as 24 estrelas.
- **Com dois**, cada golpe já leva as duas marcas, e elas reagem sozinhas. São oito habilidades
  para as mesmas 24 estrelas: as seis da fusão e as marcas dos dois.
- O bônus da fusão entra no lugar do bônus dos elementos.

## Como testar

| Tecla | O que faz |
|---|---|
| **E**, perto da deusa | Abre esta árvore (pausa o jogo). De novo, fecha tudo. Ali a E não solta a habilidade |
| **Clique** | Ataque (com 2 elementos, é outro) |
| **Q / E** | Habilidades (com 2 elementos, são outras) |
| **R** | Suprema (com 2 elementos, é outra) |
| **Shift** | Dash, que também muda com o elemento |

Todas as teclas podem ser trocadas em Esc > Configurações > Atalhos. Há seis
bonecos de treino na caverna para ver o dano em área.

## A barra de poderes

Fica no canto de baixo, à esquerda, como no seu desenho: a **vida** (vermelha) e a
**mana** (azul) em cima, e embaixo o **retrato do mago** com Q, E e R. O retrato é o
mago de verdade, vivo, e troca junto com o elemento.

- **Vida:** já acompanha a do mago (`health`, no `player.gd`; cheia = 100). Nada fere ele ainda.
- **Mana:** cheia = 100. A Q gasta 20, a E 30 e a R 50: as três seguidas esvaziam a barra.
  - Sem mana suficiente o poder não sai. O ícone fica azulado e a barra mostra em vermelho o que falta.
  - Para recuperar, pare de atacar e de usar poderes por **1 segundo**: ela volta inteira de
    uma vez (0,45 s) e a barra **pisca**. Atacar no meio recomeça a espera; andar e dar dash, não.
  - O ataque básico não gasta mana, só atrasa a volta.
  - Na árvore, o caminho Cadência da Q, da E e da R faz cada uma gastar menos: sem isso, a magia que
    volta mais cedo só secaria a barra. O que devolve recarga devolve mana na mesma medida.
  - Os números ficam em `player.tscn` > **Mana** (Inspector) e em `MANA`, no `constellations.gd`.

Cada poder tem ícone próprio e uma moldura do elemento. **Pronto, ele fica erguido e
colorido; em recarga, desce, fica cinza e mostra os segundos em números de pixel.** Quando
volta, sobe com um clarão.

Embaixo de cada um está a tecla dele, na mesma letra gótica do resto do jogo (Jacquard). Só o
**E** maiúsculo é desenho nosso, porque o da fonte parecia um C. Para mexer nele, mude o desenho
em `tools/fontes/letra_e.mjs` e rode:

    node tools/fontes/letra_e.mjs

![A barra com um poder em recarga](imagens/barra_poderes.png)

![Todos os ícones](imagens/icones_poderes.png)

Os ícones (32x32), as molduras (48x48), os números (9x13), o retrato (56x53) e as barras (200x12) são pixel art, desenhada por `tools/icones/` em
`art/icones/` e mostrada 3 vezes maior. Para mudar um, mexa no desenho dele em
`tools/icones/icones.mjs` (ou `molduras.mjs`) e rode:

    node tools/icones/pintar.mjs fogo_r

Sem nome, refaz todos. Um poder novo precisa de um desenho com o id dele.

O estilo: poucas cores bem vivas por elemento, que vão do creme ao roxo conforme escurecem;
fundo quase preto, contorno escuro, faíscas soltas e cantos cortados. As formas são postas direto
na grade. Reduzir uma pintura grande não serve: vira borrão em blocos.

## As habilidades

O nome em cada coluna é o da terceira estrela daquele caminho. O texto de todas aparece no jogo
e fica em `systems/elements/constellations.gd`.

### Fogo

| | Habilidade | Cadência | Área | Dano | Efeito |
|---|---|---|---|---|---|
| Ataque | **Bola de Fogo** | Pavio Curto | Bola Infernal | Golpe Cheio | Bola que Quica |
| Dash | **Rastro em Chamas** | Fôlego de Fogo | Chegada Explosiva | Pele em Chamas | Cometa |
| Marca | **Queimadura** | Combustão | Contágio | Coração em Brasa | Supernova |
| Q | **Nova de Brasas** | Fornalha Viva | Nova Dupla | Terra em Brasa | Onda de Calor |
| E | **Muralha de Fogo** | Brasa Guardada | Muralha em Cruz | Fogo Branco | Muralha em Marcha |
| R | **Meteoro** | Céu Aberto | Lago de Lava | Impacto Direto | Chuva de Meteoros |

### Raio

| | Habilidade | Cadência | Área | Dano | Efeito |
|---|---|---|---|---|---|
| Ataque | **Faísca Saltadora** | Pulso Acelerado | Corrente sem Fim | Dedo do Céu | Tridente Elétrico |
| Dash | **Salto Relâmpago** | Aterramento | Chegada do Trovão | Fio Vivo | Forma de Raio |
| Marca | **Choque** | Fúria Elétrica | Choque em Cadeia | Alta Tensão | Paralisia |
| Q | **Descarga** | Bateria | Campo Elétrico | Para-raios | Trovoada |
| E | **Esfera Voltaica** | Pilha Eterna | Esferas Gêmeas | Sobretensão | Esfera Guardiã |
| R | **Tempestade do Juízo** | Céu Carregado | Dilúvio de Raios | Juízo Final | Olho da Tempestade |

### Gelo

| | Habilidade | Cadência | Área | Dano | Efeito |
|---|---|---|---|---|---|
| Ataque | **Lança de Gelo** | Mãos Geladas | Lança sem Fim | Lança Estilhaçante | Lança Tripla |
| Dash | **Passo Glacial** | Sopro Frio | Avalanche | Freada de Gelo | Patins de Gelo |
| Marca | **Congelamento** | Era Glacial | Frio que Espalha | Vidro Fino | Caco de Gelo |
| Q | **Estacas Glaciais** | Raiz Gelada | Estacas em Leque | Ponto de Quebra | Jardim de Gelo |
| E | **Nevasca** | Inverno Curto | Frente Fria | Granizo | Olho da Nevasca |
| R | **Zero Absoluto** | Degelo Rápido | Branco Total | Estilhaço Final | Segundo Inverno |

### Plasma (raio + fogo)

| | Habilidade | Cadência | Área | Dano | Efeito |
|---|---|---|---|---|---|
| Ataque | **Esfera de Plasma** | Núcleo Acelerado | Esfera Faminta | Carga Dupla | Esfera Partida |
| Dash | **Rastro de Plasma** | Religar | Fio Duplo | Curto-circuito | Passo Nuclear |
| Reação | **Sobrecarga** | Faísca Solta | Reação em Cadeia | Massa Crítica | Poça Instável |
| Q | **Relâmpago em Brasa** | Brasa Ligada | Três Relâmpagos | Poça Fervente | Queda de Tensão |
| E | **Coroa de Plasma** | Ciclo Quente | Coroa Dupla | Borda Viva | Coroa Solar |
| R | **Feixe de Plasma** | Usina | Feixe Solar | Ponto Crítico | Tesoura de Plasma |

### Fogo Verdadeiro (fogo + gelo)

| | Habilidade | Cadência | Área | Dano | Efeito |
|---|---|---|---|---|---|
| Ataque | **Chama Verdadeira** | Chama Inquieta | Sopro Longo | Chama Funda | Jato Duplo |
| Dash | **Rastro Verdadeiro** | Cinza e Neve | Estátua Ardente | Pegadas Eternas | Vento Quente |
| Reação | **Queima Gelada** | Fogo sem Descanso | Contágio Verdadeiro | Gelo Explosivo | Gelo que Não Derrete |
| Q | **Nova Verdadeira** | Brasa e Geada | Nova Gêmea | Anel Faminto | Sopro Verdadeiro |
| E | **Estacas em Chamas** | Lenha Fria | Bosque em Chamas | Estouro Roxo | Brotar Súbito |
| R | **Pira Verdadeira** | Pira Faminta | Três Piras | Coração da Pira | Pira Perpétua |

### Tormenta Glacial (gelo + raio)

| | Habilidade | Cadência | Área | Dano | Efeito |
|---|---|---|---|---|---|
| Ataque | **Disco Glacial** | Mão Certeira | Disco Crescente | Disco Serra | Discos Gêmeos |
| Dash | **Rastro da Tormenta** | Vento de Cauda | Teia Elétrica | Cristal Vivo | Crista da Onda |
| Reação | **Supercondução** | Corrente Fria | Rede de Arcos | Céu Partido | Nó de Gelo |
| Q | **Jaula Elétrica** | Fechadura Viva | Duas Jaulas | Cristal Condutor | Armadilha Rápida |
| E | **Trovão Congelante** | Trovão Adiantado | Trovões em Fila | Raio Cativo | Chão de Cristal |
| R | **Vórtice Glacial** | Tempo Fechado | Olho do Furacão | Centro da Tormenta | Vórtices Gêmeos |

### O que é sólido aponta para o golpe

Estaca, lança, cristal: tudo que é sólido nasce **em diagonal, com a ponta na direção em que a
magia vai**, nunca em pé. Em pé parecia enfeite; apontado, parece que fere. O disco da
Tormenta não tem ponta: voa deitado.

- Nas **linhas** (Estacas Glaciais, Estacas em Leque), todas seguem a mira.
- Nos **anéis** (Nova Verdadeira, Freada de Gelo, Zero Absoluto), saem do centro para fora.
- Nas que **prendem** (Queima Gelada, Jaula Elétrica), as pontas viram para dentro.

No código é `SheetFx.stakes(...)`, com a direção de cada ponta. As folhas são as `*_estaca*`.

## As marcas e as reações

| Marca | O que faz |
|---|---|
| **Queimadura** (fogo) | fere a cada meio segundo; junta até 5 |
| **Choque** (raio) | quem está com ele toma 20% mais dano de tudo |
| **Frio** (gelo) | 3 marcas congelam por 2 segundos; congelado, toma 40% mais dano |

| Reação | Quando | O que faz |
|---|---|---|
| **Sobrecarga** (Plasma) | raio em quem queima, ou fogo em quem está em choque | explode em área |
| **Queima Gelada** (Fogo Verdadeiro) | fogo em quem está frio, ou gelo em quem queima | prende e queima junto |
| **Supercondução** (Tormenta) | raio em quem está frio, ou gelo em quem está em choque | solta arcos nos vizinhos |

O mesmo inimigo espera 1,2 s para reagir de novo. Sem isso, num grupo grande cada golpe viraria
uma explosão por inimigo. No Fogo Verdadeiro a espera é de 2,4 s.

### Fogo Verdadeiro

É a fusão que era o Vapor (no código ela ainda se chama `vapor`). Ela é **roxa**: beirada
azul-escura, corpo violeta e miolo rosa-claro. A chama não esfria em fumaça, esfria em gelo,
e os cristais dela são roxos também.

Quem entra em Queima Gelada fica 1,6 s **preso no gelo e queimando ao mesmo tempo**. Só pode
acender de novo depois de 2,4 s, senão nunca mais se mexeria.

## Os sete magos

Cada combinação é um personagem, com corpo, andar e golpe próprios. O andar é
só visual: a velocidade não muda por causa dele.

![Os sete magos, de frente e de costas](imagens/magos_elementos.png)

| Mago | Aparência | Andar | O que deixa para trás |
|---|---|---|---|
| **Velho Errante** (sem elemento) | chapelão de ponta caída, barba até o cinto, manto azul de barra dourada, mochila e lanterna | manca, com o cajado de bengala | pegadas de barro (a do pé ruim, arrastada) e o furo da bengala |
| **Tempestuoso** (raio) | cabelo amarelo em pétalas, jaqueta roxa com um raio no peito, calça bufante | corre inclinado, cajado para trás | o mesmo fio elétrico do dash, bem fraco |
| **Piromante** (fogo) | largo, elmo de chifres, cabeça em chamas, barba de ouro e um **rabo** que termina em fogo | pisa forte e balança o rabo | pegadas em chamas, que esfriam até virar queimado |
| **Criomante** (gelo) | coroa de gelo, cabelo branco, mangas largas e um vestido que arrasta uma cauda | **não anda: esquia**, deitando de leve para um lado e para o outro, com o cajado de bastão | uma fita de gelo que faz curvas leves e derrete aos poucos, e um pouco de neve em cada curva |
| **Mago de Plasma** | capuz torto metade roxo, metade vermelho, um olho só, reator no peito e anéis de ouro | possuído, aos trancos, arrastando os cajados | um pé queima, o outro deixa um fio elétrico fraco |
| **Mago do Fogo Verdadeiro** | todo roxo: uma labareda violeta no lugar da cabeça e dois cajados acesos | em procissão | pegadas de fogo roxo |
| **Mago da Tormenta** | chapéu azul, chifres de gelo e asas de dragão | voa em cima de um ciclone | uma lufada com neve e um fio elétrico fraco |

Os rastros são só enfeite: não ferem ninguém.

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

Onde mexer: `GESTURES` e `WINDUP` em `element_caster.gd`, `STRIKES` em `mage_model.gd`, os
andares em `mage_gaits.gd`, os rastros em `mage_tracks.gd` e os corpos em
`entities/player/outfits/`, um arquivo por mago.

### A telinha

Nas duas árvores o mago aparece de corpo inteiro numa telinha: ele em cima de um **pedestal do
elemento dele**, com um círculo mágico de sete pontas atrás. No retrato da barra é a mesma
cena, só com o busto. Ele balança devagar, de frente, em vez de ficar rodando.

![Os sete magos na telinha](imagens/magos_telinha.png)

De perto as proporções são outras (`tall`, no `mage_model.gd`): pernas mais longas, cabeça
menor. O pedestal fica em `mage_dais.gd` e a câmera, em `mage_view.gd`.

## Demonstrações (gravadas do jogo)

![Raio](imagens/elemento_raio.gif)
![Fogo](imagens/elemento_fogo.gif)
![Gelo](imagens/elemento_gelo.gif)
![Plasma](imagens/elemento_plasma.gif)
![Fogo Verdadeiro](imagens/elemento_vapor.gif)
![Tormenta Glacial](imagens/elemento_tormenta.gif)

## Área das magias

O que aumenta a área aumenta junto o alcance do dano **e** o desenho:

- **Na árvore:** o caminho Área de cada habilidade e o bônus do Fogo, do Fogo Verdadeiro e da
  Tormenta.
- **Para testar tudo maior de uma vez:** abra `entities/player/player.tscn` e mude
  **Habilidades > Spell Area** no Inspector (1 = normal, 1,5 = 50% maior).
- **No código:** o golpe pega o tamanho dele em `caster.area_of(&"q")`.

O teste automático põe um boneco logo depois do alcance normal de cada golpe: sem estrela ele
não pode levar dano; com o caminho Área, tem que levar. Quem criar um golpe novo deve receber
`area` e usar nas duas coisas: no dano e no efeito.

A área não muda a distância do ataque (9 blocos) nem quanto tempo as coisas duram. A única exceção é o
rastro do dash: maior, ele também dura mais.

## Onde mudar os números

Dano, recarga, tamanho, mana, bônus e o que cada estrela dá ficam todos em
`systems/elements/constellations.gd`. Os golpes e a tela leem dali: mudou lá, mudou nos dois.
Como eles foram achados, e como medir de novo, está em
[balanceamento.md](balanceamento.md#os-elementos-como-os-números-foram-achados).

## Referências

- Hades: bônus lendário pede vários de um deus, bônus duo pede dois deuses
  ([Prima Games](https://primagames.com/gaming/hades-guide-legendary-heroic-duo-boons)).
  É a base do "puro contra fusão".
- Genshin Impact: marcas que reagem, como sobrecarga e supercondução
  ([Icy Veins](https://icy-veins.com/genshin-impact/elements-and-elemental-reactions)).
- Magicka: elementos que se combinam em outro, como o vapor
  ([StrategyWiki](https://strategywiki.org/wiki/Magicka/Elements)).
- [The Spell Brigade](referencias/the-spell-brigade.md): reações entre elementos.

Para a árvore de agora (dezembro de 2026):

| Jogo | O que ele faz | O que veio para cá |
|---|---|---|
| Last Epoch ([Maxroll](https://maxroll.gg/last-epoch/resources/passives-and-skills), [fórum](https://forum.lastepoch.com/t/discussion-fireball-design/23566)) | cada magia tem a sua árvore, que muda como ela se comporta | entrar na habilidade e melhorar só ela |
| Skyrim ([Segmentnext](https://segmentnext.com/skyrim/mechanics/skill-tree)) | as habilidades são constelações, e você entra numa por vez | os três céus, um dentro do outro |
| Diablo 4 ([Kami Labs](https://kami-labs.fr/en/diablo-4/diablo-4-skill-tree-lord-of-hatred/)) | cada habilidade recebe até 12 pontos | 12 estrelas por habilidade |
| Warframe ([wiki](https://wiki.warframe.com/w/Warframes_Comparison/Power_Mods_and_Abilities)) | força, duração, alcance e eficiência servem para qualquer poder | os quatro caminhos, iguais em todas |
| Wizard of Legend ([wiki](https://wizardoflegend.gamepedia.com/Arcana?oldid=4745)) | cada elemento tem ataque básico, dash, habilidade e assinatura próprios | a classe já vem com as seis habilidades |
| Hades 2 ([Maxroll](https://maxroll.gg/hades-2/guides/hades-2-boons-and-gods-guide)) | bônus duo pede bênçãos dos dois deuses | a fusão pede os dois elementos |

## O que falta decidir

- Como as estrelas são desbloqueadas numa partida (nível, objetivo ou loja).
- Se a escolha do elemento trava até o fim da partida.
- Mais elementos (terra, sombra, luz) e as fusões deles.

## Os efeitos

As animações foram feitas com o [PixelFX](https://github.com/patch-gg/pixelfx)
(licença MIT, aviso em `art/fx/LICENCA-pixelfx.txt`), nas cores de cada elemento e
no tamanho dos pixels do jogo. O jogo só usa as imagens prontas de `art/fx/`.

Para mudar ou criar uma, edite `tools/pixelfx/recipes.mjs` (cores e tamanhos) ou
os desenhos (`effects.mjs`, `gelo.mjs` e `fogo_verdadeiro.mjs`) e gere de novo:

    git clone https://github.com/patch-gg/pixelfx <pasta>
    node tools/pixelfx/make_sheets.mjs <pasta>

O desenho nunca é esticado, senão os pixels ficariam tortos. Área maior usa a
versão maior do mesmo efeito (`_p`, `_m`, `_g`) e mais cópias.

## Onde fica o código

| Pasta ou arquivo | O que tem |
|---|---|
| `systems/elements/elements.gd` | nomes, cores e quem se junta com quem |
| `systems/elements/constellations.gd` | as habilidades, as estrelas e todos os números |
| `systems/elements/element_sky.gd` | o que o jogador acendeu e as regras de acender |
| `entities/spells/` | os golpes: `fire`, `frost` e `storm` (elementos), `plasma`, `true_fire` e `tempest` (fusões) |
| `entities/player/element_caster.gd` | teclas, recargas, mana e qual golpe sai |
| `systems/combat/` | dano, marcas e reações |
| `systems/fx/sheet_fx.gd` | toca as animações no mundo |
| `systems/ui/element_tree.gd` | a tela: cliques, textos e o painel |
| `systems/ui/sky_chart.gd` e `star_sky.gd` | onde fica cada estrela, e o desenho do céu |

Testes: `tools/test_elements.gd` (dá para rodar uma parte só, como `plasma`, `ceu` ou
`pontas_fogo`). A força de cada estrela se mede com `tools/balance_elements.gd`. GIFs:
`tools/elements_gif.gd` e `tools/make_gif.js`. O dano de cada habilidade cheia nos bonecos do
treino está em [teste_builds.md](teste_builds.md) (`tools/test_builds.gd`).

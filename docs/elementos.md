# Elementos

Três elementos, três fusões e uma regra: **no máximo dois ao mesmo tempo**.
O que já está no jogo é a escolha, estrela por estrela, com todos os golpes e
efeitos, para testar. Ainda não há XP: acender é de graça.

![Céu dos elementos](imagens/arvore_elementos.png)

## O céu dos elementos

A árvore é um céu com 81 estrelas. No centro está a Mana Pura, e dela saem três
constelações (Fogo, Raio e Gelo, 17 estrelas cada). Entre cada duas fica a da fusão
(10 estrelas).

- **A primeira estrela troca sempre o ataque e o dash, juntos.** Vale para os três
  elementos e para as três fusões.
- **Clique acende uma estrela só.** Ela precisa estar presa a uma que já esteja acesa.
- **Estrela dupla:** duas estrelas dentro do mesmo anel são duas melhorias do mesmo golpe.
  Só uma fica acesa; clicar na outra troca, sem perder o que vem depois. São 18 duplas.
- **Clique de novo apaga.** Só vai junto o que ficou solto do centro; o painel avisa quantas.
- **O que está apagado não funciona:** sem a estrela da Queimadura o fogo fere, mas não
  queima; sem a da Q, a tecla não faz nada.
- **Limpar**, ou clicar na estrela do centro, apaga tudo.

| Seção | Estrelas | Quando vale |
|---|---|---|
| **Base** | Ataque e dash, Marca, Q, melhoria do dash | com 1 ou 2 elementos |
| **Puro** | Pureza, E, Ataque+, Suprema R | só com 1 elemento |
| **Ascensão** | quatro duplas (Q, E, Ataque, R) e o Ápice | só com 1 elemento |
| **Fusão** | ataque e dash, reação, duas Q, R, duas duplas e o Ápice | com as marcas dos dois acesas |

O máximo aceso é 13 estrelas com um elemento e 16 com dois (8 das bases e 8 da fusão).

Ao acender um segundo elemento, as estrelas puras **adormecem**: continuam escolhidas,
sem efeito, e voltam sozinhas se você ficar com um elemento só.

Com dois elementos e sem o ataque da fusão, os dois ataques se revezam. Sem a Q
transformada, cada elemento usa a Q dele (a do primeiro na Q, a do segundo na E).

## Como testar

| Tecla | O que faz |
|---|---|
| **E**, perto da deusa | Abre esta árvore (pausa o jogo). De novo, fecha. Ali a E não solta a habilidade |
| **Clique** | Ataque (com 2 elementos, é outro) |
| **Q / E** | Habilidades (com 2 elementos, são outras) |
| **R** | Suprema (1 elemento) ou fusão (2 elementos) |
| **Shift** | Dash, que também muda com o elemento |

Todas as teclas podem ser trocadas em Esc > Configurações > Atalhos. Há seis
bonecos de treino na caverna para ver o dano em área.

## Por que querer 1, e por que querer 2

| | **1 elemento (puro)** | **2 elementos (fusão)** |
|---|---|---|
| Dano | +40% em tudo (estrela da Pureza) | normal |
| Cajado | um, maior, com coroa de cristais girando | um em cada mão |
| Ataque | versão melhorada | **outro golpe**, com os dois cajados juntos |
| Teclas | Q, E e **Suprema** | a Q de cada elemento, **transformada pelo outro**, e a **fusão** |
| Extra | passiva de Pureza e a **Ascensão** | reação automática entre as marcas |

O puro dá os maiores golpes. A fusão dá mais dano contínuo em área, porque as
reações estouram sozinhas.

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
  - Os números ficam em `player.tscn` > **Mana** (Inspector) e em `MANA`, no `element_caster.gd`.

Cada poder tem ícone próprio e uma moldura do elemento. **Pronto, ele fica erguido e
colorido; em recarga, desce, fica cinza e mostra os segundos em números de pixel.** Quando
volta, sobe com um clarão.

Embaixo de cada um está a tecla dele, desenhada como tecla de verdade. As teclas têm letra
própria, reta: na letra gótica do resto do jogo o E parece um C. Vale também para os avisos
do mapa, a lista de atalhos e as árvores.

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

## Os três elementos

| | **Raio** | **Fogo** | **Gelo** |
|---|---|---|---|
| Ataque | Faísca que pula para 2 alvos | Bola de fogo que explode | Lança que atravessa 2 |
| Marca | Choque: +20% de dano | Queimadura, até 5 acúmulos | 3 marcas congelam (+50% de dano) |
| Dash (com o ataque) | Fio elétrico | Chão em chamas | Chão gelado |
| Q | Descarga: raio do teto | Nova de Brasas: anel | Estacas em linha |
| Melhoria do dash | **Chegada do Trovão**: um raio cai onde ele termina | **Chegada Explosiva**: o lugar onde ele termina explode | **Freada de Gelo**: onde ele termina saltam estacas para todos os lados, que congelam |
| Pureza | Condutor: rápido, dash em 1 s | Coração em Brasa: 10 acúmulos | Inverno Eterno: estilhaços em órbita |
| E (puro) | Esfera Voltaica | Muralha de Fogo | Nevasca |
| Ataque+ (puro) | pula para 5 alvos | explosão maior, chão queima | três lanças |
| R (puro) | Tempestade do Juízo | Meteoro | Zero Absoluto |

### A Ascensão

Cada golpe tem duas melhorias e você escolhe uma.

| Golpe | **Raio** | **Fogo** | **Gelo** |
|---|---|---|---|
| Q | **Trovoada**: mais dois raios nos alvos perto | **Nova Dupla**: um segundo anel, maior | **Estacas em Leque**: três fileiras |
| *ou* | **Campo Elétrico**: o chão fica ligado 3 s | **Terra em Brasa**: o chão queima 3 s | **Jardim de Gelo**: ficam de pé 2,5 s e estouram |
| E | **Esferas Gêmeas**: saem duas, em V | **Muralha em Cruz**: uma segunda parede | **Olho da Nevasca**: no fim ela se fecha, fere e congela |
| *ou* | **Esfera Guardiã**: gira em volta de você por 6 s | **Muralha em Marcha**: mais duas à frente | **Granizo**: pedras de gelo caem dentro dela |
| Ataque+ | **Dedo do Céu**: a cada 4 ataques cai um raio do céu | **Contágio**: quem queima passa o fogo ao vizinho | **Lança Estilhaçante**: cada acerto solta lascas em volta |
| *ou* | **Tridente Elétrico**: mais dois raios para os lados | **Bola que Quica**: explode de novo adiante | **Lança sem Fim**: atravessa todos, 50% mais longe |
| R | **Olho da Tempestade**: anda com você, +1,5 s | **Chuva de Meteoros**: mais cinco, menores | **Coroa de Estilhaços**: seis em volta do mago |
| *ou* | **Juízo Final**: acaba num raio gigante | **Lago de Lava**: a cratera ferve por 6 s | **Segundo Inverno**: congela e quebra outra vez |
| Ápice | **Fúria Elétrica**: golpe em quem está em choque adianta as recargas | **Supernova**: queimadura no máximo explode | **Era Glacial**: 2 marcas congelam; congelado toma o dobro |

### O que é sólido aponta para o golpe

Estaca, lança, cristal: tudo que é sólido nasce **em diagonal, com a ponta na direção em que a
magia vai**, nunca em pé. Em pé parecia enfeite; apontado, parece que fere. O disco da
Tormenta não tem ponta: voa deitado.

- Nas **linhas** (Estacas, Estacas em Leque), todas seguem a mira.
- Nos **anéis** (Nova Verdadeira, Freada de Gelo, Zero Absoluto), saem do centro para fora.
- Nas que **prendem** (Queima Gelada, Jaula Elétrica), as pontas viram para dentro.

No código é `SheetFx.stakes(...)`, com a direção de cada ponta. As folhas são as `*_estaca*`.

## As fusões

Juntar dois elementos troca todos os golpes:

| | **Plasma** (raio + fogo) | **Fogo Verdadeiro** (fogo + gelo) | **Tormenta Glacial** (gelo + raio) |
|---|---|---|---|
| Ataque | **Esfera de Plasma**: explode e solta arcos em 2 vizinhos | **Chama Verdadeira**: jato em cone de fogo roxo, que queima e congela | **Disco Glacial**: atravessa todos, vai e volta |
| Reação automática | Sobrecarga: explosão em área | **Queima Gelada**: congela e queima junto | Supercondução: arcos para os vizinhos |
| R | Feixe de Plasma que segue a mira | Pira Verdadeira: prende, queima e estilhaça | Vórtice Glacial que avança |
| Dash (com o ataque) | chamas de plasma ligadas por um fio | chamas roxas que queimam e esfriam | cristais eletrificados |
| Dupla 1 | **Reação em Cadeia**: salta para mais 4 | **Gelo que Não Derrete**: +1,5 s preso | **Discos Gêmeos**: dois por ataque, 70% cada |
| *ou* | **Poça Instável**: a Sobrecarga deixa uma poça | **Contágio Verdadeiro**: passa para 2 vizinhos | **Disco Serra**: para na ponta e fica cortando |
| Dupla 2 | **Feixe Solar**: 40% mais largo, +1 s | **Três Piras**: uma menor de cada lado | **Vórtices Gêmeos**: dois, em V |
| *ou* | **Tesoura de Plasma**: dois feixes em V, 65% cada | **Pira Perpétua**: queima por 4 s e deixa o chão aceso | **Olho do Furacão**: parado na mira, 40% maior, +1,5 s |
| Ápice | **Reator Aberto**: toda habilidade explode em volta de você | **Gelo Explosivo**: quando a chama acaba, o gelo explode | **Céu Partido**: cada Supercondução derruba um raio |

As melhorias de dash dos dois elementos continuam valendo na fusão. Todo poder de dash sai
**onde o dash termina**; no caminho fica só o rastro.

### Fogo Verdadeiro

É a fusão que era o Vapor (no código ela ainda se chama `vapor`). Ela é **roxa**: beirada
azul-escura, corpo violeta e miolo rosa-claro. A chama não esfria em fumaça, esfria em gelo,
e os cristais dela são roxos também.

Fogo em quem está frio, ou gelo em quem queima, acende o Fogo Verdadeiro: por 1,6 s o alvo
fica **preso no gelo e queimando ao mesmo tempo**, com a queimadura 3 vezes mais forte.
O mesmo alvo só pode acender de novo depois de 2,4 s, senão ele nunca mais se mexeria.

A Q de cada elemento, transformada pelo outro:

| Era | Com o outro elemento vira |
|---|---|
| Descarga (raio) | + fogo: **Relâmpago em Brasa**, incendeia e deixa uma poça de plasma |
| | + gelo: **Trovão Congelante**, o chão em volta congela em coroas de cristal |
| Nova de Brasas (fogo) | + raio: **Coroa de Plasma**, o anel de chamas descarrega em raios |
| | + gelo: **Nova Verdadeira**, o anel congela e queima todos e deixa o chão aceso |
| Estacas (gelo) | + fogo: **Estacas em Chamas**, brotam já queimando e estouram no fim |
| | + raio: **Jaula Elétrica**, cinco cristais prendem a área com raios |

A do primeiro elemento ligado fica na Q, a do segundo na E.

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
| Fogo Verdadeiro | 35 em todos no cone | 73 (medido) | 72 (só 1 estava no cone) |
| Tormenta | 38 em todos na linha | ~55, e mais em grupo | 201 |

Quem leva uma reação espera 1,2 s para disparar a sua. Sem isso, num grupo grande
cada golpe viraria uma explosão por inimigo. No Fogo Verdadeiro a espera é de 2,4 s.

Esses números são com a base, o puro e a fusão acesos, **sem a Ascensão nem as pontas**.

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

Para a reforma da árvore (dezembro de 2026):

| Jogo | O que ele faz | O que veio para cá |
|---|---|---|
| Diablo 4 ([GamingBolt](https://gamingbolt.com/diablo-4-guide-sorcerer-skill-tree), [Fextralife](https://diablo4.wiki.fextralife.com/Sorceress+Talents)) | cada habilidade tem uma melhoria e depois duas alternativas | as estrelas duplas |
| Wizard of Legend ([wiki](https://wizardoflegend.gamepedia.com/Arcana?oldid=4745)) | cada elemento tem ataque básico, dash, habilidade e assinatura próprios | ataque e dash na primeira estrela |
| Grim Dawn ([Devotion](https://www.grimdawn.com/guide/character/devotion)) | constelações: quanto mais longe do centro, mais forte | o Ápice no fim de cada uma, também nas fusões |
| Hades 2 ([Maxroll](https://maxroll.gg/hades-2/guides/hades-2-boons-and-gods-guide)) | bônus duo pede bênçãos dos dois deuses | a fusão pede as duas marcas |
| Diablo 2 ([Maxroll](https://maxroll.gg/d2/resources/sorceress-overview)) | três árvores, cada magia presa às anteriores | a melhoria fica presa ao golpe que ela muda |
| Last Epoch ([fórum](https://forum.lastepoch.com/t/discussion-fireball-design/23566)) | uma árvore inteira para cada magia, que muda como ela se comporta | melhorias que mudam o golpe, não só o número |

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
| `systems/elements/elements.gd` | nomes, textos, cores e recargas |
| `systems/elements/element_sky.gd` | as estrelas: quem se prende a quem, o que acende e o que apaga |
| `entities/spells/` | os golpes: `fire`, `frost` e `storm` (puros), `plasma`, `true_fire` e `tempest` (fusões) |
| `entities/player/element_caster.gd` | teclas, recargas, área e qual golpe sai |
| `systems/combat/` | dano, marcas e reações |
| `systems/fx/sheet_fx.gd` | toca as animações no mundo |
| `systems/ui/element_tree.gd` | a tela do céu (posição das estrelas em `CHARTS`) |
| `systems/ui/key_font.gd` | a letra e o desenho das teclas |

Testes: `tools/test_elements.gd` (dá para rodar uma parte só, como `plasma` ou `estrelas`). GIFs:
`tools/elements_gif.gd` e `tools/make_gif.js`.

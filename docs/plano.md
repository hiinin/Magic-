# Plano para seguir

Montado a partir da ligação de 25/12/2026. Ainda é rascunho: as decisões em aberto estão no fim.

## O que você já decidiu

- **Não tem tela de início.** O jogador já cai no **lobby**, que é o mapa de agora ([lobby.md](lobby.md)), com os bonecos de treino.
- **No lobby vão ficar:** a loja (ou árvore), o lugar de chamar um amigo, onde upar as coisas, o Grimório e as conquistas. **Conquista libera item.**
- **A partida começa num portal no lobby.** O mago cai no primeiro mapa com o ataque básico que já existe.
- **Cada mapa tem um timer** (você falou em 10 minutos). No zero, o portal para o próximo mapa abre e começa um segundo timer: quanto mais tempo você fica, mais bicho forte vem. Ficar ou sair é escolha do jogador.
- **Vários mapas e depois um chefe**, como no Megabonk e no Spelunky. Mas sem planejar todos agora: **faz o primeiro mapa, depois o segundo, depois o terceiro, e só então pensa no chefe.**
- **Primeiro mapa: caverna.**
- **Depois do zero: [Caçador de Almas](ideias/1-cacador-de-almas.md).** Primeiro a base comum, as almas e o altar. As cavernas ficam para depois.
- **Primeiro o jogo em si, depois o sistema de elementos.** As armas e os elementos precisam de contra quem usar.

## Etapas

Cada etapa deixa o jogo jogável. Nenhuma estação do lobby fica sem ter o que fazer.

1. **Portal e primeiro mapa.** Um portal no lobby leva para uma caverna simples e volta quando o mago morre.
2. **Vida do mago e o primeiro inimigo.** O mago ganha vida, toma dano e morre. Entram os dois inimigos mais simples: morcego e slime. Aqui o dash invulnerável ganha função.
3. **O loop da partida.** Ondas que vão aumentando, XP caindo no chão, subir de nível e escolher 1 de 3 melhorias.
4. **Timer e tempo extra.** O timer do mapa, o portal abrindo no zero e os bichos fortes depois dele. A pesquisa das ideias está em [LEIA-PRIMEIRO.md](LEIA-PRIMEIRO.md).
5. **Salvar o progresso.** Moedas e o que foi liberado ficam salvos entre partidas. Tudo do lobby depende disso.
6. **Estações do lobby, uma por vez:** loja ou árvore primeiro, depois Grimório, depois conquistas que liberam itens.
7. **Elementos e armas.** Entram como opções nas escolhas de nível e nos itens.
8. **Mapas 2 e 3, depois o chefe.**
9. **Chamar um amigo (co-op) por último.** É a parte mais pesada e mexe em tudo.

## Inimigos da caverna (ideias)

| Inimigo | Como age |
|---|---|
| Morcego | Voa rápido em zigue-zague, pouca vida |
| Slime | Lento e resistente; ao morrer, se divide em dois menores |
| Esqueleto | Persegue e bate de perto |
| Cogumelo | Fica parado soltando esporos em área |
| Larva | Surge em grupo e corre em linha reta |

- **Elite:** o mesmo modelo, maior e de outra cor.
- **Mini-chefes e chefão:** ver os modelos no fim deste arquivo.

## Como começa uma partida

1. O mago entra pelo portal do lobby.
2. Cai na caverna com o cajado básico, e o timer começa.
3. Os inimigos surgem nas bordas da tela, cada vez mais.
4. Eles soltam XP, o mago sobe de nível e escolhe melhorias.
5. No zero, abre o portal para o próximo mapa e começa o tempo extra.

## Decisões em aberto

- **História:** você gostou da mistura da mina com "até o amanhecer". Ver [historias-e-configuracao.md](historias-e-configuracao.md).
- **Timer:** 10 minutos (o que você falou) ou 8 (o que a pesquisa usou).
- **Loja ou árvore com reembolso.** A pesquisa recomenda a árvore.
- **Cores da sua árvore de elementos** e se o Ácido fica no jogo.

## Como os inimigos e os poderes vão parecer

Rascunho do visual, feito com os modelos do jogo (ainda sem comportamento).

![Inimigos da caverna](imagens/inimigos.png)

![O que o inimigo solta](imagens/poderes.png)

- **Forte** é o mesmo inimigo, maior e puxado para o vermelho. Os 5 comuns viram 10 sem modelo novo.

### Inimigos básicos em pixel art (fantasia sombria)

Direção que você pediu: nada de cartoon, inimigo tem que ser medonho.

- slime sem olhos: lodo podre, bocarra de presas e ossos de quem ele engoliu;
- esqueleto endemoniado: chifres, sobrancelha cravada, brasa no fundo da órbita,
  garras e cutelo serrilhado;
- morcego esfolado: asas rasgadas, costelas e presas;
- cogumelo de cadáver: sem olhos, o talo aberto numa boca cheia de dentes;
- cores apagadas, silhueta pontuda, lasca de cristal lilás como marca do magic!;
- forte = o mesmo bicho maior e cor de sangue.

![Normal e forte](imagens/basicos_pixel.png)

![Ao lado do mago](imagens/basicos_no_jogo.png)

Os arquivos estão em `art/enemies/` e saem de `node tools/draw_sprites.js`.
Ainda não spawnam no jogo e não têm animação nem poderes. O mago continua 3D.

### Os mesmos inimigos em 3D (clima de Silent Hill)

Como o mago é 3D, os quatro também foram modelados em 3D
(`entities/enemies/dark_models.gd`). A referência é o terror de Silent Hill:
ferrugem, sangue seco, ataduras, couro costurado e rosto escondido, com
desenhos nossos (nenhum monstro de lá foi copiado).

- esqueleto carrasco: chapa de ferro pregada sobre os olhos, correntes, avental
  de couro e uma lâmina pesada demais, arrastada pelo chão (deixa risco e solta
  faísca). Já tem o passo animado;
- massa de carne (o slime): sem olhos, costurada, com pregos e um braço saindo;
- morcego cego: cabeça enfaixada, asas remendadas, corrente na perna;
- cogumelo amarrado: um corpo preso em camisa de força, tomado pelo fungo.

![Esqueleto arrastando a lâmina](imagens/esqueleto_arrastando.gif)

![Em 3D no jogo](imagens/basicos_3d_no_jogo.png)

![Cada um de perto](imagens/basicos_3d.png)

As fotos e o GIF saem do jogo rodando, mas eles ainda não spawnam. Refazer:
`godot --path . --script res://tools/dark_3d_sheet.gd`, e para o GIF
`tools/drag_gif.gd` seguido de `node tools/make_gif.js`.

### Mini-chefes e último chefão

Tamanho que você pediu: **mini-chefe com pelo menos 3 vezes o mago** e **último chefão com 5 a 6 vezes**. Por enquanto são só modelos, para ver. O clima é o dos monstros do Tibia, com desenho próprio.

![Mini-chefes](imagens/minichefes.png)

![Último chefão](imagens/chefoes.png)

- **Na tela:** o dragão (6 vezes) ocupa quase a altura toda. Na luta final a câmera vai precisar se afastar um pouco.
- **Modelos:** `entities/enemies/boss_models.gd`.

### Regras dos poderes (proposta)

| Regra | Valor para começar |
|---|---|
| Cristal de XP | Todo inimigo solta: comum 1, forte 5, mini-chefe 25 |
| Poder | Chance pequena em cada morte, perto de 1 a cada 30 a 45 s |
| Depois de cair um poder | A chance volta a zero e sobe aos poucos (o Megabonk faz assim) |
| Mini-chefe | Sempre solta 1 poder |
| Depois do timer | Fantasma não solta poder (o Megabonk faz assim) |

Os modelos estão em `entities/enemies/mob_models.gd` e `entities/pickups/pickup_models.gd`. Para gerar as fotos de novo: `godot --path . --script res://tools/concept_sheet.gd`.

## Elementos

Raio, Fogo e Gelo, com as fusões Plasma, Fogo Verdadeiro e Tormenta Glacial. No máximo
dois ao mesmo tempo. Escolher a classe já dá um bônus e as seis habilidades dela (ataque, dash,
marca, Q, E e R); as 24 estrelas vão para onde o jogador quiser, numa habilidade só ou um pouco
em cada. A árvore, as teclas e as fusões estão em [elementos.md](elementos.md); como os números
foram achados está em [balanceamento.md](balanceamento.md).

## Árvore básica

A fonte no meio do lobby abre a árvore básica, que na tela se chama "Árvore de passivas"
(vida e mana, movimento, tiro e destino). Os nós, o que já funciona e o que espera vida, almas e
caça-níquel estão em [arvore-basica.md](arvore-basica.md).

## Ferramentas para fazer modelos 3D

Hoje os modelos são montados por código no próprio Godot e a câmera do jogo já os pixeliza: não precisa instalar nada. Se quiser modelos mais detalhados ou com animação feita à mão:

| Ferramenta | Para que serve | Link |
|---|---|---|
| Blender + conector oficial | Modelar e animar em 3D, comigo controlando o Blender | [tutorial](https://claude.com/resources/tutorials/using-the-blender-connector-in-claude) |
| Blockbench + plugin MCP (grátis) | Modelos low-poly simples, bom para este estilo | [GitHub](https://github.com/jasonjgardner/blockbench-mcp-plugin) |
| Sprite Sheet Maker (Blender) | Só se um dia quiser sprites 2D em vez do 3D ao vivo | [extensão](https://extensions.blender.org/add-ons/sprite-sheet-maker/) |

O plugin do Blockbench não tem senha e consegue rodar código: se instalar, deixe só no seu computador (o padrão) e desligue a opção `risky_eval`.

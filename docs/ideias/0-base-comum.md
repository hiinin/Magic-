# Base comum: o que vale para todas as ideias

Estas regras saem do que você pediu. As ideias 1 a 4 mudam só **de onde vem a força** do jogador.

## O mapa

```
        [caverna]               [caverna]
               \                 /
                \     anel      /
                 \             /
                  .-----------.
   anel          /             \          anel
[caverna]-------(   clareira    )-------[caverna]
                (    PORTAL     )
   anel          \             /          anel
                  '-----------'
                 /             \
                /     anel      \
               /                 \
        [caverna]               [caverna]
```

O mago nasce ao lado do portal. As distâncias abaixo usam a velocidade atual dele (4,2 blocos por segundo).

| Zona | Distância do portal | Voltar andando | Voltar com dash |
|---|---|---|---|
| Clareira | 0 a 10 blocos | até 2,4 s | até 1,7 s |
| Anel | 10 a 30 blocos | até 7,1 s | até 5,1 s |
| Cavernas | 30 a 45 blocos | até 10,7 s | até 7,7 s |

Uma volta completa pelo meio do anel leva uns 30 s. A grade do mapa passaria de 64×52 para cerca de 100×100.

## Por que o portal no meio é uma boa ideia

No Megabonk o portal cai num lugar aleatório, e muita gente se perde procurando. Quando a horda chega antes, achar o portal fica quase impossível.

Com o portal no meio, a pergunta muda. Deixa de ser "cadê a saída?" e vira **"até onde eu tenho coragem de ir?"**. Cada bloco para longe é um bloco a mais para voltar. A distância vira o risco, e o jogador entende isso sem ninguém explicar.

## O timer: 8 minutos

O ritmo é o do Megabonk, encurtado de 10 para 8 minutos.

| Tempo | O que acontece |
|---|---|
| 0:00 | Começa fraco. O portal já aparece, mas fechado |
| 2:30 | Primeiro mini-chefe, no anel |
| 3:15 | Onda forte de 30 s |
| 5:30 | Segunda onda forte |
| 6:30 | Segundo mini-chefe |
| 7:00 | Aviso: as tochas piscam e o sino toca |
| 8:00 | Zero. O portal abre e os fantasmas chegam |

## Os fantasmas

Eles voam, atravessam parede e vão direto no jogador, onde ele estiver.

| Fantasma | Chega em | Vida | Velocidade | Golpes que o mago aguenta |
|---|---|---|---|---|
| Comum | +0:00 | 12 | 3,0 | 10 |
| Antigo | +1:30 | 25 | 3,5 | 7 |
| Roxo | +3:00 | 50 | 4,0 | 5 |
| Vermelho | +5:00 | 125, e ×1,6 por minuto | 5,0 | 3 |

- **Nascem 3 por segundo** no começo, com 20% a mais a cada minuto e no máximo 100 vivos.
- **O primeiro minuto é um presente.** O fantasma comum é fraco de propósito, para todo mundo provar o prêmio.
- **O vermelho é o sinal de sair.** Ele é mais rápido que o mago andando, então só dá para fugir gastando dash.
- **Eles brilham dentro da pedra**, para o jogador ver de onde vêm e a morte parecer justa.

As velocidades seguem a mesma proporção dos quatro fantasmas do Megabonk.

Um detalhe do nosso código ajuda muito: o tiro do mago bate na parede, e o fantasma atravessa. Na clareira ele cruza 9 blocos levando tiro. Na caverna ele sai da parede do seu lado. **A caverna já é mais perigosa de verdade**, sem inventar número nenhum.

## A regra contra ficar colado no portal

Este é o maior risco de ter a saída no meio. No Megabonk, jogadores aconselham lutar encostado no portal e sair quando aperta. Fica seguro e sem graça.

Duas regras resolvem:

1. **O prêmio bom está sempre longe do portal.** Cada ideia faz isso de um jeito.
2. **Sair leva 8 segundos** parado dentro do círculo, com os fantasmas em cima. Quem deixa para o último segundo não sai.

O círculo precisa de borda bem clara e da contagem na tela. No Deep Rock Galactic: Survivor, jogadores reclamam de perder a partida pisando na beirada da saída.

## O que passa para o mapa 2

- **Tudo o que você ganhou no tempo extra vai junto.**
- **O relógio dos fantasmas zera.** Ficar muito no mapa 1 não deixa o mapa 2 mais difícil.
- **O timer do mapa 2 sempre começa cheio na tela.** Teve jogador do Megabonk achando que era punido por ficar, só porque o timer da fase seguinte é menor.
- **O mapa 2 começa um pouco acima de onde o 1 parou:** inimigo comum com 75 de vida, contra 60 no fim do mapa 1.

Com esse valor, quem ficou uns 2 minutos entra no mapa 2 empatado. Quem saiu no zero sente aperto, e quem ficou 5 minutos sente folga. É isso que ensina o jogador a ficar.

## Morrer

A partida acaba. O que era para guardar entre partidas fica 100% com quem saiu pelo portal, e 30% com quem morreu. O Loop Hero usa uma divisão parecida: 100% para quem volta ao acampamento, 60% para quem foge no meio e 30% para quem morre.

## O que falta construir para qualquer ideia

| Peça | Tamanho | Observação |
|---|---|---|
| Vida do mago, dano e morte | Pequeno | O dash já tem a janela de invulnerabilidade pronta |
| Inimigo comum | Médio | Precisa contornar parede |
| Experiência, nível e tela de escolha | Médio | |
| Mapa em anel | Médio | Mudar a geração em `systems/map/cave_map.gd` |
| Timer, aviso e portal | Pequeno | |
| Fantasma | Pequeno | O inimigo mais barato de fazer: atravessa parede, então não procura caminho |

## Em aberto

Você não falou de chefe no fim do mapa. Deixei de fora, mas ele cabe bem como guardião do portal, no zero.

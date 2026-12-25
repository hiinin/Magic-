# Megabonk

É o jogo mais próximo do que você pediu: tem timer, tem os fantasmas que voam e tem motivo para ficar.

Os números vêm do bonk.wiki, um wiki de fãs que lê o código do jogo (versão 1.0.69, de novembro de 2026).

## O que levar para o magic!

| Fazer | O quê |
|---|---|
| Copiar | O timer não encerra a fase, só troca os inimigos |
| Copiar | Um fantasma que todo mundo reconhece como "hora de ir": o vermelho |
| Copiar | Prêmio com hora marcada, por sobreviver 1, 2 e 6 minutos |
| Mudar | O portal em lugar aleatório. O nosso fica no meio |
| Mudar | O perigo que cresce 4 vezes por minuto. É rápido demais para quem não joga muito bem |
| Evitar | O jogador farmar colado na saída |

## O relógio

Cada fase tem seu timer: 10, 9 e 8 minutos. O mapa do cemitério é uma fase só, de 16 minutos.

| Tempo | O que acontece na primeira fase |
|---|---|
| 3:00 | Mini-chefe |
| 4:00 | Onda forte |
| 7:00 | Onda forte |
| 8:00 | Mini-chefe |
| 10:00 | Horda final, sem limite de tempo |

A horda final também começa se você matar o chefe da fase antes. O relógio dela zera a cada fase nova.

## Os fantasmas

| Fantasma | Chega em | Vida | Dano | Velocidade |
|---|---|---|---|---|
| Comum | +0:00 | 10 | 10 | 6 |
| Maior | +1:00 | 20 | 13 | 7 |
| Roxo | +6:00 | 40 | 20 | 8 |
| Vermelho | +12:00 | 100 | 30 | 10 |

Todos voam. As fontes que li **não dizem que eles atravessam parede**. No nosso jogo, isso é uma escolha nossa.

Em cima dessa tabela, todos ficam mais fortes a cada minuto:

| Minuto extra | Vida | Dano |
|---|---|---|
| +1 | ×4 | ×2 |
| +2 | ×16 | ×4 |
| +3 | ×64 | ×8 |
| +4 | ×256 | ×16 |
| +5 | ×1.024 | ×32 |
| +6 | ×4.096 | ×64 |

**Isso vira uma muralha.** Pela minha conta, um jogador 10 vezes mais forte que outro aguenta só 1,7 minuto a mais. Um jogador 100 vezes mais forte, 3,3 minutos.

## Quanto tempo as pessoas ficam

| Marca | O que libera | Jogadores que conseguiram |
|---|---|---|
| 1 minuto | Ghost | 96% |
| 2 minutos | Bob (Dead) | 60% |
| 6 minutos | Soul Harvester, item lendário | 23% |

- **Guia para jogador casual:** ficar de 60 a 90 s na dificuldade 1, uns 2 minutos na 2 e mais de 3 na 3.
- **Plano seguro do wiki para jogador forte:** ficar até uns 11:30 depois do zero e sair antes do vermelho, que chega em 12:00. Só os recordistas passam disso.

Uma partida com 361 mil mortes mostra por que ele sai. Até o vermelho, eram mais de 11 mil mortes por minuto. Depois dele, o ritmo caiu para menos da metade. **Ficar deixou de pagar**, e esse é o sinal de saída perfeito.

## Por que vale a pena ficar

- Cada morte continua dando experiência.
- Cada morte tem uma chance pequena (até 0,1%) de soltar um baú grátis. Com milhares de mortes por minuto, isso soma.
- As marcas de 1, 2 e 6 minutos liberam conteúdo novo.

As fontes não concordam aqui. Guias de 2025 dizem que ficar só dá pontuação. O wiki, mais novo e tirado do código, mostra a experiência e os baús.

## O que deu errado lá

- **O portal se perde.** Ele cai num lugar aleatório, e a única pista é um brilho vermelho. Quando a horda começa, quase não dá mais para achar.
- **Colar no portal virou o conselho padrão.** Jogadores mandam lutar encostado nele e sair quando aperta.
- **Teve partida de 5 horas.** Para bater recorde, era preciso assistir ao jogo travado, a 1,5 quadro por segundo. O criador disse que isso nunca foi a intenção e deixou a horda mais difícil em outubro de 2025.
- **O timer menor pareceu castigo.** Um jogador achou que o tempo extra era descontado da fase seguinte. Não era: a fase 2 sempre tem 9 minutos. Mas a impressão ficou.

## Outros números úteis

| Item | Valor |
|---|---|
| Vida dos inimigos na fase normal | +10% por minuto |
| Salto da fase 1 para a 2 | perto de ×15 |
| Salto da fase 2 para a 3 | perto de ×5 |
| Inimigos vivos ao mesmo tempo | até 550 na fase normal, 400 e depois 300 na horda |
| Baús por fase | 46 |
| Preço do 1º, 5º, 10º e 20º baú | 30, 256, 569 e 5.301 |
| Altares de carga por fase | 15 |
| Quando mais se morre no começo | entre 3:24 e 4:24, no mini-chefe e na primeira onda |

O preço do baú subindo assim obriga o jogador a escolher o que abrir. Vale lembrar disso quando fizermos os nossos.

## Fontes

- bonk.wiki: [relógio e horda](https://bonk.wiki/game.html), [mapas](https://bonk.wiki/maps.html), [mecânicas](https://bonk.wiki/mechanics.html), [economia](https://bonk.wiki/economy.html), [inimigos](https://bonk.wiki/enemies.html), [dúvidas](https://bonk.wiki/faq.html) e [partidas recorde](https://bonk.wiki/max-runs.html)
- megabonk.org: [timer](https://megabonk.org/guides/mechanics/timer/), [progressão](https://megabonk.org/guides/progression/) e [patch 1.0.12](https://megabonk.org/guides/patch-notes/V1.0.12)
- Steam: [notas do patch](https://steamcommunity.com/app/3405340/discussions/0/600791791480931083/), [reclamação do timer](https://steamcommunity.com/app/3405340/discussions/0/600792156684189278/), [guia de um jogador](https://steamcommunity.com/app/3405340/discussions/0/596289460456617656/) e [conquistas](https://steamcommunity.com/stats/3405340/achievements)
- [Lista de conquistas do WeMod](https://www.wemod.com/cheats/megabonk-trainers/achievements), usada para as porcentagens de 2 e 6 minutos. A de 1 minuto bate com a da Steam
- Portal difícil de achar: [Gamepressure](https://www.gamepressure.com/newsroom/cant-find-portal-in-megabonk-youre-definitely-not-alone-but-there/z8868b) e [GamerBlurb](https://gamerblurb.com/articles/megabonk-how-to-find-the-boss-portal)
- Guias de 2025 que dizem que ficar só dá pontuação: [horda final](https://gamerblurb.com/articles/megabonk-final-swarm-guide) e [modo infinito](https://gamerblurb.com/articles/megabonk-endless-mode-explained)

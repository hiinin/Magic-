# Ideia 4 (bônus): Última Chama

**O timer é a fogueira do meio se apagando.** No escuro, os fantasmas quase não levam dano. Na luz, eles sangram. Para ficar, você precisa levar o fogo para dentro do anel.

- **De onde vem a força:** dominar o mapa.
- **Parecido com:** o clima do Core Keeper. É a ideia que mais usa o visual que o jogo já tem.
- **Custo para testar:** médio.

## Como é uma partida

1. **0:00 a 8:00.** O anel tem 8 braseiros apagados. Acender um leva 3 s parado. Dentro da luz dele você ganha 20% mais experiência.
2. **8:00.** A fogueira do meio começa a encolher. O escuro avança de fora para dentro.
3. **Os fantasmas vêm do escuro.** Você luta dentro da luz.
4. **Fantasma morto na luz solta brasas.** Elas servem para alimentar um braseiro ou para fortalecer o mago na fogueira do meio.
5. **Quando a luz fica pequena demais, é hora de ir.**

## Por que o jogador fica

**Braseiro mantido aceso por 90 s depois do zero vira Chama Eterna**, e cada Chama Eterna dá um item:

| Chama Eterna | Prêmio |
|---|---|
| 1ª | Item Raro |
| 2ª | Item Épico |
| 3ª em diante | Item Lendário |

Quanto mais longe do portal o braseiro, menos brasas ele gasta para virar eterno. Então os melhores são também os mais perigosos.

**O jogador vê o próprio progresso no chão.** O mapa que era escuro agora tem ilhas de luz que ele acendeu.

## Como ele progride

- **No minuto:** segurar a luz e juntar brasas.
- **No mapa:** o território iluminado cresce ou encolhe.
- **Entre mapas:** os itens vão junto, e o mapa 2 começa com um braseiro aceso por Chama Eterna.
- **Entre partidas:** cada Chama Eterna acende uma tocha numa sala fora da partida. Essa sala vai mostrando tudo o que você já fez.

## Números para começar

Diferente das ideias 1 a 3, **estes não passaram por simulação**. São chutes para o primeiro teste.

| Item | Valor |
|---|---|
| Raio da luz da fogueira | de 10 a 3 blocos em 5 min |
| Raio da luz do braseiro | 6 blocos |
| Tempo de fogo de um braseiro | 60 s, e +5 s por brasa |
| Dano no fantasma dentro da luz | 100% |
| Dano no fantasma fora da luz | 25% |
| Luz do cajado do mago | 2,5 blocos |

## O que pode dar errado

| Problema | Como evitar |
|---|---|
| Inimigo quase imune irrita | A luz do cajado garante que sempre dá para ferir quem encosta em você |
| Tela escura demais | O chão nunca fica totalmente preto, e o fantasma tem brilho próprio |
| Ficar parado num braseiro só | O fogo acaba: é preciso circular para juntar brasas |
| Muitas luzes pesam no computador | Até umas 12 luzes, sem sombra nas de longe |

## Primeira versão para testar

Base comum, com 3 braseiros e a regra de dano por luz. As tochas de `systems/map/torch.gd` já servem de braseiro.

**Funcionou se** o jogador escolher onde lutar por causa da luz, sem ninguém mandar.

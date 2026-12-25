# Balanceamento

Como achar os números do jogo, e como descobrir se eles estão certos.

## A ideia em um minuto

O jogador fica mais forte com o tempo, e o perigo também. **Se o perigo cresce só um pouco mais rápido, sobra uma folga depois do zero.** Essa folga é o jogo que você pediu.

Balancear é responder a 4 perguntas:

1. Quantos tiros o inimigo aguenta?
2. De quanto em quanto tempo vem um prêmio?
3. Quanto tempo dá para ficar depois do zero?
4. O minuto a mais paga o risco?

## Como o perigo cresce em cada jogo

| Jogo | Vida do inimigo | O que isso causa |
|---|---|---|
| Risk of Rain 2 | perto de +10% por minuto, sem nunca parar | O jogador corre e explora pouco |
| Vampire Survivors | perto de +28% por minuto | Pressão forte, com descansos no meio |
| Megabonk, antes do zero | +10% por minuto, e um salto de ×15 e ×5 a cada fase | A troca de fase assusta |
| Megabonk, depois do zero | ×4 por minuto | Vira uma muralha |
| **magic!, antes do zero** | +25% por minuto | Parecido com o Vampire Survivors |
| **magic!, depois do zero** | ×1,9 por minuto, somando vida e quantidade | Uns 5 minutos de folga para o jogador médio |

Três lições:

- **Devagar demais, a partida não acaba.** O Megabonk teve partidas de 5 horas até endurecer a horda.
- **Rápido demais, ninguém aproveita.** Com ×4 por minuto, ser 10 vezes mais forte só compra 1,7 minuto.
- **Vazio depois do pico dá sono.** O The Spell Brigade precisou corrigir isso em novembro de 2026.

## Conta 1: tiros para matar

`tiros = vida do inimigo ÷ dano do tiro`

Hoje o tiro do mago dá 10 de dano a cada 0,35 s. Para quem acerta tudo, são 28,6 de dano por segundo.

| Inimigo | Vida | O jogador médio mata em |
|---|---|---|
| Comum | 10 no começo, 60 no zero | 1 tiro |
| Elite, dentro das ondas | 8 vezes a do comum | 2 a 3 s |
| Mini-chefe | 50 vezes a do comum | 15 s |
| Chefe no zero, se tiver | 6.000 | 30 s |

O alvo é o comum morrer em 1 ou 2 tiros durante a partida toda. A partir de 3, a horda fica arrastada.

## Conta 2: tempo entre prêmios

`experiência para o próximo nível = 10 × nível − 5`, e cada inimigo dá 1 ponto.

É a curva do Vampire Survivors, sem os muros dos níveis 20 e 40.

| Minuto | Vida do comum | Vivos em volta | Nível do fraco / médio / forte |
|---|---|---|---|
| 0 | 10 | 12 | 1 / 1 / 1 |
| 2 | 16 | 26 | 7 / 8 / 10 |
| 4 | 24 | 40 | 9 / 12 / 16 |
| 6 | 38 | 54 | 11 / 15 / 22 |
| 8 | 60 | 68 | 12 / 18 / 28 |

O jogador médio sobe de nível a cada 28 s, em média. São 17 subidas até o zero: 8 enchem os espaços de magia e passiva, e 9 melhoram o que ele já tem.

## Conta 3: quanto tempo dá para ficar

`vantagem = dano do jogador por segundo ÷ vida que nasce por segundo`

No zero nascem 3 fantasmas por segundo, com 12 de vida cada. São 36 de vida por segundo.

| Jogador | Dano por segundo | Vantagem no zero |
|---|---|---|
| Fraco | 48 | 1,3 vez |
| Médio | 206 | 5,7 vezes |
| Forte | 1.932 | 53,7 vezes |

Quando a vantagem cai para 1, nasce mais do que ele mata. **O tempo até lá depende mais da velocidade do perigo do que da força do jogador:**

| Perigo por minuto | Fraco | Médio | Forte |
|---|---|---|---|
| ×1,5 | 0,9 min | 5,8 min | 13,2 min |
| **×1,9 (nosso)** | 0,5 min | 3,2 min | 7,3 min |
| ×2,5 | 0,4 min | 2,2 min | 4,9 min |
| ×4 (Megabonk) | 0,2 min | 1,4 min | 3,1 min |

Copiar o ×4 do Megabonk daria pouco mais de 1 minuto para o jogador médio. Por isso o nosso é mais lento.

Na prática dá para ficar mais, porque o jogador desvia em vez de matar tudo. Contando isso, a simulação da Ideia 1 dá **1,5 minuto para o fraco, 5 para o médio e 7 para o forte**. É o limite de cada um, e não a média.

Para refazer a conta: `minutos = ln(vantagem) ÷ ln(crescimento do perigo ÷ crescimento do jogador)`. Gastando almas, o jogador médio cresce perto de ×1,11 por minuto.

## Conta 4: o minuto a mais paga o risco?

A tabela mostra a maior chance de morrer que ainda compensa.

| O próximo minuto dá | Se morrer perde tudo | Se morrer guarda 30% |
|---|---|---|
| +5% de força | 5% | 7% |
| +12% | 11% | 15% |
| +25% | 20% | 26% |
| +50% | 33% | 42% |

Na Ideia 1, cada minuto rende de 7% a 17% de força. Então vale ficar enquanto a chance de morrer naquele minuto estiver abaixo de uns 10 a 20%. O trabalho do fantasma vermelho é empurrar essa chance para cima disso, e é aí que o bom jogador sai.

**O prêmio precisa crescer a cada minuto, porque o risco também cresce.** É por isso que, em todas as ideias, cada degrau vale mais que o anterior.

## Números para começar

"Conta" passou pela simulação. "Chute" ainda não.

| Item | Valor | Origem |
|---|---|---|
| Vida do inimigo comum | 10, com +25% por minuto | Conta |
| Vivos em volta do jogador | 12, com +7 por minuto | Conta |
| Experiência por inimigo | 1 | Conta |
| Fantasmas nascendo | 3 por segundo, com +20% por minuto | Conta |
| Máximo de inimigos vivos | 100 | Chute |
| Vida do mago | 100 | Chute |
| Dano dos fantasmas (comum, antigo, roxo, vermelho) | 10, 13, 20 e 30 | Megabonk |
| Dano do inimigo comum | 5 no começo, 10 no zero | Chute |
| Pausa entre dois golpes no mago | 0,5 s | Chute |

Sobre o máximo de vivos: o Vampire Survivors para em 300, o Megabonk em 550 e o Brotato em 100. A nossa câmera mostra uns 20 blocos de largura, então 100 já enche a tela.

## Como saber se está certo

**Cada partida escreve uma linha num arquivo**, por exemplo `user://partidas.csv`:

- minuto em que saiu ou morreu, e a que distância do portal;
- nível, dano por segundo e inimigos mortos;
- qual fantasma matou;
- tudo o que o jogador escolheu.

O Slay the Spire foi balanceado assim: os criadores juntavam os dados de cada partida e, com eles, mudavam cartas e inimigos específicos.

Metas para cada 10 partidas (sugestão minha):

| O que olhar | Meta |
|---|---|
| Ficaram pelo menos 1 minuto depois do zero | 7 ou mais |
| Tempo extra mais comum | 3 a 5 min |
| Morreram por ganância | 2 a 4 |
| Passaram de 10 min extras | nenhuma |

## O que mexer quando der errado

| Sintoma | Mexa em |
|---|---|
| Quase ninguém fica | O prêmio do 1º minuto, antes de mexer no perigo |
| Todos ficam até morrer | O aviso: vermelho mais visível, sino mais alto |
| Todos lutam colados no portal | O prêmio de longe: aumente |
| Tem gente ficando 15 minutos | O ×1,6 da vida do vermelho: aumente |
| O mapa 2 virou passeio | O preço das melhorias: aumente |
| Quem sai no zero não passa do mapa 2 | A vida inicial do mapa 2 (75): baixe |
| O forte fica forte demais | Some bônus iguais em vez de multiplicar |
| Uma magia aparece em toda vitória | Baixe ela um pouco, ou melhore as outras |

**Mexa em uma coisa por vez**, e jogue de novo antes de mexer na próxima.

## Pontos fracos desta conta

- **Não é teste com gente jogando.** Ela serve para começar perto, e não para acertar.
- **"Fraco", "médio" e "forte" são suposições.** Eles acertam 55%, 70% e 85% dos tiros, ganham 8%, 11% e 14% de força por nível e abrem 2, 4 e 6 baús.
- **Ela supõe que todos chegam vivos no zero.** A dificuldade da fase normal ainda precisa de teste. No Megabonk, as mortes do começo se concentram logo no primeiro mini-chefe e na primeira onda.
- **O jogador forte sente uma queda no zero:** passa de 14 para 3 mortes por segundo. Se ficar vazio, a saída é nascer mais fantasma, valendo menos alma cada um.
- **A Ideia 4 não foi simulada.**

## Fontes

- Slay the Spire: [palestra da GDC](https://www.gdcvault.com/play/1025731/-Slay-the-Spire-Metrics) e [Game Developer](https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder)
- [Guia geral de balanceamento, da Mythstead](https://mythstead.com/game-balancing). Sugere 1 a 3 s para matar o inimigo fraco, 15 a 20 s para o elite e 45 a 90 s por fase de chefe. Jogo de horda é mais rápido
- Os números de cada jogo estão nas páginas de [Megabonk](referencias/megabonk.md), [Vampire Survivors](referencias/vampire-survivors.md) e [outros jogos](referencias/outros-jogos.md)

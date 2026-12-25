# Ideia 1: Caçador de Almas

**Depois do timer, os fantasmas viram a melhor caça do jogo.** Cada um solta almas, e almas sobem a raridade das suas magias. Quanto mais longe do portal você caça, mais cada alma vale.

- **De onde vem a força:** matar.
- **Parecido com:** Megabonk e Vampire Survivors, com um toque de Spelunky.
- **Custo para testar:** baixo.

## Como é uma partida

1. **0:00 a 8:00.** Jogo de horda normal: matar, subir de nível, montar as 3 armas e as 6 passivas.
2. **8:00.** Os inimigos comuns param de nascer e chegam os fantasmas. No lugar de experiência, eles soltam almas.
3. **Você sai para caçar** no anel ou nas cavernas, onde a alma vale mais.
4. **Volta ao altar**, ao lado do portal, e gasta as almas subindo a raridade de uma magia.
5. **Decide:** sai pelo portal ou vai caçar mais uma vez.

## Por que o jogador fica

**A alma dá o que o nível não dá.** Subir de nível traz magias novas. Só a alma transforma uma magia Rara em Épica, e Épica em Lendária.

| Onde o fantasma morre | Valor da alma |
|---|---|
| Clareira | ×1 |
| Anel | ×2 |
| Cavernas | ×3 |

**Cada minuto paga mais que o anterior.** Esta é a conta para o jogador médio, caçando no anel e gastando tudo numa magia só:

| Ficou até | Almas somadas | Dá para ter |
|---|---|---|
| +1:00 | 325 | 1 magia Incomum |
| +2:00 | 714 | 1 magia Rara |
| +3:00 | 1.181 | quase uma Épica |
| +4:00 | 2.259 | 1 magia Épica |
| +5:00 | 3.525 | 1 magia Lendária |

O jogador vê o próximo degrau e pensa "só mais um minuto". É aí que chega o fantasma vermelho.

## Como ele progride

- **No minuto:** cada fantasma morto soma no contador de almas, na tela.
- **No mapa:** as magias mudam de cor conforme sobem de raridade.
- **Entre mapas:** as raridades vão junto para o mapa 2.
- **Entre partidas:** alma que você não gastou vira moeda permanente ao cruzar o portal. Se morrer, guarda só 30%.

Isso cria uma segunda escolha: gastar agora para ficar forte, ou guardar para sempre.

## Números para começar

| Item | Valor |
|---|---|
| Comum para Incomum | 200 almas |
| Incomum para Rara | 400 |
| Rara para Épica | 800 |
| Épica para Lendária | 1.600 |
| Almas por fantasma (comum / antigo / roxo / vermelho) | 1 / 1 / 2 / 3 |

O que a simulação deu com esses valores:

| Jogador | Aguenta até | Sai mais forte |
|---|---|---|
| Fraco | +1,5 min | ×1,1 |
| Médio | +5 min | ×1,7 |
| Forte | +7 min | ×2,1 |

## Temperos para testar depois

**Evolução no altar.** Você já definiu que uma arma só evolui com o par certo. O altar pode ser o lugar onde isso acontece: arma Lendária mais a passiva certa vira a forma final. É um objetivo para quem já tem a primeira Lendária.

**Cristal que o fantasma melhora.** No Spelunky, o fantasma transforma joia comum em diamante quando passa por cima, e quem joga por pontuação fica na fase de propósito por causa disso.

Aqui, um cristal grande deixado no chão viraria 10 almas quando um fantasma passasse nele. O jogador poderia pegar o cristal agora, por experiência, ou deixar plantado para depois. Com limite de 5 no mapa, porque no Spelunky há quem ache essa coleta chata e demorada.

## O que pode dar errado

| Problema | Como evitar |
|---|---|
| Farmar colado no portal | Lá a alma vale ×1 |
| Partida que não acaba | O vermelho cresce ×1,6 por minuto, sem limite. O Megabonk precisou de um patch porque havia partidas de 5 horas |
| Jogador fraco não ganha nada | O fantasma comum morre com 1 ou 2 tiros |
| Tudo vira Lendário cedo | Cada degrau custa o dobro do anterior |
| Queda de ritmo no zero | Os fantasmas já chegam em quantidade, 3 por segundo |

## Primeira versão para testar

Base comum, mais o contador de almas, o valor por zona e um altar com um botão só: "subir raridade". Sem cristal e sem moeda permanente.

**Funcionou se**, em 10 partidas, pelo menos 7 passarem de 1 minuto extra e de 2 a 4 terminarem em morte por ganância.

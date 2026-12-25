# Ideia 2: Coração da Caverna

**O portal do meio nasce apagado.** Cada caverna do anel guarda um Núcleo. Levar o Núcleo até o portal te dá um poder e acende a saída. Depois do timer, as cavernas que você limpou abrem uma câmara funda, com os melhores itens do mapa.

- **De onde vem a força:** explorar.
- **Parecido com:** Core Keeper, Tibia e os objetivos do The Spell Brigade.
- **Custo para testar:** alto.

## Como é uma partida

1. **Você escolhe uma caverna.** São 6, uma de cada elemento: fogo, gelo, raio, ácido, sombra e arcano.
2. **Vence o desafio dela** e pega o Núcleo.
3. **Carrega o Núcleo até o portal.** Só cabe um por vez, e carregando ele o dash demora o dobro para voltar.
4. **Encaixa no portal.** Uma das suas magias ganha aquele elemento.
5. **Com 2 Núcleos o portal acende** e você já pode sair, mesmo antes do zero. Cada Núcleo a mais vale um baú no começo do mapa 2.
6. **No zero, as cavernas limpas abrem a câmara funda.**

O Core Keeper funciona parecido: o Núcleo fica no meio do mundo, e você o liga trazendo o que ganhou dos chefes.

## Os desafios das cavernas

Quase todos vêm dos objetivos do The Spell Brigade, que já foram bem testados.

| Desafio | O que fazer |
|---|---|
| Ritual | Matar 40 inimigos dentro do círculo |
| Fenda | Ficar 20 s dentro da fenda, que se fecha se você sair |
| Estátuas | Quebrar 6 estátuas espalhadas |
| Caranguejo dourado | Matar o bicho que foge quando apanha |
| Guardião | Vencer um mini-chefe |
| Enxame | Sobreviver 30 s com a caverna fechada |

## Por que o jogador fica

**O prêmio é garantido e melhora a cada câmara.** Não depende de sorte.

| Câmara | Prêmio | Jogador médio chega em |
|---|---|---|
| 1ª | Item Raro | +1:10 |
| 2ª | Item Épico | +2:20 |
| 3ª | Item Épico, escolhendo entre 2 | +3:30 |
| 4ª | Item Lendário | +4:40 |
| 5ª e 6ª | Item Lendário, escolhendo entre 2 | só jogador forte |

**O item só funciona depois de encostar no portal.** Você atravessa o anel com um Lendário na mão e os fantasmas atrás. Se morrer no caminho, perdeu.

**Explorar antes do zero ajuda depois.** Só abre câmara a caverna que você limpou, e cada caverna limpa tira 10% dos fantasmas.

## O que os fantasmas têm de especial

O fantasma herda o elemento da caverna que você **não** limpou. O de fogo deixa chamas no chão, o de gelo te deixa lento, o de raio dá um bote.

Assim, escolher qual caverna limpar também é escolher quais fantasmas você vai enfrentar.

## Como ele progride

- **No minuto:** avançar no desafio da caverna.
- **No mapa:** as runas do portal acendem uma a uma, e cada magia ganha elemento.
- **Entre mapas:** elementos e itens vão junto, mais um baú por Núcleo extra.
- **Entre partidas:** um Códice das Cavernas, como o Bestiário do Tibia. Limpar o mesmo tipo de caverna várias vezes dá um bônus permanente e libera cavernas novas.

## Números para começar

| Item | Valor |
|---|---|
| Tempo por caverna, com ida e volta | uns 70 s |
| Cavernas limpas antes do zero (jogador médio) | 3 a 4 |
| Núcleos para acender o portal | 2 de 6 |

O que a simulação deu para o tempo extra:

| Jogador | Câmaras | Aguenta até | Sai mais forte |
|---|---|---|---|
| Fraco | 1 | +1,5 min | ×1,1 |
| Médio | 4 | +5 min | ×1,8 |
| Forte | 6 | +5,5 min | ×2,8 |

A conta não inclui os 10% a menos de fantasmas por caverna limpa. Com eles, deve dar para ficar um pouco mais.

## O que pode dar errado

| Problema | Como evitar |
|---|---|
| Chegar no zero sem 2 Núcleos e ficar preso | O portal acende sozinho 1 minuto depois do zero |
| Muito conteúdo para produzir | Começar com 2 desafios e só trocar cor e elemento |
| Toda partida faz a mesma rota | Sortear a posição, o elemento e o desafio de cada caverna |
| Andar sem nada acontecendo | Nenhuma caverna a mais de 11 s do portal, e a horda continua no anel |
| O jogador ignora a horda e fica fraco | A caverna exige dano: sem nível, o desafio demora demais |

## Primeira versão para testar

Base comum, com 3 cavernas e 2 desafios (Ritual e Guardião), sem elementos. O Núcleo dá um aumento simples de dano, e cada câmara funda tem um baú.

**Funcionou se** o jogador abrir pelo menos uma câmara funda em 7 de 10 partidas, e se ele souber dizer qual caverna queria fazer antes de sair da clareira.

# Cristal do Mago e árvore básica

> **Escondido por enquanto.** O cristal saiu da vista no lobby, e com ele a única entrada da
> árvore básica. Para voltar, ligue `visible` no nó `TreeCrystal` de `systems/map/hub/hub.tscn`.

No lobby, aos pés da deusa, há um cristal. Perto dele, **F** abre a escolha entre duas árvores:

- **Elementos:** o que o mago lança ([elementos.md](elementos.md)).
- **Básica:** como o mago joga.

![A escolha](imagens/cristal_escolha.png)

## Como testar

| Tecla | O que faz |
|---|---|
| **F** (B no controle) | Perto do cristal, abre a escolha. Dentro de uma árvore, volta ao jogo |
| **Esc** | Volta um passo: árvore, escolha, jogo |
| **Tab** | Atalho direto para a árvore de elementos, de qualquer lugar |
| **Clique num nó** | Sobe um nível. No máximo, volta a zero |

A tecla F pode ser trocada em Esc > Configurações > Atalhos.

## A árvore

![Árvore básica](imagens/arvore_basica.png)

Regras: **no máximo 2 nós finais** ligados, e só 1 por ramo.

| Ramo | Nó | O que faz | Pronto |
|---|---|---|---|
| Movimento | Passos Leves (5 níveis) | +3% de velocidade por nível | sim |
| | Fôlego (5 níveis) | dash recarrega 5% mais rápido por nível, nunca menos de 0,8 s | sim |
| | Dash Duplo | guarda 2 dashes, que recarregam um de cada vez | sim |
| | **Passo Fantasma** | o dash atravessa inimigos, causa 15 de dano e deixa a marca do elemento | sim |
| | **Esquiva Perfeita** | desviar no último instante deixa tudo lento | falta inimigo que ataca |
| Tiro | Mãos Rápidas (5 níveis) | +4% de cadência por nível | sim |
| | Olho Longo (5 níveis) | +4% de alcance por nível | sim |
| | Quinto Tiro | a cada 5 ataques, um com o dobro do dano e 30% mais área | sim |
| | **Tiro Duplo** | 2 tiros por clique; o segundo com 50% do dano. No Fogo Verdadeiro, sai para trás | sim |
| | **Tiro Carregado** | segurar solta um tiro gigante | ainda não foi feito |
| Destino | Sorte (5 níveis) | mais chance de itens raros | faltam os itens |
| | Ímã (5 níveis) | puxa de mais longe o que cai | faltam as almas |
| | Trava Grátis | trava um rolo do caça-níquel de graça | falta o caça-níquel |
| | **Segunda Chance** | revive 1 vez com metade da vida | falta a vida do mago |
| | **Última Puxada** | ao morrer, o caça-níquel decide se você volta | faltam vida e caça-níquel |

Os nós que faltam já aparecem na tela como "em breve".

Os bônus somam com os dos elementos e valem para todos os ataques, inclusive os das
fusões. O segundo tiro também deixa marca, então com gelo congela mais rápido e nas
fusões a reação vem antes.

## O que falta decidir

- De onde vêm os pontos e quanto custa cada nó. Hoje é tudo livre, para testar.
- Se a árvore fica salva entre partidas. Hoje ela zera ao fechar o jogo.
- Se um nó exige o de baixo. Hoje dá para ligar qualquer um.

## Referência

O SWORN tem uma base com as melhorias permanentes, separadas em árvores do personagem
e das armas. Uma análise cita nós de reviver, vida, velocidade, ouro e chance de
bênçãos raras ([Full Cleared](https://fullcleared.com/reviews/sworn-review/)).

## Onde fica o código

| Arquivo | O que tem |
|---|---|
| `systems/talents/mage_talents.gd` | os nós, os textos e **todos os números** |
| `systems/map/tree_crystal.gd` | o cristal (mude a posição em `systems/map/hub/hub.tscn`) |
| `systems/ui/crystal_menu.gd` | a escolha das árvores |
| `systems/ui/basic_tree.gd` | a tela da árvore básica |
| `systems/ui/tree_screen.gd` | o que as telas de árvore têm em comum |

Teste: `tools/test_crystal.gd` (partes: `menu regras dash tiro alcance`).

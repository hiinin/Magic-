# Lobby e vendedores

Lobby novo em pedra escura, com a Fonte no meio e um canto para cada vendedor.
**Ainda não está no jogo:** o mapa que abre no F5 continua o mesmo.

**Para andar nele:** no Godot, abra `systems/map/hub/hub_preview.tscn` e aperte F6.

![O lobby inteiro](imagens/hub_mapa.png)

## Os vendedores

![Os cinco em movimento](imagens/vendedores.gif)

| Quem | O que vai oferecer | Como é |
|---|---|---|
| **O Penhorista** | Loja | Armário de gavetas nas costas, rosto atrás de fios de moedas. A balança pesa uma alma contra ouro |
| **A Boticária** | Poções | Redoma de vidro no lugar da cabeça, com uma chama roxa dentro. Segura um frasco do mesmo fogo |
| **O Ferreiro Afundado** | Melhorias | Gigante de escória preso na lava e acorrentado à parede, com uma fornalha no peito |
| **O Crupiê** | Aposta | Caça-níquel no lugar do rosto e quatro braços. A cada 5 s puxa a própria alavanca |
| **A Escriba** | Grimório e conquistas | Dobrada sob uma torre de livros, com a cera das velas fechando os olhos |

- Todos viram a cabeça para o mago quando ele chega perto, e uma placa mostra nome, função e uma fala.
- As funções são uma proposta, tirada das estações do [plano](plano.md). **Nenhuma loja abre ainda.**
- As falas e os nomes ficam em `INFO`, no começo de `entities/vendors/vendor.gd`.

## Os lugares

- **Fonte:** geodo rachado com o vazio dentro, sobre um redemoinho. Só enfeite por enquanto; é um bom lugar para o portal da partida.
- **Círculo dos magos:** o Cristal do Mago (já funciona, abre as árvores) cercado pelas sete estátuas dos magos. A do mago em uso acende em azul.

![Círculo dos magos](imagens/hub_circulo.png)

## De onde veio

A base visual são as imagens do SWORN que você mandou. Peguei o clima, não os
desenhos: nenhum modelo, textura ou personagem de lá foi usado ou copiado.

| Referência | O que ficou aqui |
|---|---|
| [SWORN](https://game8.co/articles/reviews/sworn-review-next-fest-demo), inspirado em Mike Mignola | Sombra preta pesada, tons escuros e uma cor forte por canto |
| [Mignola: a sombra é uma forma](https://mycomicscollection.com/en/blog/shadow-mignola-not-shadow-form/) | A tinta sobe das paredes e come as juntas do chão |
| [Ravenswatch](https://cogconnected.com/feature/ravenswatch-5-things-the-game-does-right/) | Vendedor que se reconhece na hora: a cabeça de cada um diz o que ele vende |
| [Hades](https://saschb2b.github.io/game-mechanics/games/hades/death-as-narrative) | Quem fica no lobby comenta a sua última partida: ideia para as falas da Escriba |

## Arquivos

| O quê | Onde |
|---|---|
| Modelos e animação dos vendedores | `entities/vendors/` |
| Mapa, móveis, Fonte, círculo e placas | `systems/map/hub/` |
| Shaders | `shaders/hub_*.gdshader` |
| Refazer as fotos | `godot --path . --script res://tools/hub_sheet.gd` |
| Teste | `godot --path . --script res://tools/test_hub.gd` |

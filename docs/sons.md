# Sons do jogo

Todos os sons foram feitos do zero, por conta de computador (seno e ruído). O
estilo vem da luta do Benimaru contra o demônio no Fire Force, mas **nada foi
copiado do anime**: não há gravação nem trecho de lá.

## A fórmula de um golpe

1. **Sucção**: o ar é puxado para o cajado, junto com o gesto do mago.
2. **Vácuo**: na Suprema (R), o ambiente some por um instante.
3. **Estouro**: grave distorcido que despenca, com um tambor grande (taiko) por cima.
4. **Rugido**: o fogo soa como turbina, com um grito dentro, e o eco vai embora.

O Meteoro e o Zero Absoluto têm um segundo vácuo, colado no impacto.

## O que soa

| Pasta em `audio/` | O que é |
|---|---|
| `ambiente` | O fundo de cada lugar: salão, nascente, forja, portão, capela, tralhas, corredor, calabouço e treino |
| `detalhe` | Barulhinhos soltos de cada lugar: gota, corrente, sino, sussurro, moedas, placa rangendo |
| `mundo` | Tochas, lava, fonte, portas, portinha de saloon, portão e a passagem aberta |
| `ataque`, `acerto`, `estouro` | O tiro de cada mago, quando acerta e quando explode |
| `magia` | Os 18 poderes e as terceiras estrelas que mudam o som deles, com queda, estouro e fim separados quando precisa |
| `zona`, `efeito` | O chão que queima, congela ou dá choque; as marcas e as reações |
| `passos`, `parado`, `dash` | Um de cada para os sete magos. O passo do gelo é um só, contínuo: a lâmina deslizando, mais forte em cada curva |
| `corpo`, `transforma` | Os gestos de magia e a troca de elemento |
| `npc`, `boneco` | Martelo, casaco, dados, vozes; o boneco levando golpe |
| `ui` | Menus, árvores, a estrela que acende, o aviso de habilidade pronta, a mana que falta e a mana cheia |

## Mudar o volume

- **No jogo**: Esc > Configurações > **Som** (Geral, Efeitos, Ambiente e Interface). Fica salvo.
- **De um som só**: [sound_bank.gd](../systems/audio/sound_bank.gd). `db` é o volume: 0 é o máximo e -6 é a metade.

## Trocar um som

Ponha o seu arquivo `.wav` no lugar do que está em `audio/`, com o mesmo nome.
Os números no fim (`_1`, `_2`) são versões que se alternam: pode ter quantas quiser.
Os contínuos (`ambiente`, `parado`, `zona`, tochas, `passos/gelo`) precisam emendar o fim no começo.

Para mudar a receita em vez do arquivo, mexa em `tools/sons/receitas_*.mjs` e rode:

```
node tools/sons/gerar.mjs magia/fogo_r
```

Sem nome no fim, refaz todos (uns 25 segundos).

## Como funciona

- [sfx.gd](../systems/audio/sfx.gd) toca tudo: `Sfx.play(id)`, `Sfx.at(id, ponto)` e `Sfx.loop(id, no)`.
- [hub_audio.gd](../systems/audio/hub_audio.gd) troca o fundo e o eco conforme o lugar em que o mago está.
- [mage_audio.gd](../systems/audio/mage_audio.gd) cuida do som do mago parado: aparece quando ele para e abaixa quando anda.
- As explosões empurram o ambiente para baixo, e ele volta devagar.
- Som pedido sem arquivo é ignorado: nunca trava o jogo.

Teste (não toca nada na caixa): `godot --path . --audio-driver Dummy --script res://tools/test_audio.gd -- <pasta>`

## O que ainda não tem som

Os inimigos, a fonte antiga (a do geodo), a Escriba e o mapa antigo da caverna: nenhum deles está no jogo agora.

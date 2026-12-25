# Plano para seguir

Montado a partir da ligação de 25/12/2026. Ainda é rascunho: as decisões em aberto estão no fim.

## O que você já decidiu

- **Não tem tela de início.** O jogador já cai no **lobby**, que é o mapa de agora, com o boneco de treino.
- **No lobby vão ficar:** a loja (ou árvore), o lugar de chamar um amigo, onde upar as coisas, o Grimório e as conquistas. **Conquista libera item.**
- **A partida começa num portal no lobby.** O mago cai no primeiro mapa com o ataque básico que já existe.
- **Cada mapa tem um timer** (você falou em 10 minutos). No zero, o portal para o próximo mapa abre e começa um segundo timer: quanto mais tempo você fica, mais bicho forte vem. Ficar ou sair é escolha do jogador.
- **Vários mapas e depois um chefe**, como no Megabonk e no Spelunky. Mas sem planejar todos agora: **faz o primeiro mapa, depois o segundo, depois o terceiro, e só então pensa no chefe.**
- **Primeiro mapa: caverna.**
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
- **Chefe da caverna (para depois do 3º mapa):** golem de pedra ou aranha gigante.

## Como começa uma partida

1. O mago entra pelo portal do lobby.
2. Cai na caverna com o cajado básico, e o timer começa.
3. Os inimigos surgem nas bordas da tela, cada vez mais.
4. Eles soltam XP, o mago sobe de nível e escolhe melhorias.
5. No zero, abre o portal para o próximo mapa e começa o tempo extra.

## Decisões em aberto

- **História:** você gostou da mistura da mina com "até o amanhecer". Ver [historias-e-configuracao.md](historias-e-configuracao.md).
- **Progressão depois do timer:** qual das 4 ideias (Caçador de Almas, Coração da Caverna, Pacto da Meia-Noite, Última Chama). Ver [LEIA-PRIMEIRO.md](LEIA-PRIMEIRO.md).
- **Timer:** 10 minutos (o que você falou) ou 8 (o que a pesquisa usou).
- **Loja ou árvore com reembolso.** A pesquisa recomenda a árvore.
- **Cores da sua árvore de elementos** e se o Ácido fica no jogo.

## Como os inimigos e os poderes vão parecer

Rascunho do visual, feito com os modelos do jogo (ainda sem comportamento).

![Inimigos da caverna](imagens/inimigos.png)

![O que o inimigo solta](imagens/poderes.png)

- **Forte** é o mesmo inimigo, maior e puxado para o vermelho. Os 5 comuns viram 10 sem modelo novo.
- **Mini-chefes:** Slime Rei e Capitão Ossada, também feitos a partir dos comuns.

### Regras dos poderes (proposta)

| Regra | Valor para começar |
|---|---|
| Cristal de XP | Todo inimigo solta: comum 1, forte 5, mini-chefe 25 |
| Poder | Chance pequena em cada morte, perto de 1 a cada 30 a 45 s |
| Depois de cair um poder | A chance volta a zero e sobe aos poucos (o Megabonk faz assim) |
| Mini-chefe | Sempre solta 1 poder |
| Depois do timer | Fantasma não solta poder (o Megabonk faz assim) |

Os modelos estão em `entities/enemies/mob_models.gd` e `entities/pickups/pickup_models.gd`. Para gerar as fotos de novo: `godot --path . --script res://tools/concept_sheet.gd`.

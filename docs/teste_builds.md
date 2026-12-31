# Teste das builds no treino

Cada habilidade sozinha, **sem estrela** e **cheia** (as 12 estrelas dela), nos bonecos do treino.
Os números são dano por segundo, lidos do contador dos próprios bonecos.

- **Um:** o boneco que fica sozinho. **Três:** os três juntos, somados.
- **Ataque:** ataca sem parar por 24 s.
- **Q, E, R e dash:** usa assim que volta (5, 4, 3 e 10 vezes), contando todo o dano desses usos.
- **Marca / Reação:** as 12 estrelas dela, com o ataque sem estrela. O "sem" é o ataque puro.

Para medir de novo, veja o começo de `tools/test_builds.gd`.

## Resumo: habilidade cheia

### Um boneco

| Classe | Ataque | Q | E | R | Dash | Marca / Reação |
|---|---|---|---|---|---|---|
| **Fogo** | 150 | 137 | 186 | 118 | 313 | 133 |
| **Raio** | 224 | 270 | 327 | 429 | 298 | 97 |
| **Gelo** | 368 | 247 | 223 | 71 | 232 | 100 |
| **Plasma** | 149 | 140 | 97 | 301 | 333 | 115 |
| **Fogo Verdadeiro** | 92 | 137 | 104 | 114 | 232 | 93 |
| **Tormenta Glacial** | 139 | 157 | 123 | 165 | 248 | 81 |

### Três bonecos

| Classe | Ataque | Q | E | R | Dash | Marca / Reação |
|---|---|---|---|---|---|---|
| **Fogo** | 441 | 635 | 693 | 507 | 687 | 300 |
| **Raio** | 486 | 632 | 879 | 504 | 519 | 210 |
| **Gelo** | 368 | 614 | 540 | 253 | 565 | 143 |
| **Plasma** | 319 | 732 | 464 | 335 | 752 | 502 |
| **Fogo Verdadeiro** | 91 | 503 | 442 | 499 | 462 | 186 |
| **Tormenta Glacial** | 389 | 610 | 415 | 403 | 613 | 197 |

## O que apareceu (31 de dezembro de 2026)

Nenhum erro de script, e todas as habilidades causaram dano nos dois alvos.

- **Lança de Gelo cheia** é o ataque mais forte num boneco só (368, contra 92 a 224). As três
  lanças pegam o mesmo alvo porque o mago está perto; de longe, as do lado passam reto.
- **Raio** tem a E e a R mais fortes das seis classes.
- **Fogo Verdadeiro** é o mais fraco num boneco só. O jato não alcança os dois bonecos dos lados
  daqui (91 nos três contra 92 em um).
- **A marca é o ramo que menos rende num boneco só** em quase todas as classes.
- **Jaula Elétrica com Armadilha Rápida** puxa os três bonecos para o mesmo ponto, e os números de
  dano e as plaquinhas ficam uns em cima dos outros, sem dar para ler.

## Limites da medida

- O mago ataca a uns 2 blocos do boneco; no grupo, mira o do meio. Os três ficam a 2,4 blocos um
  do outro, então explosão pequena só pega o do meio.
- O dash é usado sem parar, passando pelo boneco: é o teto dele, e numa partida rende menos.
- Os bonecos não fogem nem revidam, e cada habilidade é medida sozinha, sem Harmonia.

## Classe por classe

### Fogo

| Habilidade | Um: sem | Um: cheia | Ganho | Três: sem | Três: cheia | Ganho |
|---|---|---|---|---|---|---|
| Ataque | 62 | 150 | 2,4× | 63 | 441 | 7,0× |
| Q | 16 | 137 | 8,6× | 48 | 635 | 13,3× |
| E | 30 | 186 | 6,2× | 90 | 693 | 7,7× |
| R | 18 | 118 | 6,7× | 53 | 507 | 9,6× |
| Dash | 40 | 313 | 7,8× | 48 | 687 | 14,2× |
| Marca / Reação | 62 | 133 | 2,1× | 63 | 300 | 4,8× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem | Cheia |
|---|---|---|
| Q | 96 a cada 6,0 s | 499 a cada 3,6 s |
| E | 272 a cada 9,0 s | 1.176 a cada 6,3 s |
| R | 352 a cada 20,0 s | 1.493 a cada 12,7 s |
| Dash | 60 a cada 1,5 s | 196 a cada 0,6 s |

### Raio

| Habilidade | Um: sem | Um: cheia | Ganho | Três: sem | Três: cheia | Ganho |
|---|---|---|---|---|---|---|
| Ataque | 64 | 224 | 3,5× | 119 | 486 | 4,1× |
| Q | 15 | 270 | 17,9× | 27 | 632 | 23,2× |
| E | 16 | 327 | 20,0× | 35 | 879 | 25,4× |
| R | 30 | 429 | 14,2× | 33 | 504 | 15,5× |
| Dash | 23 | 298 | 13,0× | 29 | 519 | 18,1× |
| Marca / Reação | 64 | 97 | 1,5× | 119 | 210 | 1,8× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem | Cheia |
|---|---|---|
| Q | 76 a cada 5,0 s | 765 a cada 2,8 s |
| E | 148 a cada 9,0 s | 1.242 a cada 3,8 s |
| R | 605 a cada 20,0 s | 3.622 a cada 8,4 s |
| Dash | 34 a cada 1,5 s | 194 a cada 0,7 s |

### Gelo

| Habilidade | Um: sem | Um: cheia | Ganho | Três: sem | Três: cheia | Ganho |
|---|---|---|---|---|---|---|
| Ataque | 64 | 368 | 5,7× | 64 | 368 | 5,7× |
| Q | 15 | 247 | 16,2× | 15 | 614 | 40,4× |
| E | 12 | 223 | 18,0× | 37 | 540 | 14,5× |
| R | 10 | 71 | 7,1× | 30 | 253 | 8,3× |
| Dash | 16 | 232 | 14,7× | 24 | 565 | 23,9× |
| Marca / Reação | 64 | 100 | 1,6× | 64 | 143 | 2,2× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem | Cheia |
|---|---|---|
| Q | 83 a cada 5,4 s | 641 a cada 2,6 s |
| E | 112 a cada 9,0 s | 887 a cada 4,0 s |
| R | 200 a cada 19,8 s | 917 a cada 12,9 s |
| Dash | 24 a cada 1,5 s | 135 a cada 0,6 s |

### Plasma

| Habilidade | Um: sem | Um: cheia | Ganho | Três: sem | Três: cheia | Ganho |
|---|---|---|---|---|---|---|
| Ataque | 58 | 149 | 2,6× | 137 | 319 | 2,3× |
| Q | 20 | 140 | 7,0× | 31 | 732 | 23,4× |
| E | 14 | 97 | 7,2× | 41 | 464 | 11,4× |
| R | 34 | 301 | 8,8× | 34 | 335 | 9,8× |
| Dash | 40 | 333 | 8,3× | 53 | 752 | 14,2× |
| Marca / Reação | 58 | 115 | 2,0× | 137 | 502 | 3,7× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem | Cheia |
|---|---|---|
| Q | 119 a cada 6,0 s | 440 a cada 3,2 s |
| E | 95 a cada 7,0 s | 477 a cada 4,9 s |
| R | 410 a cada 12,0 s | 2.537 a cada 8,4 s |
| Dash | 60 a cada 1,5 s | 208 a cada 0,6 s |

### Fogo Verdadeiro

| Habilidade | Um: sem | Um: cheia | Ganho | Três: sem | Três: cheia | Ganho |
|---|---|---|---|---|---|---|
| Ataque | 43 | 92 | 2,1× | 43 | 91 | 2,1× |
| Q | 22 | 137 | 6,1× | 67 | 503 | 7,5× |
| E | 24 | 104 | 4,4× | 24 | 442 | 18,8× |
| R | 16 | 114 | 7,1× | 48 | 499 | 10,4× |
| Dash | 35 | 232 | 6,7× | 53 | 462 | 8,7× |
| Marca / Reação | 43 | 93 | 2,1× | 43 | 186 | 4,3× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem | Cheia |
|---|---|---|
| Q | 142 a cada 6,3 s | 448 a cada 3,3 s |
| E | 128 a cada 5,4 s | 396 a cada 3,8 s |
| R | 173 a cada 10,8 s | 671 a cada 5,9 s |
| Dash | 52 a cada 1,5 s | 157 a cada 0,7 s |

### Tormenta Glacial

| Habilidade | Um: sem | Um: cheia | Ganho | Três: sem | Três: cheia | Ganho |
|---|---|---|---|---|---|---|
| Ataque | 40 | 139 | 3,4× | 62 | 389 | 6,3× |
| Q | 12 | 157 | 12,7× | 41 | 610 | 15,0× |
| E | 11 | 123 | 11,0× | 20 | 415 | 21,1× |
| R | 8 | 165 | 19,9× | 9 | 403 | 43,3× |
| Dash | 25 | 248 | 9,9× | 46 | 613 | 13,3× |
| Marca / Reação | 40 | 81 | 2,0× | 62 | 197 | 3,2× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem | Cheia |
|---|---|---|
| Q | 99 a cada 8,0 s | 632 a cada 4,0 s |
| E | 68 a cada 6,0 s | 439 a cada 3,6 s |
| R | 117 a cada 14,0 s | 1.185 a cada 7,2 s |
| Dash | 38 a cada 1,5 s | 160 a cada 0,6 s |

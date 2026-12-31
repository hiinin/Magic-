# Teste das builds no treino

Cada habilidade medida nos bonecos do treino, em dano por segundo lido do contador deles:
**sem estrela**, **cheia** (as 12 dela) e **cheia com o 6º ramo** (a marca ou reação também
cheia, 24 estrelas).

- **Um:** o boneco que fica sozinho. **Três:** os três juntos, somados.
- **Ataque:** ataca sem parar por 40 s.
- **Q, E, R e dash:** usa assim que volta (10, 8, 6 e 20 vezes), contando todo o dano desses usos.

Para medir de novo, veja o começo de `tools/test_builds.gd`.

## O que apareceu (31 de dezembro de 2026)

- **O 6º ramo soma em todas as 30 combinações**, sempre acima dos 15% da Harmonia.
- **Choque (Raio)** é o que mais soma num boneco só: a Q, a E e a R mais que dobram.
- **Supercondução (Tormenta)** é o que menos soma.
- **O maior número num boneco** é a R do Raio com Choque; **nos três**, a E do Raio com Choque.
- **Jaula Elétrica com Armadilha Rápida** puxa os três bonecos para o mesmo ponto, e os números de
  dano e as plaquinhas ficam uns em cima dos outros.

## Limites da medida

- As tabelas do 6º ramo e de classe por classe são sem a árvore de passivas (a da fonte); ela tem
  a própria seção.
- O mago ataca a uns 2 blocos do boneco; no grupo, mira o do meio. Os três ficam a 2,4 blocos um
  do outro, então explosão pequena só pega o do meio.
- O dash é usado sem parar, passando pelo boneco: é o teto dele, e numa partida rende menos.
- Os bonecos não fogem nem revidam. Cada golpe é usado sozinho: numa partida a marca rende para
  todos ao mesmo tempo.
- As estrelas de chance começam sempre no mesmo ponto, para a medida repetir igual.

## O quanto o 6º ramo soma

Antes → depois (quanto a mais). Encher a segunda habilidade também liga a **Harmonia (+15% de
dano)**, que já está nesses números: um ganho perto de +15% quer dizer que a marca em si não
somou nada ali.

### Um boneco

| Classe e 6º ramo | Ataque | Q | E | R | Dash |
|---|---|---|---|---|---|
| **Fogo** (Queimadura) | 150 → 254 (+69%) | 150 → 257 (+72%) | 186 → 293 (+58%) | 133 → 207 (+55%) | 310 → 462 (+49%) |
| **Raio** (Choque) | 223 → 373 (+67%) | 255 → 584 (+129%) | 314 → 661 (+111%) | 488 → 1.050 (+115%) | 304 → 502 (+65%) |
| **Gelo** (Congelamento) | 370 → 525 (+42%) | 269 → 407 (+51%) | 232 → 351 (+51%) | 64 → 91 (+43%) | 221 → 328 (+48%) |
| **Plasma** (Sobrecarga) | 147 → 249 (+69%) | 155 → 224 (+45%) | 97 → 157 (+61%) | 338 → 428 (+27%) | 346 → 524 (+51%) |
| **Fogo Verdadeiro** (Queima Gelada) | 92 → 168 (+83%) | 127 → 227 (+79%) | 104 → 187 (+80%) | 99 → 182 (+84%) | 215 → 342 (+59%) |
| **Tormenta** (Supercondução) | 139 → 208 (+50%) | 144 → 209 (+46%) | 128 → 169 (+32%) | 198 → 255 (+29%) | 225 → 364 (+62%) |

### Três bonecos

| Classe e 6º ramo | Ataque | Q | E | R | Dash |
|---|---|---|---|---|---|
| **Fogo** (Queimadura) | 443 → 772 (+74%) | 592 → 982 (+66%) | 691 → 1.098 (+59%) | 438 → 761 (+74%) | 646 → 1.117 (+73%) |
| **Raio** (Choque) | 487 → 865 (+77%) | 596 → 1.406 (+136%) | 842 → 1.780 (+111%) | 553 → 1.310 (+137%) | 512 → 904 (+77%) |
| **Gelo** (Congelamento) | 370 → 579 (+56%) | 559 → 1.144 (+105%) | 565 → 889 (+57%) | 226 → 416 (+84%) | 516 → 809 (+57%) |
| **Plasma** (Sobrecarga) | 319 → 840 (+163%) | 879 → 1.443 (+64%) | 461 → 960 (+108%) | 376 → 584 (+55%) | 736 → 1.533 (+108%) |
| **Fogo Verdadeiro** (Queima Gelada) | 92 → 274 (+198%) | 479 → 707 (+48%) | 447 → 670 (+50%) | 453 → 706 (+56%) | 433 → 697 (+61%) |
| **Tormenta** (Supercondução) | 388 → 613 (+58%) | 657 → 947 (+44%) | 431 → 706 (+64%) | 458 → 613 (+34%) | 533 → 923 (+73%) |

### Na média das cinco habilidades

| Classe | 6º ramo | Um boneco | Três bonecos |
|---|---|---|---|
| Fogo | Queimadura | +61% | +69% |
| Raio | Choque | +97% | +108% |
| Gelo | Congelamento | +47% | +72% |
| Plasma | Sobrecarga | +50% | +100% |
| Fogo Verdadeiro | Queima Gelada | +77% | +82% |
| Tormenta | Supercondução | +44% | +55% |

## Com a árvore de passivas cheia

As tabelas do 6º ramo são **sem** a árvore de passivas (a da fonte). Aqui ela entra toda no
máximo (os nós "em breve" ficam de fora), por cima da habilidade e do 6º ramo cheios. Ela só muda
o **ataque** e o **dash**: o Q, o E e o R deram o mesmo número, com menos de 2% de diferença.

Sem passivas → com passivas (quanto a mais):

### Um boneco, com passivas

| Classe | Ataque | Dash |
|---|---|---|
| **Fogo** | 254 → 416 (+64%) | 462 → 579 (+25%) |
| **Raio** | 373 → 716 (+92%) | 502 → 682 (+36%) |
| **Gelo** | 525 → 1.037 (+97%) | 328 → 444 (+35%) |
| **Plasma** | 249 → 406 (+63%) | 524 → 706 (+35%) |
| **Fogo Verdadeiro** | 168 → 262 (+55%) | 342 → 492 (+44%) |
| **Tormenta** | 208 → 369 (+77%) | 364 → 492 (+35%) |

### Três bonecos, com passivas

| Classe | Ataque | Dash |
|---|---|---|
| **Fogo** | 772 → 1.262 (+63%) | 1.117 → 1.278 (+14%) |
| **Raio** | 865 → 1.640 (+90%) | 904 → 1.119 (+24%) |
| **Gelo** | 579 → 1.091 (+88%) | 809 → 1.285 (+59%) |
| **Plasma** | 840 → 1.195 (+42%) | 1.533 → 1.929 (+26%) |
| **Fogo Verdadeiro** | 274 → 369 (+35%) | 697 → 1.024 (+47%) |
| **Tormenta** | 613 → 1.119 (+82%) | 923 → 1.632 (+77%) |

- **Ataque:** vem de Mãos Rápidas (+20% de cadência), Quinto Tiro e Tiro Duplo. No Fogo
  Verdadeiro o segundo tiro sai para trás, então ganha menos com o boneco só na frente.
- **Dash:** vem de Fôlego (recarrega 25% mais rápido) e dos 15 de dano do Passo Fantasma. O Dash
  Duplo guarda dois, mas não aumenta o dano de quem usa sem parar.

## Classe por classe

### Fogo

**Um boneco**

| Habilidade | Sem estrela | Cheia | Cheia + Queimadura | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 62 | 150 | 254 | 4,1× |
| Q | 16 | 150 | 257 | 16,2× |
| E | 30 | 186 | 293 | 9,7× |
| R | 18 | 133 | 207 | 11,7× |
| Dash | 40 | 310 | 462 | 11,5× |
| Só Queimadura | 62 | 133 | - | 2,1× |

**Três bonecos**

| Habilidade | Sem estrela | Cheia | Cheia + Queimadura | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 62 | 443 | 772 | 12,4× |
| Q | 48 | 592 | 982 | 20,6× |
| E | 90 | 691 | 1.098 | 12,2× |
| R | 53 | 438 | 761 | 14,4× |
| Dash | 47 | 646 | 1.117 | 23,6× |
| Só Queimadura | 62 | 303 | - | 4,9× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem estrela | Cheia | Cheia + Queimadura |
|---|---|---|---|
| Q | 96 a cada 6,0 s | 528 a cada 3,5 s | 910 a cada 3,5 s |
| E | 272 a cada 9,0 s | 1.175 a cada 6,3 s | 1.856 a cada 6,3 s |
| R | 352 a cada 20,0 s | 1.668 a cada 12,5 s | 2.590 a cada 12,5 s |
| Dash | 60 a cada 1,5 s | 194 a cada 0,6 s | 289 a cada 0,6 s |

### Raio

**Um boneco**

| Habilidade | Sem estrela | Cheia | Cheia + Choque | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 65 | 223 | 373 | 5,8× |
| Q | 15 | 255 | 584 | 38,7× |
| E | 16 | 314 | 661 | 40,6× |
| R | 30 | 488 | 1.050 | 35,2× |
| Dash | 23 | 304 | 502 | 21,8× |
| Só Choque | 65 | 98 | - | 1,5× |

**Três bonecos**

| Habilidade | Sem estrela | Cheia | Cheia + Choque | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 120 | 487 | 865 | 7,2× |
| Q | 27 | 596 | 1.406 | 51,7× |
| E | 35 | 842 | 1.780 | 51,3× |
| R | 31 | 553 | 1.310 | 41,7× |
| Dash | 29 | 512 | 904 | 31,5× |
| Só Choque | 120 | 210 | - | 1,8× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem estrela | Cheia | Cheia + Choque |
|---|---|---|---|
| Q | 76 a cada 5,0 s | 722 a cada 2,8 s | 1.181 a cada 2,0 s |
| E | 148 a cada 9,0 s | 1.193 a cada 3,8 s | 1.788 a cada 2,7 s |
| R | 595 a cada 20,0 s | 4.119 a cada 8,4 s | 6.696 a cada 6,4 s |
| Dash | 34 a cada 1,5 s | 194 a cada 0,6 s | 321 a cada 0,6 s |

### Gelo

**Um boneco**

| Habilidade | Sem estrela | Cheia | Cheia + Congelamento | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 64 | 370 | 525 | 8,2× |
| Q | 15 | 269 | 407 | 26,8× |
| E | 12 | 232 | 351 | 28,3× |
| R | 10 | 64 | 91 | 9,0× |
| Dash | 16 | 221 | 328 | 20,8× |
| Só Congelamento | 64 | 101 | - | 1,6× |

**Três bonecos**

| Habilidade | Sem estrela | Cheia | Cheia + Congelamento | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 64 | 370 | 579 | 9,0× |
| Q | 15 | 559 | 1.144 | 75,3× |
| E | 37 | 565 | 889 | 23,8× |
| R | 30 | 226 | 416 | 13,7× |
| Dash | 22 | 516 | 809 | 36,9× |
| Só Congelamento | 64 | 145 | - | 2,2× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem estrela | Cheia | Cheia + Congelamento |
|---|---|---|---|
| Q | 83 a cada 5,4 s | 687 a cada 2,5 s | 1.037 a cada 2,5 s |
| E | 112 a cada 9,0 s | 893 a cada 3,8 s | 1.351 a cada 3,8 s |
| R | 200 a cada 19,8 s | 818 a cada 12,9 s | 1.169 a cada 12,9 s |
| Dash | 24 a cada 1,5 s | 128 a cada 0,6 s | 190 a cada 0,6 s |

### Plasma

**Um boneco**

| Habilidade | Sem estrela | Cheia | Cheia + Sobrecarga | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 59 | 147 | 249 | 4,2× |
| Q | 20 | 155 | 224 | 11,3× |
| E | 14 | 97 | 157 | 11,6× |
| R | 34 | 338 | 428 | 12,6× |
| Dash | 41 | 346 | 524 | 12,7× |
| Só Sobrecarga | 59 | 115 | - | 2,0× |

**Três bonecos**

| Habilidade | Sem estrela | Cheia | Cheia + Sobrecarga | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 138 | 319 | 840 | 6,1× |
| Q | 31 | 879 | 1.443 | 46,3× |
| E | 41 | 461 | 960 | 23,7× |
| R | 34 | 376 | 584 | 17,1× |
| Dash | 49 | 736 | 1.533 | 31,0× |
| Só Sobrecarga | 138 | 501 | - | 3,6× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem estrela | Cheia | Cheia + Sobrecarga |
|---|---|---|---|
| Q | 120 a cada 6,0 s | 472 a cada 3,1 s | 722 a cada 3,2 s |
| E | 95 a cada 7,0 s | 480 a cada 4,9 s | 772 a cada 4,9 s |
| R | 410 a cada 12,0 s | 2.851 a cada 8,4 s | 3.611 a cada 8,4 s |
| Dash | 62 a cada 1,5 s | 217 a cada 0,6 s | 304 a cada 0,6 s |

### Fogo Verdadeiro

**Um boneco**

| Habilidade | Sem estrela | Cheia | Cheia + Queima Gelada | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 44 | 92 | 168 | 3,9× |
| Q | 22 | 127 | 227 | 10,1× |
| E | 24 | 104 | 187 | 8,0× |
| R | 16 | 99 | 182 | 11,4× |
| Dash | 35 | 215 | 342 | 9,7× |
| Só Queima Gelada | 44 | 94 | - | 2,2× |

**Três bonecos**

| Habilidade | Sem estrela | Cheia | Cheia + Queima Gelada | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 44 | 92 | 274 | 6,3× |
| Q | 67 | 479 | 707 | 10,5× |
| E | 24 | 447 | 670 | 28,5× |
| R | 48 | 453 | 706 | 14,7× |
| Dash | 45 | 433 | 697 | 15,5× |
| Só Queima Gelada | 44 | 188 | - | 4,3× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem estrela | Cheia | Cheia + Queima Gelada |
|---|---|---|---|
| Q | 142 a cada 6,3 s | 426 a cada 3,4 s | 711 a cada 3,1 s |
| E | 128 a cada 5,4 s | 394 a cada 3,8 s | 711 a cada 3,8 s |
| R | 173 a cada 10,8 s | 602 a cada 6,1 s | 1.106 a cada 6,1 s |
| Dash | 53 a cada 1,5 s | 149 a cada 0,7 s | 233 a cada 0,7 s |

### Tormenta

**Um boneco**

| Habilidade | Sem estrela | Cheia | Cheia + Supercondução | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 40 | 139 | 208 | 5,2× |
| Q | 12 | 144 | 209 | 17,0× |
| E | 11 | 128 | 169 | 15,1× |
| R | 8 | 198 | 255 | 30,7× |
| Dash | 25 | 225 | 364 | 14,6× |
| Só Supercondução | 40 | 80 | - | 2,0× |

**Três bonecos**

| Habilidade | Sem estrela | Cheia | Cheia + Supercondução | Do zero ao fim |
|---|---|---|---|---|
| Ataque | 61 | 388 | 613 | 10,0× |
| Q | 41 | 657 | 947 | 23,2× |
| E | 20 | 431 | 706 | 35,8× |
| R | 9 | 458 | 613 | 65,9× |
| Dash | 44 | 533 | 923 | 21,2× |
| Só Supercondução | 61 | 196 | - | 3,2× |

Dano de um uso, e de quanto em quanto tempo (um boneco):

| Habilidade | Sem estrela | Cheia | Cheia + Supercondução |
|---|---|---|---|
| Q | 99 a cada 8,0 s | 594 a cada 4,1 s | 866 a cada 4,1 s |
| E | 68 a cada 6,0 s | 450 a cada 3,5 s | 590 a cada 3,5 s |
| R | 117 a cada 14,0 s | 1.359 a cada 6,9 s | 1.748 a cada 6,9 s |
| Dash | 38 a cada 1,5 s | 146 a cada 0,7 s | 214 a cada 0,6 s |

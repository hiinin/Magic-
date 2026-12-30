class_name ElementCaster
extends Node
## Os elementos do mago: o ataque básico, as habilidades (Q, E, R) com recarga, o efeito no
## dash e os atributos que mudam. A classe escolhida no céu (`sky`) dá as seis habilidades; as
## estrelas mudam os números e os golpes delas. Filho do Player.
##
## Todo golpe pega a área em area_of() e o dano em damage_of() na hora de sair, os mesmos
## números que a árvore mostra (constellations.gd). O que uma estrela devolve ao mago (recarga,
## ritmo) entra por refund(), hurry() e Player.hasten().

const Sfx := preload("res://systems/audio/sfx.gd")
const ElementSky := preload("res://systems/elements/element_sky.gd")
const Constellations := preload("res://systems/elements/constellations.gd")
const TrueFire := preload("res://entities/spells/true_fire_spells.gd")
const Path := Constellations.Path

signal changed
signal message(text: String)
signal casted(id: StringName)
## Tentou usar uma habilidade sem mana para ela.
signal out_of_mana

const SLOTS: Array[StringName] = [&"q", &"e", &"r"]
const ACTIONS := {&"q": &"skill_q", &"e": &"skill_e", &"r": &"ultimate"}
const ATTACK := Elements.ATTACK
const DASH := Elements.DASH
const MARK := Elements.MARK

## O gesto de cada habilidade: crava o cajado (SLAM), empurra (THRUST) ou
## ergue os braços (CALL), e por quanto tempo segura a pose.
const GESTURES := {
	&"fogo_q": [MageModel.Gesture.SLAM, 0.16], &"fogo_e": [MageModel.Gesture.CALL, 0.25], &"fogo_r": [MageModel.Gesture.CALL, 0.9],
	&"gelo_q": [MageModel.Gesture.SLAM, 0.24], &"gelo_e": [MageModel.Gesture.CALL, 0.35], &"gelo_r": [MageModel.Gesture.SLAM, 1.1],
	&"raio_q": [MageModel.Gesture.CALL, 0.2], &"raio_e": [MageModel.Gesture.THRUST, 0.2], &"raio_r": [MageModel.Gesture.CALL, 2.1],
	&"plasma_raio": [MageModel.Gesture.CALL, 0.2], &"plasma_fogo": [MageModel.Gesture.SLAM, 0.22], &"plasma": [MageModel.Gesture.THRUST, 1.9],
	&"vapor_fogo": [MageModel.Gesture.SLAM, 0.22], &"vapor_gelo": [MageModel.Gesture.SLAM, 0.24], &"vapor": [MageModel.Gesture.CALL, 0.8],
	&"tormenta_gelo": [MageModel.Gesture.CALL, 0.3], &"tormenta_raio": [MageModel.Gesture.CALL, 0.2], &"tormenta": [MageModel.Gesture.THRUST, 0.45],
}
## De um uso para o outro, uma habilidade nunca recebe de volta mais que esta parte da recarga.
const MOST_REFUND := 0.4
## O quanto o ritmo do ataque pode crescer com os bônus de momento, somados.
const MOST_RUSH := 0.5
## Quanto demoram o golpe a mais e a magia que sai de novo.
const EXTRA_SHOT := 0.14
const AGAIN := 0.35

# O que as terceiras estrelas que mexem com o próprio mago valem.
const FURY_STEP := 0.025        # Fúria Elétrica: segundos por golpe...
const FURY_HITS := 8.0          # ...e quantos contam por segundo
const CHARGE_TIME := 1.0        # Cadência do Choque: vale até tanto depois do último golpe
const PULSE_STEP := 0.02        # Pulso Acelerado: por acerto, até o máximo; some em 1,2 s
const PULSE_MOST := 0.12
const COLD_HANDS := 0.15        # Mãos Geladas, por 2 s
const CORE := 0.18              # Núcleo Acelerado, por 1 s
const RESTLESS := 0.18          # Chama Inquieta, por 2 s
const OWN_GROUND := 0.45        # Patins de Gelo e Vento Quente: ataque...
const OWN_GROUND_SPEED := 0.3   # ...e velocidade
const DASH_BACK := 0.45         # Fôlego de Fogo e os dashes que voltam com a reação: segundos
const EARLY_THUNDER := 0.3      # Trovão Adiantado
const POWER_PLANT := 3.0        # Usina: quantas vezes mais rápido as outras recarregam
const FULL_EVERY := 5           # Golpe Cheio e Carga Dupla
const FINGER_EVERY := 4         # Dedo do Céu
const TRIDENT := 0.25           # dano dos dois raios do lado do Tridente Elétrico
const TWIN_DISC := 0.55         # dano de cada um dos Discos Gêmeos
const TWIN_VORTEX := 0.65       # e dos Vórtices Gêmeos
const TOUCH := 2.5              # dano de encostar em alguém no dash, em partes do rastro
const LIGHTNING_FORM := 1.5     # Forma de Raio: segundos
const WEB_ENDS := 3             # Teia Elétrica
const WEB_REACH := 9.0
const SECOND_COLD := 0.45       # Frente Fria: dano da segunda Nevasca
const GLASS := 0.15             # Vidro Fino: dano a mais no congelado, somado ao do gelo
const EARLY_REACTION := 0.65    # Faísca Solta, Fogo sem Descanso e Corrente Fria: a espera

## O corpo se arma por este tempo antes de a magia sair (Q e E; suprema R).
const WINDUP := 0.12
const WINDUP_ULTIMATE := 0.22

var player: Player
## O que o jogador acendeu. Mude por aqui; o resto se atualiza sozinho.
var sky := ElementSky.new()
## Os elementos ligados (0 a 2), na ordem em que foram escolhidos.
var elements: Array[StringName] = []

var _claimed := {}     # ações que mandam na tecla agora (veja claim)

var _cooldowns := {}
var _refunded := {}    # espaço -> segundos que já voltaram desde o último uso
var _rush := {}        # estrela -> [quanto encurta a espera do ataque, segundos que faltam]
var _shot := 0         # golpes já feitos: as fusões alternam as marcas por ele
var _attacks := 0      # ataques, sem contar os golpes a mais
var _slow_left := 0.0  # o feixe ainda está saindo
var _change: Node3D    # efeitos da última troca de elementos
var _fury := 0.0       # golpes que a Fúria Elétrica ainda aceita agora
var _charge := 0.0     # segundos em que o choque ainda apressa as recargas...
var _charge_pace := 0.0  # ...e quanto (0.2 = 20% mais rápido)
var _grounded := false # Aterramento: já devolveu neste dash
var _wire: Array[Vector3] = []   # Curto-circuito: o rastro do dash anterior
var _ends: Array[Vector3] = []   # Teia Elétrica: onde os últimos dashes terminaram


func _init() -> void:
	sky.changed.connect(_on_sky_changed)
	sky.message.connect(func(text: String) -> void: message.emit(text))


func _ready() -> void:
	_apply()


## O mago saiu do mundo: as estrelas dele deixam de valer.
func _exit_tree() -> void:
	if Combat.mage == self:
		Combat.mage = null
		Combat.stars = {}
		Combat.fusion = &""
		Combat.damage_mult = 1.0


## A estrela está acesa e valendo?
func on(star: StringName) -> bool:
	return Combat.on(star)


## O portão e a deusa dividem a tecla com uma habilidade: com `held`, apertar a tecla
## de `action` é só para eles, nada de magia.
func claim(action: StringName, held: bool) -> void:
	if held:
		_claimed[action] = true
	else:
		_claimed.erase(action)


func is_pure() -> bool:
	return elements.size() == 1


## A classe de agora: um elemento, uma fusão ou &"" (mana pura).
func class_id() -> StringName:
	return sky.class_id()


func fusion() -> StringName:
	return class_id() if elements.size() == 2 else &""


## Estrelas acesas num caminho de uma habilidade da classe de agora.
func level(slot: StringName, path: Path) -> int:
	return sky.level(class_id(), slot, path)


## Tamanho da área de um golpe (ATTACK, DASH, MARK ou o espaço da habilidade). 1 = normal.
func area_of(slot: StringName) -> float:
	if elements.is_empty():
		return Combat.area_mult
	return Combat.area_mult * Constellations.area_mult(class_id(), slot, level(slot, Path.AREA))


## Dano de um golpe com as estrelas dele. O bônus da classe entra em Combat.hit.
func damage_of(slot: StringName) -> float:
	return Constellations.damage(class_id(), slot) * (1.0 + Constellations.gain(class_id(), slot, Path.POWER, level(slot, Path.POWER)))


## Recarga cheia de uma habilidade, em segundos.
func cooldown_of(slot: StringName) -> float:
	return Constellations.seconds(class_id(), slot, level(slot, Path.RATE))


## Quanto ela gasta de mana.
func mana_of(slot: StringName) -> float:
	return Constellations.mana(class_id(), slot, level(slot, Path.RATE))


## A chance do caminho Efeito: um golpe a mais, um dash de graça, uma magia que sai de novo.
func lucky(slot: StringName) -> bool:
	return not elements.is_empty() and Combat.lucky(slot, Constellations.gain(class_id(), slot, Path.EFFECT, level(slot, Path.EFFECT)))


## Liga de uma vez as classes pedidas, sem estrela nenhuma. Para testes e ferramentas.
func set_elements(list: Array) -> void:
	var clean: Array[StringName] = []
	for id: StringName in list:
		if id in Elements.ORDER and not id in clean and clean.size() < 2:
			clean.append(id)
	sky.fill(clean)


func _on_sky_changed() -> void:
	var before := elements
	elements = sky.elements()
	if elements != before:
		_cooldowns.clear()
		_refunded.clear()
		_rush.clear()
		_wire.clear()
		_ends.clear()
		_shot = 0
		_attacks = 0
		# o Fogo Verdadeiro é uma cor só, a dele; as outras fusões alternam as duas
		player.set_trail_colors([Elements.VAPOR] if fusion() == Elements.VAPOR else elements)
		player.model.set_elements(elements)
	_apply()
	if elements != before:
		_transform_fx()
	changed.emit()


## Passa ao combate os números da classe e das marcas, já com as estrelas.
func _apply() -> void:
	var id := class_id()
	Combat.mage = self
	Combat.stars = sky.awake_set()
	Combat.fusion = fusion()
	Combat.damage_mult = (1.0 + Constellations.bonus(id, &"dano")) * (1.0 + sky.harmony() / 100.0)
	Combat.mark_area = area_of(MARK)
	Combat.mark_reach.clear()
	Combat.mark_luck.clear()
	_charge_pace = 0.0
	for owner_id: StringName in elements + ([id] if id in Elements.FUSIONS else []):
		var lit := sky.levels(owner_id, MARK)
		Combat.mark_reach[owner_id] = Constellations.reach(owner_id, lit[Path.AREA])
		Combat.mark_luck[owner_id] = Constellations.gain(owner_id, MARK, Path.EFFECT, lit[Path.EFFECT])
		var strong := 1.0 + Constellations.gain(owner_id, MARK, Path.POWER, lit[Path.POWER])
		var time := Constellations.seconds(owner_id, MARK, lit[Path.RATE])
		var base := Constellations.damage(owner_id, MARK)
		match owner_id:
			Elements.FOGO:
				Combat.burn_tick = time
				Combat.burn_power = base * strong
				Combat.burn_cap = 7 if on(&"fogo/coracao") else 5
			Elements.GELO:
				Combat.freeze_time = time
				Combat.freeze_bonus = base / 100.0 * strong + (GLASS if on(&"gelo/vidro") else 0.0)
				Combat.chill_to_freeze = 2 if on(&"gelo/era") else 3
			Elements.RAIO:
				_charge_pace = Constellations.gain(owner_id, MARK, Path.RATE, lit[Path.RATE])
				Combat.shock_bonus = base / 100.0 * strong
			_:
				var early := on(&"plasma/faisca") or on(&"vapor/descanso") or on(&"tormenta/corrente")
				Combat.reaction_wait = time * (EARLY_REACTION if early else 1.0)
				Combat.reaction_pace = Combat.reaction_wait / Constellations.seconds(owner_id, MARK, 0)
				Combat.reaction_power = strong
	refresh_stats()


## Velocidade, dash, ataque, vida e mana: a classe dá a base e a árvore básica soma.
func refresh_stats() -> void:
	var talents := player.talents
	var own_ground := _rush.has(&"gelo/patins") or _rush.has(&"vapor/vento")
	player.speed = player.base_speed * (1.0 + Constellations.bonus(class_id(), &"velocidade")
			+ (OWN_GROUND_SPEED if own_ground else 0.0)) * talents.speed_mult()
	player.dash_cooldown = talents.dash_cooldown(player.base_dash_cooldown if elements.is_empty() else cooldown_of(DASH))
	player.attack_interval = attack_interval() / talents.rate_mult()
	player.reach_mult = talents.reach_mult()
	player.attack_range = player.base_attack_range * player.reach_mult
	player.set_limits(roundi(player.base_max_health * talents.life_mult()), player.base_max_mana * talents.mana_mult())


## Tempo entre ataques, com as estrelas e os bônus de momento.
func attack_interval() -> float:
	if elements.is_empty():
		return player.base_attack_interval
	var rush := 0.0
	for star: StringName in _rush:
		rush += _rush[star][0]
	return cooldown_of(ATTACK) * (1.0 - minf(MOST_RUSH, rush))


# ---------------------------------------------------------------- o que as estrelas devolvem

## Devolve `seconds` da recarga de uma habilidade, até MOST_REFUND dela por uso.
func refund(slot: StringName, seconds: float) -> void:
	_refunded[slot] = _refunded.get(slot, 0.0) + _advance(slot, minf(seconds, cooldown_of(slot) * MOST_REFUND - _refunded.get(slot, 0.0)))


## Adianta a recarga de uma habilidade, e a mana dela volta na mesma medida. Devolve quantos
## segundos foram.
func _advance(slot: StringName, seconds: float) -> float:
	var id := skill_id(slot)
	var back := maxf(0.0, minf(seconds, cooldown_left(id)))
	if back > 0.0:
		_cooldowns[id] -= back
		player.mana += mana_of(slot) * back / cooldown_of(slot)
	return back


## Ataques mais rápidos por `time` segundos: 0.2 = 20% menos espera. Cada estrela conta uma vez.
func hurry(star: StringName, part: float, time: float) -> void:
	var same: bool = _rush.has(star) and _rush[star][0] == part
	_rush[star] = [part, time]
	if not same:
		refresh_stats()


## Pulso Acelerado: mais um acerto em quem está em choque.
func pulse() -> void:
	var now: float = _rush[&"raio/pulso"][0] if _rush.has(&"raio/pulso") else 0.0
	hurry(&"raio/pulso", minf(PULSE_MOST, now + PULSE_STEP), 1.2)


## Alguém congelou (Mãos Geladas).
func froze() -> void:
	hurry(&"gelo/maos", COLD_HANDS, 2.0)


## Uma reação da fusão estourou em alguém.
func reacted() -> void:
	if on(&"plasma/nucleo"):
		hurry(&"plasma/nucleo", CORE, 1.0)
	if on(&"vapor/inquieta"):
		hurry(&"vapor/inquieta", RESTLESS, 2.0)
	if on(&"plasma/religar") or on(&"vapor/cinza") or on(&"tormenta/cauda"):
		player.refund_dash(DASH_BACK)
	if on(&"tormenta/adiantado"):
		refund(&"e", EARLY_THUNDER)


## Explosão de transformação em volta do mago: um golpe de cada elemento e, na
## fusão, o dos dois juntos.
func _transform_fx() -> void:
	# com a árvore aberta o jogo está parado: só a última troca aparece ao voltar
	if is_instance_valid(_change):
		_change.queue_free()
	var world := Node3D.new()
	_change = world
	player.get_parent().add_child(world)
	get_tree().create_timer(2.0, false).timeout.connect(world.queue_free)
	var pos := ElementFx.on_floor(player.global_position)
	var last: StringName = &"mana" if elements.is_empty() else (fusion() if elements.size() == 2 else elements[0])
	if elements.is_empty():
		for p in SheetFx.ring(pos + Vector3.UP * 0.6, 0.6, 1.0):
			SheetFx.play(world, &"mana_estalo", p, {stand = 0.0, delay = randf() * 0.1})
	for i in elements.size():
		# na fusão cada elemento ocupa metade da volta
		var ring := SheetFx.ring(pos, 0.95, 0.75)
		var half := PackedVector3Array()
		for k in ring.size():
			if elements.size() == 1 or k % 2 == i:
				half.append(ring[k])
		match elements[i]:
			Elements.FOGO: SheetFx.many(world, &"fogo_labareda", half)
			Elements.GELO: SheetFx.stakes(world, &"gelo_estaca_p", half, SheetFx.outward(pos, half), {time = 0.25})
			Elements.RAIO:
				SheetFx.play(world, &"raio_queda", pos, {bias = 0.6})
				for p in half:
					SheetFx.play(world, &"raio_estalo", p + Vector3.UP * 0.4, {stand = 0.0, delay = randf() * 0.12})
	if elements.size() == 2:
		SheetFx.play(world, StringName(String(last) + "_explosao_p"), pos,
				{delay = 0.14, bias = -0.3})
	ElementFx.shockwave(world, pos, 1.6, last, 0.4)
	# espera a árvore fechar, junto com o desenho
	ElementFx.after(world, 0.01, func() -> void: Sfx.play(StringName("transforma/" + last)))
	ElementFx.light(world, pos + Vector3.UP * 1.2, Elements.color(last), 6.0, 6.0, 0.6)
	PixelCamera.shake(2.0, 0.2)


# ---------------------------------------------------------------- ataque

## De quem é o ataque: um elemento, uma fusão ou &"mana".
func attack_id() -> StringName:
	return &"mana" if elements.is_empty() else class_id()


## Nome do ataque básico de agora.
func attack_name() -> String:
	return "Mana" if elements.is_empty() else Constellations.skill_of(class_id(), ATTACK).name


## Nome do rastro que o dash deixa agora.
func dash_name() -> String:
	return "" if elements.is_empty() else Constellations.skill_of(class_id(), DASH).name


## Ataque básico com elemento. Devolve o projétil, ou null para os que não
## são projétil (raio, chama em cone, disco). `power` multiplica o dano (tiro
## forte ou segundo tiro) e `gesture` = o corpo faz o golpe.
func basic_attack(dir: Vector3, power := 1.0, gesture := true) -> ManaBolt:
	var world: Node3D = player.get_parent()
	var origin := ElementFx.on_floor(player.global_position)
	var area := area_of(ATTACK) * (Player.MageTalents.STRONG_AREA if power > 1.0 else 1.0)
	var damage := damage_of(ATTACK) * power
	var id := class_id()
	var shot := _shot
	_shot += 1
	if gesture:
		_attacks += 1
		# na fusão os dois cajados batem juntos
		player.model.cast(0 if id in Elements.FUSIONS else -1)
	Sfx.play(StringName("ataque/" + id), 0.0 if gesture else -5.0, 1.0 if gesture else 1.12)
	var muzzle := origin + Vector3.UP * (player.attack_height + 0.15) + dir * 0.55
	match id:
		Elements.PLASMA:
			return _launch(PlasmaSpells.attack(world, player.model, origin + Vector3.UP * (player.attack_height + 0.1) + dir * 0.7,
					dir, shot, area, damage, _every(&"plasma/carga", FULL_EVERY, gesture)), dir)
		Elements.VAPOR:
			TrueFire.attack(world, player, dir, shot, area, damage)
			if on(&"vapor/jato"):
				TrueFire.attack(world, player, -dir, shot, area, damage)
		Elements.TORMENTA:
			var twin := on(&"tormenta/discos")
			for angle: float in ([0.22, -0.22] if twin else [0.0]):
				TempestSpells.attack(world, player, dir.rotated(Vector3.UP, angle), area, damage * (TWIN_DISC if twin else 1.0))
		Elements.RAIO:
			MagicFx.muzzle(world, muzzle, id)
			StormSpells.attack(world, player.model.staff_tip(), origin, dir, player.attack_range, damage,
					6 if on(&"raio/mais") else 2 + Constellations.more_targets(id, ATTACK, level(ATTACK, Path.AREA)), area, _every(&"raio/ceu", FINGER_EVERY, gesture))
			if on(&"raio/tridente"):
				for angle: float in [0.38, -0.38]:
					StormSpells.attack(world, player.model.staff_tip(), origin, dir.rotated(Vector3.UP, angle),
							player.attack_range, damage * TRIDENT, 1, area)
		Elements.FOGO:
			MagicFx.muzzle(world, muzzle, id)
			return _launch(FireSpells.ball(world, dir, area, damage, _every(&"fogo/cheio", FULL_EVERY, gesture)), dir)
		Elements.GELO:
			MagicFx.muzzle(world, muzzle, id)
			var last: ElementBolt
			for lance in FrostSpells.lances(dir, player.attack_range, area, damage):
				last = _launch(lance, lance.direction)
			return last
	return null


## A estrela está acesa e este é o ataque da vez (1 a cada `times`)?
func _every(star: StringName, times: int, counts: bool) -> bool:
	return counts and _attacks % times == 0 and on(star)


## Põe um projétil no mundo, saindo do mago.
func _launch(bolt: ElementBolt, dir: Vector3) -> ElementBolt:
	var world: Node3D = player.get_parent()
	bolt.direction = dir
	if bolt.blast > 0.0:
		bolt.max_distance = player.attack_range
	bolt.exclude.append(player.get_rid())
	bolt.position = world.to_local(ElementFx.on_floor(player.global_position) + Vector3.UP * player.attack_height)
	world.add_child(bolt)
	return bolt


# ---------------------------------------------------------------- habilidades

## Id da habilidade de um espaço (&"q", &"e", &"r"), ou &"" sem elemento.
func skill_id(slot: StringName) -> StringName:
	return &"" if elements.is_empty() else Elements.skill_id(class_id(), slot)


func cooldown_left(id: StringName) -> float:
	return _cooldowns.get(id, 0.0)


func has_mana(slot: StringName) -> bool:
	return player.mana >= mana_of(slot)


## Zera as recargas e enche a mana. Para testes e ferramentas.
func refresh() -> void:
	_cooldowns.clear()
	_refunded.clear()
	player.mana = player.max_mana


func try_cast(slot: StringName) -> bool:
	var id := skill_id(slot)
	if id == &"" or cooldown_left(id) > 0.0:
		Sfx.play(&"ui/negado", -6.0)
		return false
	if not has_mana(slot):
		Sfx.play(&"ui/sem_mana")
		out_of_mana.emit()
		return false
	player.mana -= mana_of(slot)
	player.break_rest()
	_cooldowns[id] = cooldown_of(slot)
	_refunded[slot] = 0.0
	var windup := WINDUP_ULTIMATE if slot == &"r" else WINDUP
	var used := elements
	player.face_aim(player.aim_direction())
	player.plant(windup + 0.12)
	player.model.skill(GESTURES[id][0], windup, GESTURES[id][1])
	# o ar é sugado para o cajado; na suprema o resto do mundo se cala
	Sfx.play(&"corpo/succao_suprema" if slot == &"r" else &"corpo/succao")
	if slot == &"r":
		Sfx.hush(windup + 0.05)
	var again := lucky(slot)
	ElementFx.after(self, windup, func() -> void:
		if elements != used:  # trocou de elemento no meio: a magia se perde
			return
		_cast(slot)
		if again:  # sai de novo; o feixe espera o primeiro acabar
			ElementFx.after(self, PlasmaSpells.beam_time() if id == Elements.PLASMA else AGAIN, func() -> void:
				if elements == used:
					_cast(slot)))
	casted.emit(id)
	return true


func _cast(slot: StringName) -> void:
	var world: Node3D = player.get_parent()
	var center := ElementFx.on_floor(player.global_position)
	var dir := player.aim_direction()
	var area := area_of(slot)
	var damage := damage_of(slot)
	var id := skill_id(slot)
	player.face_aim(dir)
	player.model.strike()
	match id:
		&"fogo_q": FireSpells.nova(world, center, area, damage)
		&"fogo_e": FireSpells.wall(world, player.aim_point(7.0), dir, area, damage)
		&"fogo_r": FireSpells.meteor(world, player.aim_point(8.0), area, dir, damage)
		&"gelo_q": FrostSpells.spikes(world, center, dir, area, damage)
		&"gelo_e":
			FrostSpells.blizzard(world, player.aim_point(8.0), area, dir, damage)
			if on(&"gelo/frente"):
				FrostSpells.blizzard(world, center, area, dir, damage * SECOND_COLD)
		&"gelo_r": FrostSpells.absolute_zero(world, center, area, damage)
		&"raio_q": StormSpells.discharge(world, player.aim_point(8.0), area, damage)
		&"raio_e": StormSpells.orb(world, center, dir, area, damage, player if on(&"raio/guardia") else null)
		&"raio_r": StormSpells.judgment(world, center, area, damage, player if on(&"raio/olho") else null)
		&"plasma_raio": PlasmaSpells.ember_bolt(world, player.aim_point(8.0), dir, area, damage)
		&"plasma_fogo": PlasmaSpells.crown(world, player, center, area, damage)
		&"plasma":
			PlasmaSpells.beam(world, player, area, damage)
			_slow_left = PlasmaSpells.beam_time()
			player.move_mult = 0.4
		&"vapor_fogo": TrueFire.nova(world, center, area, damage)
		&"vapor_gelo": TrueFire.spikes(world, center, dir, area, damage)
		&"vapor": TrueFire.pyre(world, player.aim_point(8.0), dir, area, damage)
		&"tormenta_gelo": TempestSpells.cage(world, player.aim_point(8.0), center, area, damage)
		&"tormenta_raio": TempestSpells.frozen_thunder(world, player.aim_point(8.0), dir, area, damage)
		&"tormenta":
			var eye := on(&"tormenta/furacao")
			var twin := on(&"tormenta/gemeos")
			for angle: float in ([0.35, -0.35] if twin else [0.0]):
				var way := dir.rotated(Vector3.UP, angle)
				var strength := damage * (TWIN_VORTEX if twin else 1.0)
				if eye:  # parado na mira; em dupla, um de cada lado dela
					TempestSpells.vortex(world, player.aim_point(8.0) + way.cross(Vector3.UP) * angle * 4.0, Vector3.ZERO, area * 1.2, strength)
				else:
					TempestSpells.vortex(world, center, way, area, strength)
	_impact(world, center, dir, id)


## O que o próprio mago sente quando a magia sai: tranco na tela, clarão e o
## chão respondendo. A suprema (R) bate mais forte.
func _impact(world: Node3D, center: Vector3, dir: Vector3, id: StringName) -> void:
	var element := Elements.of_skill(id)
	var power := 1.6 if id == skill_id(&"r") else 1.0
	ElementFx.light(world, center + Vector3.UP * 0.9, Elements.color(element), 5.0 * power, 4.5, 0.25)
	match GESTURES[id][0]:
		MageModel.Gesture.SLAM:
			Sfx.play(&"corpo/crava")
			PixelCamera.push(Vector3.DOWN, 5.0 * power)
			ElementFx.shockwave(world, center, 1.5 * power, element, 0.28, 0.24)
			_debris(world, center, Vector3.UP, 16)
		MageModel.Gesture.THRUST:
			Sfx.play(&"corpo/empurra")
			PixelCamera.push(dir, 5.0 * power)
			ElementFx.shockwave(world, center, 1.0, element, 0.25)
			_debris(world, center, Vector3.UP * 0.5 - dir, 12)
		_:
			Sfx.play(&"corpo/ergue")
			PixelCamera.push(Vector3.UP, 4.0 * power)
			ElementFx.shockwave(world, center, 1.2 * power, element, 0.3)
			_debris(world, center, Vector3.UP, 10)


## Pedrinhas e poeira que pulam dos pés do mago.
func _debris(world: Node3D, center: Vector3, dir: Vector3, amount: int) -> void:
	var p := ElementFx.particles([Color("b08a68"), Color("7a5a44"), Color("5a4234")], amount, 0.5, 0.12, ElementFx.Shape.DOT, 0.8)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = dir
	p.spread = 55.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -11.0, 0)
	ElementFx.shrink(p, 1.0, 0.3)
	ElementFx.puff(world, center + Vector3.UP * 0.1, p)


# ---------------------------------------------------------------- dash

## O dash atravessa os inimigos?
func dash_passes() -> bool:
	return [&"fogo/folego", &"fogo/pele", &"fogo/cometa", &"raio/aterramento", &"raio/forma", &"plasma/nuclear"].any(on)


## O dash vai começar.
func dash_started() -> void:
	_grounded = false


## O dash (ou a Forma de Raio) passou por alguém. Uma vez por dash em cada um.
func dash_through(target: Node3D, dir: Vector3) -> void:
	if elements.is_empty():
		return
	var st := Combat.status(target)
	var touch := damage_of(DASH) * TOUCH
	var mark := elements[0]
	if on(&"fogo/folego"):
		player.refund_dash(DASH_BACK)
	if on(&"fogo/pele"):
		Combat.hit(target, touch, mark, dir)
		st.apply(Elements.FOGO, Combat.burn_cap)
	if on(&"raio/aterramento") and st.shock > 0.0 and not _grounded:
		_grounded = true
		player.refund_dash(player.dash_cooldown * 0.5)
		StormSpells.spark(player.get_parent(), target.global_position + Vector3.UP * 0.8, Elements.RAIO)
	if on(&"raio/forma"):
		Combat.hit(target, touch, mark, dir)
		StormSpells.spark(player.get_parent(), target.global_position + Vector3.UP * 0.8, Elements.RAIO)
	if on(&"plasma/nuclear"):
		Combat.hit(target, touch, mark, dir, false)
		st.react()


## O dash terminou: deixa o rastro da classe e o golpe da estrela, se houver.
func dash_finished(from: Vector3, to: Vector3) -> void:
	if elements.is_empty():
		return
	var world := player.get_parent()
	var area := area_of(DASH)
	var damage := damage_of(DASH)
	match class_id():
		Elements.FOGO:
			if on(&"fogo/chegada"):
				FireSpells.dash_burst(world, to, area, damage)
			if on(&"fogo/cometa"):
				FireSpells.comet(world, to, area, damage)
			else:
				FireSpells.dash_trail(world, from, to, area, damage)
		Elements.GELO:
			if on(&"gelo/freada"):
				FrostSpells.dash_brake(world, to, area, damage)
			if on(&"gelo/avalanche"):
				FrostSpells.snow_wave(world, from, to, area, damage, Elements.GELO)
			FrostSpells.dash_trail(world, from, to, area, damage)
		Elements.RAIO:
			if on(&"raio/chegada"):
				StormSpells.dash_strike(world, to, area, damage)
			if on(&"raio/forma"):
				player.pass_through(LIGHTNING_FORM)
			StormSpells.dash_trail(world, from, to, area, damage)
		Elements.PLASMA:
			if on(&"plasma/curto") and not _wire.is_empty():
				PlasmaSpells.short_circuit(world, _wire[0], _wire[1], area, damage)
			_wire = [from, to]
			PlasmaSpells.dash_trail(world, from, to, area, damage)
		Elements.VAPOR:
			if on(&"vapor/estatua"):
				TrueFire.statue(world, from, area, damage)
				TrueFire.statue(world, to, area, damage)
			TrueFire.dash_trail(world, from, to, area, damage)
		Elements.TORMENTA:
			if on(&"tormenta/crista"):
				FrostSpells.snow_wave(world, from, to, area, damage, Elements.TORMENTA)
			if on(&"tormenta/teia"):
				_ends.append(to)
				_ends = _ends.slice(-WEB_ENDS).filter(func(p: Vector3) -> bool: return p.distance_to(to) <= WEB_REACH)
				if _ends.size() > 1:
					TempestSpells.web(world, _ends, area, damage)
			TempestSpells.dash_trail(world, from, to, area, damage)


## O choque alimenta as magias: enquanto o mago acerta alguém em choque, a Cadência dele apressa
## as recargas. Com a Fúria Elétrica, cada golpe desses ainda adianta mais um pouco, até um limite
## por segundo (a Tempestade sozinha acerta dezenas).
func _feed_shock(delta: float) -> void:
	var hits := Combat.shocked_hits
	Combat.shocked_hits = 0
	_charge = CHARGE_TIME if hits > 0 else maxf(0.0, _charge - delta)
	var back := delta * _charge_pace if _charge > 0.0 else 0.0
	_fury = minf(FURY_HITS, _fury + FURY_HITS * delta)
	if on(&"raio/furia"):
		var fed := minf(floorf(_fury), hits)
		_fury -= fed
		back += fed * FURY_STEP
	if back > 0.0:
		for slot: StringName in SLOTS:
			_advance(slot, back)


func _process(delta: float) -> void:
	var beaming := _slow_left > 0.0
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
	if beaming and on(&"plasma/usina"):
		for slot: StringName in [&"q", &"e"]:
			_advance(slot, delta * (POWER_PLANT - 1.0))
	_feed_shock(delta)
	_feel_ground()
	_tire(delta)
	if beaming:
		player.break_rest()  # o feixe ainda está saindo
		_slow_left -= delta
		if _slow_left <= 0.0:
			player.move_mult = 1.0
	if _claimed.keys().any(func(action: StringName) -> bool: return Input.is_action_just_pressed(action)):
		return
	for slot: StringName in SLOTS:
		if Input.is_action_just_pressed(ACTIONS[slot]):
			try_cast(slot)


## Os bônus de momento acabam sozinhos.
func _tire(delta: float) -> void:
	for star: StringName in _rush.keys():
		_rush[star][1] -= delta
		if _rush[star][1] <= 0.0:
			_rush.erase(star)
			refresh_stats()


## Patins de Gelo e Vento Quente: valem enquanto o mago pisa no próprio chão.
func _feel_ground() -> void:
	for star: StringName in [&"gelo/patins", &"vapor/vento"]:
		if on(star) and SpellZone.under(player, player.global_position, class_id()):
			hurry(star, OWN_GROUND, 0.2)


## Há alguém congelado? (Sopro Frio)
func anyone_frozen() -> bool:
	return Combat.targets(player).any(func(t: Node3D) -> bool: return Combat.status(t).frozen > 0.0)

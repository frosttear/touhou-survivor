extends Node2D

signal audio_cue(key, pitch)
var hit_stop := 0.0
var finish_text := ""
var shake_enabled := true
var full_effects := true


func cue(key, pitch = 1.0):
	audio_cue.emit(key, pitch)


func impact():
	hit_stop = 0.05
	flash = 0.32
	cue("hurt")
	effect(player, player, Color("ff637d"), 100, 0.29)


const Patterns = preload("res://spell_patterns.gd")
const Field = preload("res://addons/danmaku/field.gd")
const SEEK_RANGE := 290.0
const SEEK_CONE := 75.0 * PI / 180.0
const TURN_RATE := 5.2
const LAUNCH_DELAY := 0.06
const STANDARD_AREA := Rect2(20, 20, 944, 680)
var AREA := STANDARD_AREA:
	set(value):
		AREA = value
		field.bounds_cast = value
const BOSS_AT := 65.0
const MAX_BOSS := 1820.0
# Stable, unique marks for assistance, in the same order as CARDS.
const MARKS = "扇火时斩偶冰枪蝶爪狐月箭波花渡镜日轮心塔莲拳槌逆雷门竹舞"
const CARDS = [
	"境界之扇",
	"红莲阵",
	"时之怀表",
	"半灵反击",
	"人偶援护",
	"冰晶屏障",
	"夜之枪",
	"返魂蝶",
	"飞猫爪",
	"天狐阵",
	"永远之月",
	"银箭",
	"月兔幻波",
	"花田日轮",
	"彼岸渡船",
	"净颇梨镜",
	"地底烈日",
	"火车轮",
	"读心之眼",
	"宝塔光",
	"明莲华",
	"云山拳",
	"万宝槌",
	"逆行矢",
	"雷鸣鼓",
	"后户之门",
	"竹叶舞",
	"茗荷舞"
]
const ALLIES = [
	"八云紫",
	"帕秋莉",
	"十六夜咲夜",
	"魂魄妖梦",
	"爱丽丝",
	"琪露诺",
	"蕾米莉亚",
	"幽幽子",
	"橙",
	"八云蓝",
	"辉夜",
	"永琳",
	"铃仙",
	"幽香",
	"小町",
	"映姬",
	"阿空",
	"阿燐",
	"觉",
	"星",
	"白莲",
	"一轮",
	"针妙丸",
	"正邪",
	"雷鼓",
	"隐岐奈",
	"里乃",
	"舞"
]
const MAX_AID_LEVEL = 3
const AID_STAGES = ["初鸣", "共鸣", "极意"]
const MASTERY_HELP = [
	"侧翼激光追加纵向贯穿",
	"火圈消退时追加爆炸",
	"消弹后外围时停0.75秒",
	"反击留下残影再斩两次",
	"双人偶间的丝线持续攻击",
	"解冻时射出十六枚冰晶",
]
const HELP = [
	["每 3 秒从侧翼发射激光", "激光伤害提高至 90", "与红莲阵联动可引燃目标"],
	["每 4 秒在最近的敌人脚下布阵", "火圈伤害翻倍，范围扩大", "与境界之扇联动可额外布阵"],
	["每 5 秒消外围弹，留擦弹圈", "间隔缩至 3 秒，半径增大", "每消除 1 发回复 2 点灵力"],
	["每 5 次擦弹追加一道斩击", "只需 3 次擦弹，斩击更强", "斩击命中全场敌人"],
	["随行人偶发射近距诱导星弹", "召唤第二只随行人偶", "与红莲阵联动，命中可布阵"],
	["每 5 秒冻结全场敌弹 1 秒", "冻结延长至 1.6 秒", "与时之怀表联动，解冻时碎冰"],
	["每3秒贯穿最近敌人", "伤害提升至84", "初鸣伤害 42"],
	["每4秒炸开近敌周围一圈", "伤害提升至110", "初鸣伤害 55"],
	["每2秒连击最多三名敌人", "伤害提升至46", "初鸣伤害 23"],
	["每4秒横扫近敌所在一行", "伤害提升至96", "初鸣伤害 48"],
	["每3秒命中并回复灵力", "伤害提升至56", "初鸣伤害 28 · 灵力 +3"],
	["每3秒贯穿最近敌人", "伤害提升至84", "初鸣伤害 42"],
	["每4秒横扫近敌所在一行", "伤害提升至96", "初鸣伤害 48"],
	["每4秒炸开近敌周围一圈", "伤害提升至110", "初鸣伤害 55"],
	["每2秒连击最多三名敌人", "伤害提升至46", "初鸣伤害 23"],
	["每3秒贯穿最近敌人", "伤害提升至84", "初鸣伤害 42"],
	["每4秒炸开近敌周围一圈", "伤害提升至110", "初鸣伤害 55"],
	["每4秒横扫近敌所在一行", "伤害提升至96", "初鸣伤害 48"],
	["每3秒命中并回复灵力", "伤害提升至56", "初鸣伤害 28 · 灵力 +3"],
	["每3秒贯穿最近敌人", "伤害提升至84", "初鸣伤害 42"],
	["每3秒命中并回复灵力", "伤害提升至56", "初鸣伤害 28 · 灵力 +3"],
	["每4秒炸开近敌周围一圈", "伤害提升至110", "初鸣伤害 55"],
	["每4秒炸开近敌周围一圈", "伤害提升至110", "初鸣伤害 55"],
	["每2秒连击最多三名敌人", "伤害提升至46", "初鸣伤害 23"],
	["每4秒横扫近敌所在一行", "伤害提升至96", "初鸣伤害 48"],
	["每3秒贯穿最近敌人", "伤害提升至84", "初鸣伤害 42"],
	["每3秒命中并回复灵力", "伤害提升至56", "初鸣伤害 28 · 灵力 +3"],
	["每2秒连击最多三名敌人", "伤害提升至46", "初鸣伤害 23"]
]
const RANKS = ["C", "B", "A", "S", "SS", "SSS"]
const HUES = [
	Color("d5a0ff"),
	Color("ff966d"),
	Color("86efff"),
	Color("95ffcf"),
	Color("ffda77"),
	Color("76dbff"),
	Color("ff8f8f"),
	Color("8fb0ff"),
	Color("d0ff8f"),
	Color("ff8ff1"),
	Color("8fffec"),
	Color("ffcb8f"),
	Color("ab8fff"),
	Color("94ff8f"),
	Color("ff8fb4"),
	Color("8fd5ff"),
	Color("f6ff8f"),
	Color("e78fff"),
	Color("8fffc6"),
	Color("ffa68f"),
	Color("8f99ff"),
	Color("b9ff8f"),
	Color("ff8fda"),
	Color("8ffbff"),
	Color("ffe28f"),
	Color("c28fff"),
	Color("8fffa1"),
	Color("ff8f9e")
]
const HERO = ["博丽灵梦", "雾雨魔理沙"]
const SKILL = ["博丽结界", "星光炮"]
const SPELL = ["梦想封印", "极限火花"]
const LIMITS = [5, 17, 40, 80, 125]
var enhanced := false
var act := -1
var in_ex = false
var incident := 0
var stage_origin := 0.0
enum Mode {
	ROUTE,
	GATE,
	ENDING,
	MENU,
	PLAY,
	CHOICE,
	PAUSE,
	RESULT,
	GUIDE,
	FORK,
	GIFT,
	NOMINATE,
	CONTRACT,
	RETREAT,
	DIALOGUE,
	FINALE,
	DECLARE,
	OPTIONS,
	ARCHIVE,
	TRAINING
}

const BARRIER_TIME := 1.75
const BARRIER_RADIUS := 135.0
var barrier_origin := Vector2.ZERO
const RETREAT_TIME := 0.75
var barrier_left := 0.0
var departing := []
const DECLARE_TIME := 1.65
const SPELL_LIMITS = {1: 30, 2: 30, 4: 40}
const BOSS_SPELLS = {1: "冰符「月下冰轮」", 2: "冻符「交错霜华」", 4: "晶符「雪华折光」"}
var lines := []
var line_index := 0
var intro_elapsed := 0.0
var spell_lab := false
var ceasefire := false
var silent_ok := false
var silent_count := 0
# Positive IDs and zero are reserved for aid characters.
enum Origin {
	SHOT = -1, SKILL = -2, SPELL = -3, COUNTER = -4, PETAL = -5, COMET = -6, PACT = -7, ECHO = -8
}
var stats = preload("res://run_stats.gd").new()
var practice := false
var practice_hits := 0
var counters := 0
var counter_flash := 0.0

var magic = preload("res://player_magic.gd").new()
var field := Field.new()
var mode := Mode.MENU
var choice_origin := Mode.PLAY
var hero := 0
var time := 0.0
var player := Vector2.ZERO
var focus := false
var hp := 5
var life := 1
var sp := 0.0
var inv := 0.0
var skill_cd := 0.0
var kills := 0
var grazes := 0
var stack := 0
var graze_cd := 0.0
var event_points := {}
var style := 0.0
var peak := 0
var rank_flash := 0.0
var rank_trigger := ""
var rank_delta := 0
var assist_flash := 0.0
var reason := ""
var reason_t := 0.0
var banner := ""
var banner_t := 0.0
var cast_count := 0
var cleaned := 0
var limits := LIMITS.duplicate()
var levels := [0, 0, 0, 0, 0, 0]
var contrib := [0, 0, 0, 0, 0, 0]
var offers := []
var upgrades := 0
var standby: Array[int] = []
var combos := 0
var attack_cd := 0.0
const Treasures = preload("res://treasures.gd")
var treasures
var detour = preload("res://detour.gd").new()
var director = preload("res://stage_director.gd").new()
var hard := false
var timers := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var bullet_speed := 1.0
var freeze := 0.0
var stop_left := 0.0
var stop_origin := Vector2.ZERO
var echoes := []
var thread_cd := 0.0
var doll_fire_cd := 0.0
var book = preload("res://chronicle.gd").new()


static func link_slots(value):
	var result = []
	result.resize(BONDS.size())
	result.fill(value)
	return result


var bond_enabled = link_slots(false)
const RIFT_BLADE = 4
const SILVER_THREAD = 5
const AWAKEN = [
	"火圈连爆",
	"环形剑阵",
	"交叉火力",
	"冰弹反射",
	"隙间十字斩",
	"双线交织",
	"蓬莱之刻",
	"冥界余火",
	"彼岸双斩",
	"停钟贯枪",
	"九尾追猎",
	"月面满弓",
	"双花齐放",
	"十王裁决",
	"地狱熔炉",
	"心象复写",
	"白莲再现",
	"千拳布阵",
	"天地翻覆",
	"雷鼓齐奏",
	"四季之门",
	"秘仪双舞",
	"蓬莱月华"
]
const AWAKEN_HELP = [
	"火圈依次引爆周围敌人",
	"反击剑阵与短暂无敌",
	"双翼人偶交叉贯穿",
	"解冻时反射最多八发",
	"再追加纵向贯穿斩",
	"两侧人偶同时贯穿",
	"再追加月光贯穿",
	"蝶爆半径扩大一倍",
	"反击再追加全场剑气",
	"枪击追加纵向贯穿",
	"每次折返波及周围敌人",
	"三箭回8灵，溢出减技能冷却",
	"双人偶夹击同一目标",
	"追加一道横向审判",
	"范围扩大并在自机旁引爆",
	"重复贯穿并回复灵力",
	"消弹越多回灵越多，最多30",
	"冲击扩散到两侧",
	"追加自下而上的贯穿",
	"再传三敌，孤敌追加落雷",
	"再从远敌贯穿到近敌",
	"高速横扫，低速集中纵斩",
	"月爆扩大并缩短技能冷却"
]
var changed_links = []
const ENTRY_RADII = [140, 180, 230, 290]
const ENTRY_TIME := 0.5
var entry_sparks := PackedVector2Array()
var entry_start := -2.0
var entry_left := 0.0
var entry_origin := Vector2.ZERO
var entry_tier := 0
var triggers = link_slots(0)
var blades := []
var ice_damage := 0
var link_damage = link_slots(0)
var link_until = link_slots(0)
var duo_totals = {moon = 0.0, saved = 0.0, lotus = 0.0}
var link_feedback = {}
var link_saved := 0.0
var link_sp := 0.0
var last_link := -1
var pulse_at := -2.0
var thaw_count := 0
var reactions = link_slots(0)
const BONDS = [
	[0, 1, "隙间引燃", "激光追加火圈"],
	[2, 3, "时停斩", "怀表消弹时斩击"],
	[1, 4, "人偶布阵", "人偶命中追加爆燃火圈"],
	[2, 5, "碎冰结界", "解冻消除近身弹"],
	[0, 3, "隙间返刃", "擦弹反击横斩远敌"],
	[2, 4, "银线人偶", "怀表消弹人偶贯穿"],
	[2, 10, "永远与须臾", "怀表消弹减冷却并回灵"],
	[1, 7, "幽冥鬼火", "返魂蝶在火圈中引爆"],
	[3, 7, "幽明之境", "反击在最近敌人处蝶爆"],
	[6, 2, "红月时计", "夜枪命中加速怀表"],
	[8, 9, "式神连携", "飞猫爪追加折返斩"],
	[11, 12, "月都药方", "银箭齐射回复4灵力"],
	[13, 4, "花田剧场", "日轮从人偶处射出光束"],
	[14, 15, "渡川审判", "渡船追击剩余生命最高者"],
	[16, 17, "灼热地狱", "烈日灼烧近敌周围"],
	[18, 3, "心眼反击", "擦弹反击追加读心贯穿"],
	[19, 20, "法界宝光", "施放符卡追加全场宝光"],
	[21, 4, "云上傀儡", "云山拳追加人偶冲击"],
	[22, 23, "逆转万宝", "万宝槌从敌人背后穿回"],
	[24, 0, "隙间雷鸣", "雷鼓从隙间劈落纵雷"],
	[25, 0, "后户结界", "开门横扫最远的敌人"],
	[26, 27, "双舞神乐", "竹叶舞引出左右交叉斩"],
	[10, 11, "永夜抄录", "永远之月引爆银箭"]
]
var enemies := []
var shots := []
var effects := []
var pools := []
var boss = null
var phase := 0
var phase_time := 0.0
var pattern_cue := 0
var perfect := true
var captures := 0
var survived_spells: Array[int] = []
var won := false
var flash := 0.0


func set_ceasefire(off):
	if ceasefire == off:
		return
	ceasefire = off
	if not off:
		silent_ok = false
		return
	shots.clear()
	pools.clear()
	blades.clear()
	echoes.clear()
	magic.beams = magic.beams.filter(func(b): return not b.echo)
	freeze = 0
	stop_left = 0
	counter_flash = 0
	for e in enemies:
		e.erase("stored_hit")


func start_run():
	ceasefire = false
	silent_ok = false
	silent_count = 0
	detour = preload("res://detour.gd").new()
	bond_enabled = book.begin_run()
	for i in range(6, BONDS.size()):
		bond_enabled[i] = false
	hit_stop = 0
	finish_text = ""
	mode = Mode.PLAY
	choice_origin = Mode.PLAY
	magic.clear()
	lines.clear()
	departing.clear()
	barrier_left = 0
	line_index = 0
	intro_elapsed = 0
	practice = false
	spell_lab = false
	stats = preload("res://run_stats.gd").new()
	practice_hits = 0
	counters = 0
	counter_flash = 0
	time = 0
	player = Vector2(492, 490)
	hp = 5
	life = 1
	sp = 0
	inv = 1
	skill_cd = 0
	kills = 0
	grazes = 0
	stack = 0
	graze_cd = 0
	style = 0
	event_points.clear()
	peak = 0
	reason_t = 0
	rank_flash = 0
	rank_trigger = ""
	rank_delta = 0
	assist_flash = 0
	offers.clear()
	cast_count = 0
	cleaned = 0
	limits = LIMITS.duplicate()
	freeze = 0
	bullet_speed = 1
	doll_fire_cd = 0
	reactions.fill(0)
	duo_totals = {moon = 0.0, saved = 0.0, lotus = 0.0}
	link_feedback.clear()
	link_saved = 0
	link_sp = 0
	last_link = -1
	pulse_at = -2
	link_damage.fill(0)
	link_until.fill(0)
	thaw_count = 0
	changed_links = []
	entry_left = 0
	entry_sparks.clear()
	entry_start = -2.0
	triggers.fill(0)
	ice_damage = 0
	clear_mastery()
	levels.fill(0)
	contrib.fill(0)
	timers.fill(0)
	upgrades = 0
	standby.clear()
	combos = 0
	attack_cd = 0
	treasures = Treasures.new()
	director.section = -1
	enemies.clear()
	shots.clear()
	effects.clear()
	pools.clear()
	blades.clear()
	field.clear()
	boss = null
	phase = 0
	phase_time = 0
	perfect = true
	survived_spells.clear()
	captures = 0
	won = false
	flash = 0
	announce("道中  ·  击破妖精，获取援助")


func announce(msg):
	banner = msg
	banner_t = 2.0


func grade():
	return mini(5, int(style / 20))


func rate(amount, why):
	# Score a single maneuver once even when multiple emitters hit the same group.
	var category = why.get_slice(" ", 0)
	if category in ["贯穿", "一击三穿"] or why in ["隙间引燃", "时停斩", "人偶布阵", "碎冰结界"]:
		if event_points.get(category, -10.0) + 3.75 > time:
			return
		event_points[category] = time
		amount = 2
	if style >= 60 and amount < 15:
		amount = maxi(1, roundi(amount * 0.55))
	var prev = grade()
	var before = style
	style = minf(style + amount, 118)
	rank_delta = int(style - before)
	if grade() > peak:
		stats.best_rank_time = 0
	if grade() > prev:
		cue("rank", 0.88 + 0.05 * grade())
		rank_flash = 1.35
		rank_trigger = why
	peak = maxi(grade(), peak)
	reason = why
	reason_t = 1.5


func pending() -> int:
	var earned = upgrades
	while earned < limits.size() and kills >= limits[earned]:
		earned += 1
	return earned - upgrades


# Roll only the front of the queue. Reading a card never rerolls it.
func candidates():
	return range(6)


func owned(id):
	return levels[id] + standby.count(id)


func has_room(id):
	return owned(id) < MAX_AID_LEVEL


func draft():
	if not offers.is_empty() or pending() == 0:
		return
	assist_flash = 1.5
	for i in 6 if phase >= 3 or act >= 0 else 5:
		if has_room(i):
			offers.append(i)
	offers.shuffle()
	offers.resize(3)


func pick(index):
	if offers.is_empty() or mode not in [Mode.PLAY, Mode.CHOICE] or not has_room(offers[index]):
		return
	apply_aid(offers[index])
	spend_offer()
	if mode == Mode.CHOICE and offers.is_empty():
		mode = choice_origin


# Both immediate picks and stored gifts consume one earned offer. Only activation
# changes combat stats, discovery and link state.
func spend_offer():
	upgrades += 1
	offers.clear()
	draft()


func apply_aid(id):
	changed_links = bond_changes(id)
	levels[id] += 1
	# bond_changes lists awakenings first. Multiple links share one pulse.
	entry_tier = levels[id] - 1
	if changed_links:
		treasures.resonate(self)
		entry_tier = 3 if awakened(changed_links[0]) else 2
	entry_origin = player
	entry_start = time
	entry_left = ENTRY_TIME
	inv = maxf(inv, ENTRY_TIME)
	entry_sparks.clear()
	erase(ENTRY_RADII[entry_tier], false, false, entry_sparks)
	field.queue_redraw()
	if not practice and not spell_lab:
		book.discover(10 + id)
	timers[id] = 0
	if changed_links:
		cue("capture", 1.2)
	else:
		cue("rank", 1.15)


func effect(a, b, color, width, duration = 0.32):
	effects.append({a = a, b = b, c = color, w = width, t = duration, d = duration})


func nearest(pos):
	var best = null
	var dist := INF
	for e in enemies:
		var d = pos.distance_squared_to(e.p)
		if e.hp > 0 and d < dist:
			best = e
			dist = d
	return best


func damage(e, amount, source = Origin.SHOT, link = -1):
	if e.hp <= 0:
		return
	if e.get("blink", 0.0) <= 0:
		cue("hit", 1.07 if e.get("big", false) else 1.0)
	e.blink = 0.07
	if practice:
		return
	var actual = mini(e.hp, amount)
	if (
		not ceasefire
		and Treasures.WATCH in treasures.held
		and (freeze > 0 or stop_left > 0 or bullet_speed == 0)
	):
		e.stored_hit = e.get("stored_hit", 0) + actual
	if link >= 0:
		link_damage[link] += actual
		link_until[link] = time + 1.6
	else:
		stats.record_damage(self, source, actual)
	# Keep inclusive combat credit for EX mimic selection.
	if source == 5:
		ice_damage += actual
	elif source >= 0:
		contrib[source] += actual
	e.hp -= amount
	if e.hp <= 0 and not e.big:
		cue("breaks", 0.95 + (kills % 4) * 0.04)
		kills += 1
		treasures.on_kill(self)
		if e.get("role", -1) == director.ELITE:
			hp = mini(5, hp + 2)
			announce(
				"道中首领击破  ·  恢复两格生命" if director.Road.is_visitor(self, e) else "精英击破  ·  恢复两点生命"
			)
		if Treasures.PEARL not in treasures.held:
			gain_sp(1.2)
		effect(e.p, e.p, Color("ffd689"), 28)
		stats.on_kill(self)
		if stats.kill_chain % 6 == 0:
			treasures.on_chain(self)


func beam(origin, target, power, color, source = -1, radius = 32, link = -1, draw_beam = true):
	var end = origin + origin.direction_to(target.p) * 1400
	if draw_beam:
		effect(origin, end, color, radius * 1.5)
	var count := 0
	for e in enemies:
		if (
			e.hp > 0
			and (
				Geometry2D.get_closest_point_to_segment(e.p, origin, end).distance_to(e.p)
				< radius + e.r
			)
		):
			damage(e, power, source, link)
			count += 1
	if count >= 3:
		rate(5, "贯穿  ×  %d" % count)


const WATCH_INNER := 48.0


func watch_period():
	return 3.0 if levels[2] >= 2 else 5.0


func watch_radius():
	return local_radius(210 if levels[2] >= 2 else 154)


func hit_radius():
	return 3 if hero == 0 else 4


func bullet_contact():
	return hit_radius() + 6


func watch_target(pos, radius):
	var d = player.distance_squared_to(pos)
	return d < radius * radius and (d < bullet_contact() ** 2 or d >= WATCH_INNER * WATCH_INNER)


func sp_limit():
	return 200 if Treasures.DEW in treasures.held else 100


func gain_sp(value):
	var scaled = value * (0.75 if Treasures.DEW in treasures.held else 1.0)
	var overflow = maxf(0, sp + scaled - sp_limit())
	sp = minf(sp_limit(), sp + scaled)
	return overflow


func local_radius(radius):
	return radius * (0.8 if Treasures.COMET in treasures.held else 1.0)


func lane(x):
	return x if AREA == STANDARD_AREA else 492 + (x - 492) * AREA.size.x / STANDARD_AREA.size.x


func skill_ready():
	return skill_cd <= 0 or (Treasures.MIRROR in treasures.held and treasures.extra_ready)


func erase(radius, reward = true, watch = false, sparks = null, convert = false):
	var n := 0
	for b in field.bullets:
		if (
			b.alive
			and (radius >= 1000 or not b.cast or b.hold <= 0)
			and (watch_target(b.pos, radius) if watch else player.distance_to(b.pos) < radius)
		):
			if sparks != null and sparks.size() < 64:
				sparks.append(b.pos)
			b.alive = false
			n += 1
	if not ceasefire and n and radius < 1000 and (reward or convert):
		treasures.on_clear(self, n)
	if reward and n >= 5:
		rate(6, "消弹  ×  %d" % n)
	return n


func activate():
	if not skill_ready():
		return
	var caption = SKILL[hero]
	if hero == 0:
		cue("shield")
		barrier_left = BARRIER_TIME
		inv = maxf(inv, BARRIER_TIME)
		barrier_origin = player
		var cleared = erase(local_radius(BARRIER_RADIUS))
		if not ceasefire and cleared and skill_bond() == 1 and time_slash(nearest(player)):
			caption += " · 时停斩"
	else:
		if not magic.fire(self, false):
			return
		inv = maxf(inv, 0.85)
	silent_ok = false
	if skill_cd > 0:
		treasures.extra_ready = false
		treasures.mark(self, Treasures.MIRROR)
	else:
		skill_cd = skill_period()
	treasures.on_skill(self)
	announce(caption)


func skill_period():
	return 10.4 if Treasures.MIRROR in treasures.held else 8.0


func spell_ready():
	return sp >= 100 and magic.seal.is_empty()


func spell():
	if not spell_ready():
		return
	sp -= 100
	silent_ok = false
	perfect = false
	inv = maxf(inv, magic.SPELL_TIME)
	cast_count += 1
	var n = erase(1800)
	cleaned += n
	magic.start_spell(self)
	treasures.on_spell(self, n)
	announce("%s  ·  消弹 %d" % [SPELL[hero], n])


func hurt(contact = false):
	if inv > 0:
		return
	if practice:
		practice_hits += 1
	else:
		hp -= 1
		stats.on_hit(self, contact)
		treasures.on_hit(self)
	impact()
	silent_ok = false
	stack = 0
	rank_delta = -mini(int(style), 20)
	style = maxf(0, style - 20)
	rank_flash = 0
	reason = "受击"
	reason_t = 1
	perfect = false
	inv = 1.55
	erase(85, false)
	if hp <= 0:
		if life > 0:
			life -= 1
			hp = 5
			inv = 3
			erase(1800, false)
			announce("残机复归  ·  无敌 3 秒")
		else:
			mode = Mode.RESULT


func counter_threshold():
	return 3 if levels[3] >= 2 else 5


func graze():
	cue("graze", 1.0 + 0.09 * mini(6, magic.graze_count + stack))
	grazes += 1
	stats.on_graze(self)
	gain_sp(4)
	if ceasefire:
		return
	if graze_cd > 0:
		return
	graze_cd = 0.1
	stack += 1
	if stack >= counter_threshold():
		cue("slash")
		counters += 1
		treasures.on_counter(self)
		if awakened(1):
			inv = maxf(inv, 0.38)
			trigger_awakening(1)
			blades.append({p = player, r = 0.0, hits = []})
		counter_flash = 0.8
		stack = 0
		rate(7, "擦弹反击")
		var e = nearest(player)
		if e:
			beam(player, e, 40, Color("ffbedf") if hero == 0 else Color("ffda75"), Origin.COUNTER)
		if levels[3]:
			book.advance(self, RIFT_BLADE, book.AVAILABLE)
			if bond_enabled[RIFT_BLADE] and levels[0]:
				rift_blade()
			for enemy in enemies:
				effect(enemy.p - Vector2(50, -38), enemy.p + Vector2(50, -38), HUES[3], 11)
				damage(enemy, 65 * mini(levels[3], 2), 3)
				if levels[3] == 3:
					echoes.append({p = enemy.p, t = 0.18, left = 2, id = 3, power = 34})


func start_practice():
	start_run()
	practice = true
	sp = 100
	levels[3] = 1
	for i in 3:
		enemies.append(
			{
				p = Vector2(212 + i * 280, 100),
				hp = 1000,
				blink = 0.0,
				big = false,
				fairy = true,
				r = 16,
				cd = [0.65, 0.1, 1.2][i]
			}
		)
	announce("先站在原地，让敌弹擦过白圈")


func practice_waves(dt):
	for i in enemies.size():
		var e = enemies[i]
		e.blink -= dt
		e.p.x = 212 + i * 280 + 48 * sin(time * 0.72 + i)
		e.motion = Vector2(34.56 * cos(time * 0.72 + i), 0)
		e.cd -= dt
		if e.cd <= 0:
			e.cd += 1.65
			# Leave a narrow lane down the centre of each fan.
			field.fan(e.p, e.p.angle_to_point(player), 14, 0.117, 145, i == 1)
		if e.hp > 0 and e.p.distance_to(player) < e.r + hit_radius():
			hurt(true)


func summon():
	director.spawn(self, director.FAN, randf() * TAU)


func prepare_retreat():
	departing = enemies.filter(func(e): return not e.big and e.hp > 0)


func retreat_position(i):
	var origin = departing[i].p
	var end_x = AREA.position.x - 50 if origin.x < AREA.get_center().x else AREA.end.x + 50
	var t = clampf((intro_elapsed / RETREAT_TIME - (i % 4) * 0.04) / 0.88, 0, 1)
	return origin.lerp(Vector2(end_x, origin.y - 110), t * t) + Vector2.UP * sin(PI * t) * 30


func next_phase():
	if phase and perfect:
		captures += 1
		rate(15, "完美收取")
	phase += 1
	if phase > 2:
		won = true
		mode = Mode.RESULT
		return
	prepare_retreat()
	field.clear()
	enemies.clear()
	shots.clear()
	pools.clear()
	blades.clear()
	boss = {p = Patterns.position(phase, 0), hp = int(MAX_BOSS), blink = 0.0, big = true, r = 31}
	enemies.append(boss)
	phase_time = 0
	perfect = true
	begin_intro()


func begin_intro():
	clear_mastery()
	pattern_cue = 0
	magic.clear()
	banner_t = 0
	effects.clear()
	flash = 0
	line_index = 0
	intro_elapsed = 0
	lines = []
	if phase == 1:
		lines = [
			[2, "不许踩！我好不容易才把月亮冻在湖里的！"],
			[hero, ["我找的是红雾。你见过它从哪儿飘来吗？", "红雾太厚，借我半个月亮照照路吧。"][hero]],
			[2, ["打赢我，我就告诉你！先接住这轮月亮吧！", "才不给你！有本事就从我的冰弹里抢吧！"][hero]]
		]
	elif phase == 4:
		lines = [
			[hero, ["冰里怎么会有琪露诺的声音？", "喂，谁躲在冰里学琪露诺说话？"][hero]],
			[2, "我还没开口呢！那块冰连我的声音也偷了！"] if levels[5] else [3, "不许踩！我好不容易才把月亮冻在湖里的！"],
			[hero, ["连冰弹都学会了？那就一起封住！", "那你学学看，这一炮可别打歪了！"][hero]]
		]
	if lines.is_empty():
		cue("declare")
	mode = Mode.DECLARE if lines.is_empty() else Mode.DIALOGUE
	if not departing.is_empty():
		mode = Mode.RETREAT


func advance_dialogue(skip = false):
	if mode == Mode.DIALOGUE:
		line_index += 1
		if skip or line_index >= lines.size():
			mode = Mode.DECLARE
			cue("declare")
			intro_elapsed = 0


func tick_intro(dt):
	intro_elapsed += dt
	if mode == Mode.RETREAT and intro_elapsed >= RETREAT_TIME:
		departing.clear()
		intro_elapsed = 0
		mode = Mode.DIALOGUE
	elif mode == Mode.DECLARE and intro_elapsed >= DECLARE_TIME:
		mode = Mode.PLAY
		silent_ok = ceasefire
		# Avoid unavoidable contact when a boss materializes on the player.
		if player.distance_to(boss.p) < boss.r + 12:
			inv = maxf(inv, 0.75)


func waves(dt):
	if practice:
		practice_waves(dt)
		return
	if phase == 0:
		if time >= BOSS_AT:
			next_phase()
			return
		director.dispatch(self, time, false)
	move_enemies(dt)


func move_enemies(dt):
	for e in enemies:
		e.blink -= dt
		if e.hp <= 0:
			continue
		var previous = e.p
		if e.big:
			Patterns.step(self)
		else:
			director.move(self, e, dt)
		e.motion = (e.p - previous) / maxf(dt, 0.0001)
		if e.hp > 0 and e.p.distance_to(player) < e.r + hit_radius():
			hurt(true)
		if mode != Mode.PLAY:
			return


func doll(i):
	if levels[4] == 3:
		return player + Vector2(-115 if i == 0 else 115, -100 + sin(time * 4) * 12)
	return player + Vector2(-44 if i == 0 else 44, 18 + sin(time * 4) * 7)


const STAR_SPEED := 820.0


# Estimate the intercept at launch only. Never extrapolate past a dash.
func star_aim(origin, target):
	var motion = target.get("motion", Vector2.ZERO).limit_length(402)
	var horizon = 0.6
	if target.has("route"):
		var aim_lake = target.p
		for i in 3:
			var age = time - target.born + minf(horizon, origin.distance_to(aim_lake) / STAR_SPEED)
			aim_lake = director.lake_position(target, age)
		return aim_lake
	if target.has("dash"):
		if target.dash > 0:
			horizon = minf(horizon, target.dash)
		elif target.role == director.SCOUT:
			motion = origin.direction_to(target.p) * -85
		else:
			horizon = minf(horizon, maxf(0, target.cd - 0.62))
	var aim = target.p
	for i in 4:
		aim = target.p + motion * minf(horizon, origin.distance_to(aim) / STAR_SPEED)
	return aim


# Each pierced target becomes a crossbar. Side hits cannot spawn another bar.
func doll_cross(origin, axis, victims):
	if not levels[4]:
		return
	var arm = axis.orthogonal() * (145 if levels[4] == 1 else 210)
	effect(origin - arm, origin + arm, HUES[4], 6, 0.13)
	for e in enemies:
		if e.hp <= 0 or e in victims:
			continue
		var near = Geometry2D.get_closest_point_to_segment(e.p, origin - arm, origin + arm)
		if e.p.distance_to(near) <= e.r + 5:
			victims.append(e)
			damage(e, 10 if levels[4] == 1 else 16, 4)


func pulse():
	var hits = []
	for e in enemies:
		if e.hp > 0 and e.p.y <= player.y and absf(e.p.x - player.x) <= e.r + 6:
			hits.append(e)
	hits.sort_custom(func(a, b): return a.p.y > b.p.y)
	hits.resize(mini(5, hits.size()))
	var end_y = AREA.position.y if hits.size() < 5 else hits.back().p.y
	effect(player, Vector2(player.x, end_y), Color("ffbe46"), 11, 0.115)
	for e in hits:
		damage(e, 34)
		effect(e.p, e.p, Color("ffda75"), 20, 0.13)
	var victims = hits.duplicate()
	for e in hits:
		doll_cross(e.p, Vector2.UP, victims)
	if hits.size() >= 2:
		cue("pierce", 1.0 + hits.size() * 0.05)
	if hits.size() >= 3:
		rate(5, "贯穿  ×  %d" % hits.size())


func shoot(
	origin, target, kind, angle = 0.0, power = 0, concentrated = false, source = Origin.SHOT
):
	var aim = star_aim(origin, target) if kind == 1 else target.p
	var heading = origin.direction_to(aim).rotated(angle)
	var guided = angle == 0.0 and kind in [0, 2] and origin.distance_to(target.p) <= SEEK_RANGE
	var speed = STAR_SPEED if kind == 1 else 610
	if concentrated:
		speed = 760
	shots.append(
		{
			p = origin,
			v = heading * speed,
			main_star = kind == 1 and angle == 0,
			source = 4 if kind == 2 else (5 if kind in [3, 4] else source),
			cross_hits = [] if kind == 1 and angle == 0 else null,
			power = power if power > 0 else [17, 26, 14][kind],
			heading = heading,
			lock = target if guided else null,
			age = 0.0,
			kind = kind,
			hits = [],
			life = 1.8
		}
	)


# A distant launch, a lost target or a missed pass leaves the shot ballistic.
func steer(s, dt):
	if not s.lock:
		return
	var delta_pos: Vector2 = s.lock.p - s.p
	var turn = s.v.angle_to(delta_pos)
	if (
		s.lock.hp <= 0
		or delta_pos.length_squared() > SEEK_RANGE * SEEK_RANGE
		or absf(turn) > SEEK_CONE
		or absf(s.heading.angle_to(delta_pos)) > SEEK_CONE
	):
		s.lock = null
		return
	s.age += dt
	var limit = TURN_RATE * clampf(s.age - LAUNCH_DELAY, 0, dt)
	s.v = s.v.rotated(clampf(turn, -limit, limit))


# Match the total damage budget of one volley. Only the central or focused
# talismans can lock. The two side shots never curve back into the target.
func volley(target):
	cue("shot", 1.15 if hero == 0 else 0.90)
	if not focus:
		shoot(player, target, hero)
		for side in [-1, 1]:
			shoot(player, target, hero, 0.25 * side, 3 if hero == 0 else 4)
	elif hero == 0:
		var normal = player.direction_to(target.p).orthogonal()
		shoot(player + normal * 11, target, hero, 0.0, 12, true)
		shoot(player - normal * 11, target, hero, 0.0, 11, true)
	else:
		pulse()


# One copy of each partner is enough. An originating pool keeps its own bond.
func skill_bond(upgrade = -1):
	for i in [1] if hero == 0 else [0, 2]:
		var bond = BONDS[i]
		if not bond_enabled[i] or (upgrade != -1 and upgrade not in bond):
			continue
		if (levels[bond[0]] or bond[0] == upgrade) and (levels[bond[1]] or bond[1] == upgrade):
			return i
	return -1


func time_slash(target):
	if not target or target.hp <= 0:
		return false
	effect(target.p - Vector2(50, 50), target.p + Vector2(50, 50), HUES[3], 18)
	cue("slash")
	damage(target, 40 * mini(2, levels[3]), 3, 1)
	reaction(1)
	return true


func sweep_fire(beam, end):
	var fallback = skill_bond()
	if fallback < 0:
		return
	var fired = false
	for pool in pools:
		if pool.spent or pool.t <= 0 or (pool.p - player).dot(beam.axis) < 0:
			continue
		var contact = Geometry2D.get_closest_point_to_segment(pool.p, player, end)
		if contact.distance_to(pool.p) > beam.radius + pool.r:
			continue
		pool.spent = true
		fired = true
		var radius = pool.r * 1.5
		var link = pool.link if pool.link >= 0 else fallback
		effect(pool.p, pool.p, Color("ffbb55"), radius, 0.36)
		effect(pool.p, pool.p, HUES[1], radius * 0.78, 0.22)
		var before = beam.blast_hits.size()
		for e in enemies:
			if e.hp > 0 and e not in beam.blast_hits and e.p.distance_to(pool.p) <= radius + e.r:
				beam.blast_hits.append(e)
				damage(e, 36 if levels[1] == 1 else 48, 1, link)
		if before < beam.blast_hits.size():
			reaction(link)
	if fired:
		cue("breaks", 0.8)
		announce("星光炮 · 引爆火圈")


func ignite(pos, link = -1):
	pools.append(
		{
			link = link,
			p = pos,
			spent = false,
			bursts = 0,
			t = 2.6,
			cd = 0.0,
			r = 86 if levels[1] == 1 else 115
		}
	)


func rift_blade():
	var far = null
	for e in enemies:
		if (
			e.hp > 0
			and (not far or player.distance_squared_to(e.p) > player.distance_squared_to(far.p))
		):
			far = e
	if not far:
		return
	var p = far.p
	var cross = awakened(RIFT_BLADE)
	for axis in [Vector2.RIGHT, Vector2.DOWN] if cross else [Vector2.RIGHT]:
		var a = p + (AREA.position - p) * axis
		var b = p + (AREA.end - p) * axis
		effect(a, b, HUES[0], 14, 0.22)
		for e in enemies:
			if e.hp > 0 and absf((e.p - p).cross(axis)) <= e.r + 10:
				damage(e, 32, 3, RIFT_BLADE)
	reaction(RIFT_BLADE)
	if cross:
		trigger_awakening(RIFT_BLADE)


func silver_thread():
	var target = nearest(player)
	if not target:
		return
	var dual = awakened(SILVER_THREAD)
	for i in 2 if dual else 1:
		beam(doll(i), target, 18, HUES[4], 4, 10, SILVER_THREAD)
	reaction(SILVER_THREAD)
	if dual:
		trigger_awakening(SILVER_THREAD)


func trigger_awakening(id):
	triggers[id] += 1
	link_until[id] = time + 1.6
	last_link = id
	pulse_at = time
	book.advance(self, id, book.MASTERED)


func reaction(id):
	link_feedback.erase(id)
	book.advance(self, id, book.FOUND)
	reactions[id] += 1
	link_until[id] = time + 1.6
	last_link = id
	pulse_at = time
	combos += 1
	rate(4, BONDS[id][2])


# Run-local state. The journal records a discovery only on an actual trigger.
enum Link { MISSING, FORMED, AWAKE }


func bond_stage(i, upgrade = -1):
	if not bond_enabled[i]:
		return Link.MISSING
	var a = BONDS[i][0]
	var b = BONDS[i][1]
	var left = levels[a] + int(a == upgrade)
	var right = levels[b] + int(b == upgrade)
	if not left or not right:
		return Link.MISSING
	return Link.AWAKE if maxi(left, right) >= 2 else Link.FORMED


func awakened(i, upgrade = -1):
	return bond_stage(i, upgrade) == Link.AWAKE


func bond_changes(id):
	var wake = []
	var form = []
	for i in BONDS.size():
		if id not in BONDS[i] or not bond_enabled[i]:
			continue
		var after = bond_stage(i, id)
		if after > bond_stage(i):
			if after == Link.AWAKE:
				wake.append(i)
			else:
				form.append(i)
	return wake + form


func new_bonds(id):
	var names = []
	for i in bond_changes(id):
		if awakened(i, id):
			names.append(AWAKEN[i])
	return names


func stage_uses(i):
	return triggers[i] if awakened(i) else reactions[i]


func marks(i):
	return MARKS[BONDS[i][0]] + "＋" + MARKS[BONDS[i][1]]


func link_effect(i, upgrade = -1):
	return AWAKEN_HELP[i] if awakened(i, upgrade) else BONDS[i][3]


func level_name(id):
	return AID_STAGES[levels[id] - 1] if levels[id] else ""


func bond_preview(id):
	var hints = []
	for i in bond_changes(id):
		var stage = "觉醒" if awakened(i, id) else "成型"
		hints.append(
			stage + "「" + (AWAKEN[i] if awakened(i, id) else BONDS[i][2]) + "」" + link_effect(i, id)
		)
	for i in BONDS.size():
		if not bond_enabled[i] or id not in BONDS[i]:
			continue
		var other = BONDS[i][1] if id == BONDS[i][0] else BONDS[i][0]
		if not levels[other]:
			hints.append("缺「" + CARDS[other] + "」 · " + BONDS[i][2])
	return hints


func advance_blades(dt):
	for blade in blades:
		blade.r += dt * 540
		for e in enemies:
			if e.hp > 0 and e.p.distance_to(blade.p) < blade.r + e.r and e not in blade.hits:
				damage(e, 52, 3, 1)
				blade.hits.append(e)
	blades = blades.filter(func(b): return b.r < 285)


func detonate(pool):
	# One delayed three-step chain per pool. Never spawn more pools here.
	var origin = pool.get("last", pool.p)
	var target = nearest(origin)
	if not target or origin.distance_to(target.p) > 245:
		return
	var pos = target.p
	pool.last = pos
	if pool.bursts == 0:
		trigger_awakening(0)
	pool.bursts += 1
	effect(origin, pos, HUES[1], 6)
	effect(pos, pos, HUES[1], 84)
	for e in enemies:
		if e.p.distance_to(pos) < 84 + e.r:
			damage(e, 8 if e.big else 14, 1, 0)


func reflect_ice():
	var target = nearest(player)
	if not target:
		return
	var n = 0
	for b in field.bullets:
		if b.alive and not (b.cast and b.hold > 0) and watch_target(b.pos, 195):
			shoot(b.pos, target, 3, 0, 11)
			n += 1
			if n == 8:
				break
	if n:
		trigger_awakening(3)


func clear_mastery():
	stop_left = 0
	thread_cd = 0
	echoes.clear()


func blast_at(pos, radius, power, id):
	effect(pos, pos, HUES[id], radius, 0.38)
	effect(pos, pos, Color("fff4ce"), radius * 0.7, 0.25)
	for e in enemies:
		if e.p.distance_squared_to(pos) <= (radius + e.r) ** 2:
			damage(e, power, id)


func advance_mastery(dt):
	stop_left = maxf(0, stop_left - dt)
	if levels[4] == 3:
		thread_cd -= dt
		if thread_cd <= 0:
			thread_cd = 0.25
			for e in enemies:
				if (
					Geometry2D.get_closest_point_to_segment(e.p, doll(0), doll(1)).distance_to(e.p)
					<= e.r + 6
				):
					damage(e, 18, 4)
					effect(e.p, e.p, HUES[4], 22, 0.15)
	for j in range(echoes.size() - 1, -1, -1):
		var echo = echoes[j]
		echo.t -= dt
		if echo.t > 0:
			continue
		if echo.id == 3:
			var axis = Vector2(56, 48 if echo.left == 2 else -48)
			effect(echo.p - axis, echo.p + axis, HUES[3], 14, 0.24)
			for e in enemies:
				if e.p.distance_to(echo.p) < e.r + 58 and e.get("last_echo", -1) != time:
					e.last_echo = time
					damage(e, echo.power, 3)
		else:
			blast_at(echo.p, 174, echo.power, echo.id)
		echo.left -= 1
		echo.t = 0.18
		if not echo.left:
			echoes.remove_at(j)


func attacks(dt):
	advance_mastery(dt)
	if blades:
		advance_blades(dt)
	doll_fire_cd -= dt
	if freeze > 0:
		freeze -= dt
		if freeze <= 0 and levels[5] == 3:
			for j in 16:
				shoot(player, {p = player + Vector2.UP}, 4, j * TAU / 16, 21)
			effect(player, player, HUES[5], 144)
		if freeze <= 0 and levels[2]:
			if awakened(3):
				reflect_ice()
			var shattered = erase(local_radius(195), true, true)
			thaw_count += shattered
			contrib[2] += shattered
			stats.record_cancel(self, shattered, true)
			if shattered:
				effect(player, player, HUES[5], local_radius(195))
				reaction(3)
				link_until[3] = time + 1.6
	var target = nearest(player)
	attack_cd -= dt
	for i in timers.size():
		timers[i] -= dt
	if target:
		if attack_cd <= 0:
			volley(target)
			attack_cd = 0.17 if hero == 0 else (0.32 if focus else 0.21)
		# Simultaneous assists keep the same aim point even on a lethal pulse.
		if levels[4] and timers[4] <= 0:
			for i in mini(2, levels[4]):
				shoot(doll(i), target, 2)
			if awakened(2):
				trigger_awakening(2)
				for side in [-1, 1]:
					var start = player + player.direction_to(target.p).orthogonal() * side * 94
					beam(start, target, 7, HUES[4], 4, 7, 2)
			timers[4] = 0.65
		if levels[0] and timers[0] <= 0:
			var origin = Vector2(
				AREA.position.x + 8 if player.x > 492 else AREA.end.x - 8, target.p.y
			)
			beam(origin, target, 45 * mini(2, levels[0]), HUES[0], 0)
			if levels[0] == 3:
				beam(Vector2(target.p.x, -30), target, 45, HUES[0], 0, 22)
			timers[0] = 3
			if levels[1]:
				ignite(target.p, 0)
				reaction(0)
		if levels[1] and timers[1] <= 0:
			ignite(target.p)
			timers[1] = 4
	if levels[5] and timers[5] <= 0 and field.bullets.size() >= 3:
		timers[5] = 5
		freeze = 1 if levels[5] == 1 else 1.6
		contrib[5] += 1
		effect(player, player, HUES[5], 360, 0.55)
	if levels[2] and timers[2] <= 0:
		var radius = watch_radius()
		var count = erase(radius, true, true)
		if count and levels[2] == 3:
			stop_left = 0.75
			stop_origin = player
		if count and levels[3]:
			time_slash(target)
		if count:
			if bond_enabled[6] and levels[10]:
				link_saved += clampf(skill_cd, 0, 1.5)
				skill_cd = maxf(0, skill_cd - 1.5)
				var before = sp
				gain_sp(mini(count, 6) * 2)
				link_sp += sp - before
				reaction(6)
				if awakened(6) and target:
					beam(player, target, 60, HUES[10], 10, 24, 6)
					trigger_awakening(6)
			book.advance(self, SILVER_THREAD, book.AVAILABLE)
			if bond_enabled[SILVER_THREAD] and levels[4]:
				silver_thread()
		contrib[2] += count
		stats.record_cancel(self, count, false)
		effect(player, player, HUES[2], radius, 0.5)
		gain_sp(count * 2)
		timers[2] = watch_period()
	for pool in pools:
		pool.t -= dt
		pool.cd -= dt
		if pool.bursts < 3 and pool.t <= 1.9 - pool.bursts * 0.35 and awakened(0):
			detonate(pool)
		if pool.cd <= 0:
			for e in enemies:
				if e.p.distance_to(pool.p) < pool.r + e.r:
					# Overlapping circles share the burn interval on the same target.
					if time >= e.get("burn_at", 0.0):
						e.burn_at = time + 0.32
						damage(e, 10 * mini(2, levels[1]), 1, pool.link)
			pool.cd = 0.35
		if pool.t <= 0 and not pool.spent and levels[1] == 3:
			blast_at(pool.p, pool.r * 1.35, 54, 1)
	pools = pools.filter(func(p): return p.t > 0)
	for s in shots:
		s.life -= dt
		steer(s, dt)
		s.p += s.v * dt
		for e in enemies:
			if e.hp <= 0 or s.p.distance_to(e.p) > e.r + 6 or e in s.hits:
				continue
			if s.kind == 2 and levels[1] and doll_fire_cd <= 0:
				doll_fire_cd = 3
				ignite(e.p, 2)
				damage(e, 12, 4, 2)
				effect(e.p, e.p, HUES[4], 65, 0.25)
				reaction(2)
			damage(e, s.power, s.source, 3 if s.kind == 3 else -1)
			s.hits.append(e)
			if s.main_star and levels[4]:
				s.cross_hits.append(e)
				doll_cross(e.p, s.heading, s.cross_hits)
			if s.hits.size() == 3:
				rate(5, "一击三穿")
			if s.kind != 1 or s.hits.size() >= 5:
				s.life = 0
				break
	shots = shots.filter(func(s): return s.life > 0 and AREA.grow(30).has_point(s.p))


func move_player(dt, direction, slow):
	focus = slow
	player = (player + direction.limit_length() * dt * (125 if slow else 280)).clamp(
		AREA.position + Vector2(14, 14), AREA.end - Vector2(14, 14)
	)


func spell_remaining() -> float:
	return maxf(0.0, SPELL_LIMITS[phase] - phase_time)


func step(dt, direction, slow):
	if mode != Mode.PLAY:
		return
	time += dt
	stats.tick(self, dt)
	move_player(dt, direction, slow)
	inv -= dt
	entry_left = maxf(0, entry_left - dt)
	barrier_left = maxf(0, barrier_left - dt)
	skill_cd -= dt
	if skill_cd <= 0 and not treasures.extra_ready:
		treasures.extra_ready = true
		skill_cd = skill_period()
	graze_cd -= dt
	counter_flash -= dt
	reason_t -= dt
	rank_flash -= dt
	assist_flash -= dt
	banner_t -= dt
	flash -= dt
	for fx in effects:
		fx.t -= dt
	effects = effects.filter(func(f): return f.t > 0)
	if boss:
		# Resolve active skills cast before the deadline, then expire before collisions.
		if boss.hp <= 0:
			next_phase()
			return
		phase_time += dt
		if spell_remaining() < 1e-8:
			if not boss.has("guest"):
				survived_spells.append(phase)
			perfect = false
			next_phase()
			return
	waves(dt)
	if mode != Mode.PLAY:
		return
	if not ceasefire:
		treasures.release(self)
	magic.step(self, dt)
	attacks(dt)
	if boss and boss.hp <= 0:
		next_phase()
		return
	field.advance(
		0.0 if freeze > 0 else dt * bullet_speed,
		AREA,
		stop_origin,
		watch_radius() if stop_left > 0 else 0,
		WATCH_INNER
	)
	for b in field.bullets:
		if not b.alive or (b.cast and b.hold > 0):
			continue
		var d = player.distance_to(b.pos)
		if d >= bullet_contact() and d < 16 and inv <= 0:
			b.close_pass = true
		if b.close_pass and d >= 36:
			b.close_pass = false
			if inv <= 0:
				stats.close_calls += 1
				rate(2, "极限闪避")
		if d < bullet_contact():
			b.alive = false
			hurt()
			if mode != Mode.PLAY:
				return
		elif d < 36 and not b.grazed and inv <= 0:
			b.grazed = true
			magic.near_miss(player, b.pos)
			graze()
	enemies = enemies.filter(func(e): return e.hp > 0)
	if boss and boss.hp <= 0:
		next_phase()
	if mode == Mode.PLAY:
		draft()

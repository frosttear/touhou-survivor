extends RefCounted

enum { WATCH, MIRROR, PETAL, COMET, BELL, FAN, DEW, LOTUS, SASH, PEARL, ELIXIR }
const NAMES = [
	"月读之镜", "蓬莱的玉枝", "西行妖之枝", "龙颈之玉", "八坂之神铃", "佛御石之钵", "燕的子安贝", "火鼠的皮衣", "天女的羽衣", "潮盈之珠", "蓬莱之药"
]
const SUBTITLES = [
	"月下的倒影", "永远的须臾", "幽明的境界", "五色的流星", "神明的回响", "不碎的意志", "永命之泉", "不灭的余烬", "云间漫步", "月海的潮声", "不死的幻梦"
]
const HELP = [
	"反击时复现上次技能的残影",
	"技能可储存两次",
	"每两次反击绽放一圈剑气",
	"局部消弹转化为扇形星弹",
	"使用技能使援护冷却缩短 2 秒",
	"每幕抵挡一次致命伤并清屏",
	"灵力上限增至 200，可存两张符卡",
	"每击破 12 个敌人，消除身边敌弹",
	"使用符卡时重置所有援护冷却",
	"擦弹反击额外回复 20 点灵力",
	"每击破 35 个敌人回复一点生命"
]
const COST = {
	MIRROR: "技能每次充能耗时增加 30%", COMET: "可转化的消弹半径缩小 20%", DEW: "获得的灵力减少 25%", PEARL: "击破敌人不再回复灵力"
}
const GUIDE = [
	"冻结或时停蓄伤，恢复时追加三成",
	"可连续施放，逐次恢复",
	"对周围敌人造成 108 点伤害",
	"每次最多 12 发，不含全屏消弹",
	"羁绊成型或觉醒时也触发",
	"优先于残机生效，保留一格生命",
	"每次施放消耗 100 点灵力",
	"每连破6人再回灵12，潮盈之珠除外",
	"先等援护出招，再释放符卡",
	"主动擦弹代替击破回灵",
	"击破进度可跨幕保留"
]
var choices = []
var glow = {}
var petals = 0
var extra_ready = true
var cast_before = false
var rng = RandomNumberGenerator.new()
var held := []
var benefits := {}
var uses := {}
var deck := []
var message := ""
var until := 0.0
var ward_used := false
var lotus_kills := 0
var elixir_kills := 0


func _init():
	deck = range(NAMES.size())
	rng.randomize()
	shuffle_pool()


func shuffle_pool():
	for i in range(deck.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var swap = deck[i]
		deck[i] = deck[j]
		deck[j] = swap


func deal():
	# Two authentic loans and one imitation. Keep the aid RNG independent.
	shuffle_pool()
	choices.clear()
	for id in deck:
		if not COST.has(id):
			choices.append(id)
			if choices.size() == 2:
				break
	for id in deck:
		if COST.has(id):
			choices.append(id)
			break


func alternatives(slot):
	return deck.filter(
		func(id): return id not in choices and COST.has(id) == COST.has(choices[slot])
	)


func swap_in(id):
	if id not in deck or id in choices:
		return false
	choices[2 if COST.has(id) else 1] = id
	return true


func reroll(slot):
	var pool = alternatives(slot)
	if not pool:
		return false
	choices[slot] = pool[rng.randi_range(0, pool.size() - 1)]
	return true


func select(g, slot):
	var id = choices[slot]
	take(g, deck.find(id))
	choices.clear()
	return id


static func title(id):
	return ("赝品 · " if COST.has(id) else "") + NAMES[id]


func take(g, index = 0):
	var id = deck.pop_at(index)
	held.append(id)
	uses[id] = 0
	message = ("收下赝品「%s」  ·  %s" if COST.has(id) else "向辉夜借得「%s」  ·  %s") % [NAMES[id], HELP[id]]
	until = g.time + 4
	g.cue("capture", 1.15)


func record(id, amount):
	benefits[id] = benefits.get(id, 0.0) + amount


func mark(g, id):
	uses[id] += 1
	glow[id] = g.time + 0.8
	if g.time >= until:
		message = "珍宝「%s」  × %d" % [NAMES[id], uses[id]]
		until = g.time + 1.25


func on_clear(g, count):
	if not count or COMET not in held:
		return
	var target = g.nearest(g.player)
	if not target:
		return
	var n = mini(12, count)
	for i in n:
		g.shoot(g.player, target, 1, (i - (n - 1) * 0.5) * 0.045, 15, false, g.Origin.COMET)
	record(COMET, n)
	mark(g, COMET)


func on_skill(g):
	cast_before = true
	resonate(g)


func resonate(g):
	if BELL in held:
		var changed = false
		for i in g.timers.size():
			if g.levels[i] and g.timers[i] > 0:
				record(BELL, minf(g.timers[i], 2))
				g.timers[i] = maxf(0, g.timers[i] - 2)
				changed = true
		if changed:
			mark(g, BELL)


func on_spell(g, cleared):
	if SASH in held:
		var saved = 0.0
		for i in g.timers.size():
			if g.levels[i] and g.timers[i] > 0:
				saved += g.timers[i]
				g.timers[i] = 0
		if saved > 0:
			record(SASH, saved)
			mark(g, SASH)
	if DEW in held and g.sp >= 100:
		mark(g, DEW)


func on_counter(g):
	if PEARL in held and g.sp < g.sp_limit():
		var before = g.sp
		g.gain_sp(20)
		record(PEARL, g.sp - before)
		mark(g, PEARL)
	if WATCH in held and cast_before:
		if g.hero == 0:
			var radius = g.local_radius(105)
			g.erase(radius)
			g.effect(g.player, g.player, Color("ffadbb"), radius, 0.48)
			g.inv = maxf(g.inv, 0.38)
			mark(g, WATCH)
		elif g.magic.fire(g, false, true):
			mark(g, WATCH)
	if PETAL in held:
		petals += 1
		if petals < 2:
			g.effect(g.player, g.player, Color("ffa4db"), 80, 0.4)
			return
		petals = 0
		for ring in [160, 245, 320]:
			g.effect(g.player, g.player, Color("ffa4db"), ring, 0.45)
		for e in g.enemies:
			if e.hp > 0 and e.p.distance_to(g.player) < 320 + e.r:
				g.effect(e.p - Vector2(26, 22), e.p + Vector2(26, 22), Color("ff91cf"), 9)
				g.damage(e, 108, g.Origin.PETAL)
		mark(g, PETAL)


func on_hit(g):
	if FAN in held and not ward_used and g.hp <= 0:
		g.hp = 1
		ward_used = true
		if not g.ceasefire:
			g.erase(1800, false)
		g.effect(g.player, g.player, Color("a0ffdf"), 490, 0.45)
		g.announce("佛御石之钵 · 抵挡致命伤")
		mark(g, FAN)


func on_kill(g):
	if ELIXIR in held:
		elixir_kills += 1
	if ELIXIR in held and elixir_kills > 0 and elixir_kills % 35 == 0 and g.hp < 5:
		g.hp += 1
		mark(g, ELIXIR)
	if LOTUS in held:
		lotus_kills += 1
		if lotus_kills == 12:
			lotus_kills = 0
			if g.ceasefire:
				return
			var radius = g.local_radius(165)
			record(LOTUS, g.erase(radius, false, false, null, true))
			g.effect(g.player, g.player, Color("ffe6a1"), radius)
			mark(g, LOTUS)


func on_chain(g):
	if LOTUS in held and PEARL not in held and g.sp < g.sp_limit():
		var before = g.sp
		g.gain_sp(12)
		record("chain", g.sp - before)
		mark(g, LOTUS)


func release(g):
	if WATCH not in held or g.freeze > 0 or g.stop_left > 0 or g.bullet_speed == 0:
		return
	var triggered = false
	for e in g.enemies:
		if e.hp > 0 and e.has("stored_hit"):
			var n = ceili(e.stored_hit * 0.3)
			e.erase("stored_hit")
			g.effect(e.p, e.p, Color("a4caff"), 96, 0.34)
			g.damage(e, n, g.Origin.ECHO)
			triggered = true
	if triggered:
		mark(g, WATCH)

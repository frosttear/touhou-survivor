extends RefCounted

enum { WATCH, MIRROR, PETAL, COMET, BELL, FAN, DEW, LOTUS, SASH, PEARL, ELIXIR }
const NAMES = [
	"月读之镜", "蓬莱的玉枝", "西行妖之枝", "龙颈之玉", "八坂之神铃", "佛御石之钵", "燕的子安贝", "火鼠的皮衣", "天女的羽衣", "潮盈之珠", "蓬莱之药"
]
const SUBTITLES = [
	"月下的倒影", "永远的须臾", "幽明的境界", "五色的流星", "神明的回响", "不碎的意志", "永命之泉", "不灭的余烬", "云间漫步", "月海的潮声", "不死的幻梦"
]
const HELP = [
	"每次擦弹反击减少技能冷却 2 秒",
	"释放符卡时立即重置技能冷却",
	"擦弹反击向附近敌人追加一圈剑气",
	"使用技能后向前方散射七枚星弹",
	"每次使用技能让援助提前 2 秒",
	"受击时清除全场敌弹，每幕一次",
	"符卡每消除 1 发弹返还 1 灵力，最多 30",
	"每击破 12 个敌人，消除身边敌弹",
	"使用符卡时重置所有援助冷却",
	"每次擦弹反击回复 8 点灵力",
	"每击破 35 个敌人回复一点生命"
]
var held := []
var uses := {}
var deck := []
var message := ""
var until := 0.0
var ward_used := false
var lotus_kills := 0
var elixir_kills := 0


func _init():
	deck = range(NAMES.size())
	# Keep treasure draws independent of ally drafts.
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	for i in range(deck.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var swap = deck[i]
		deck[i] = deck[j]
		deck[j] = swap


func take(g, index = 0):
	var id = deck.pop_at(index)
	held.append(id)
	uses[id] = 0
	message = "向辉夜借得「%s」  ·  %s" % [NAMES[id], HELP[id]]
	until = g.time + 4
	g.cue("capture", 1.15)


func mark(g, id):
	uses[id] += 1
	if g.time >= until:
		message = "珍宝「%s」  × %d" % [NAMES[id], uses[id]]
		until = g.time + 1.25


func on_skill(g):
	if COMET in held:
		for i in range(-3, 4):
			var angle = -PI / 2 + i * 0.18
			g.shoot(
				g.player,
				{p = g.player + Vector2.from_angle(angle) * 400},
				1,
				0,
				11,
				false,
				g.Origin.COMET
			)
		mark(g, COMET)
	if BELL in held:
		var changed = false
		for i in g.timers.size():
			if g.levels[i] and g.timers[i] > 0:
				g.timers[i] -= 2
				changed = true
		if changed:
			mark(g, BELL)


func on_spell(g, cleared):
	if SASH in held:
		g.timers.fill(0)
		mark(g, SASH)
	if MIRROR in held and g.skill_cd > 0:
		g.skill_cd = 0
		mark(g, MIRROR)
	if DEW in held and cleared:
		g.sp = mini(30, cleared)
		mark(g, DEW)


func on_counter(g):
	if PEARL in held:
		g.sp = minf(100, g.sp + 8)
		mark(g, PEARL)
	if WATCH in held and g.skill_cd > 0:
		g.skill_cd = maxf(0, g.skill_cd - 2)
		mark(g, WATCH)
	if PETAL in held:
		g.effect(g.player, g.player, Color("ffa4db"), 240, 0.38)
		for e in g.enemies:
			if e.hp > 0 and e.p.distance_to(g.player) < 240 + e.r:
				g.effect(e.p - Vector2(26, 22), e.p + Vector2(26, 22), Color("ff91cf"), 9)
				g.damage(e, 36, g.Origin.PETAL)
		mark(g, PETAL)


func on_hit(g):
	if FAN in held and not ward_used:
		ward_used = true
		g.erase(1800, false)
		g.effect(g.player, g.player, Color("a0ffdf"), 490, 0.45)
		mark(g, FAN)


func on_kill(g):
	if ELIXIR in held:
		elixir_kills += 1
	if elixir_kills > 0 and elixir_kills % 35 == 0 and g.hp < 5:
		g.hp += 1
		mark(g, ELIXIR)
	if LOTUS in held:
		lotus_kills += 1
		if lotus_kills == 12:
			lotus_kills = 0
			g.erase(165, false)
			g.effect(g.player, g.player, Color("ffe6a1"), 165)
			mark(g, LOTUS)

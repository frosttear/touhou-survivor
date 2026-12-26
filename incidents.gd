extends RefCounted

const NAMES = ["红雾", "春雪", "永夜", "花映", "地灵", "星莲船", "辉针城", "四季"]
const PLACES = ["红魔馆", "白玉楼", "迷途竹林", "太阳花田", "旧地狱", "命莲寺上空", "逆城水镜", "后户之国"]
const STYLE = ["交叉火网", "旋转花瓣", "折返月弧", "连环花雨", "地底喷泉", "星舟航迹", "倒悬弹幕", "季节轮转"]
const INK = [
	Color("ff889e"),
	Color("ffc2ed"),
	Color("bdaaff"),
	Color("ffe08c"),
	Color("ffad74"),
	Color("75f4ed"),
	Color("dda2ff"),
	Color("a1ffba")
]
const TRACE = [
	"红雾全往钟楼里钻。门窗可都关着呢。",
	"樱花一开就落雪，树底下还结了冰。",
	"月亮早就升起来了，水里的那一轮还挂在树梢。",
	"这片花田里的花，连凋谢都在同一刻。",
	"间歇泉冒着白烟，伸手一摸竟是凉的。",
	"船在往东飞，帆上的影子却往西去。",
	"倒过来的只有水中的城，岸边的草木都没倒影。",
	"跨过这扇门，昨天还没落的叶子又绿了。"
]
const SIGNS = ["雾", "樱", "月", "花", "焰", "舟", "逆", "季"]
const SPELLS = [
	["猩红经纬", "暮钟斜雨", "绯色织机", "逆流之茧"],
	["零落雪樱", "双瓣回廊", "幽庭飞雪", "满树寒春"],
	["竹影折月", "盈亏之轮", "月相回潮", "不动的子时"],
	["向日葵海", "花田双生", "夏末散华", "万花同寂"],
	["余烬涌泉", "熔岩双脉", "深渊火雨", "冷焰地狱"],
	["银河航线", "双帆越浪", "沉星之锚", "天河归舟"],
	["镜中楼阁", "天地方寸", "倒影斜塔", "覆水之城"],
	["春风之扉", "夏夜流萤", "秋霜落叶", "冬尽轮回"]
]
const FAVORS = [1, 7, 10, 13, 16, 19, 22, 25]
const ATLAS = [preload("res://assets/scenes-east.webp"), preload("res://assets/scenes-west.webp")]


static func scene(canvas, id, rect):
	var tex = ATLAS[id / 4]
	var size = tex.get_size() / 2
	var region = Rect2(Vector2(id % 2, (id % 4) / 2) * size, size).grow(-3)
	region.size.y = minf(region.size.y, region.size.x * rect.size.y / rect.size.x)
	canvas.draw_texture_rect_region(tex, rect, region)


# A small phrase of the same motif appears before the boss. All angles
# depend on score position; only deliberate aimed attacks read the player.
static func motif(g, id, p, beat, verse, lite = false):
	var f = g.field
	var turn = beat * 0.18
	var n = 8 if lite else 16 + verse * 2
	var speed = 110 + verse * 8
	var side = 1 if beat % 2 == 0 else -1
	match id:
		0:
			for sign_x in [-1, 1]:
				for i in n / 2:
					var a = PI / 2 + sign_x * (0.18 + i * 0.105 + 0.14 * sin(turn * 2))
					f.shard(
						p + Vector2(sign_x * 154, 0),
						Vector2.from_angle(a) * speed,
						g.Field.ROSE if sign_x > 0 else g.Field.ICE
					)
		1:
			for i in n * 2:
				var a = TAU * i / (n * 2)
				f.shard(
					p,
					Vector2.from_angle(a + turn) * (speed + 30 * cos(a * 5)),
					g.Field.LILAC,
					0.36 * side
				)
		2:
			for i in n:
				var a = TAU * i / n + turn
				f.shard(p, Vector2.from_angle(a) * speed, g.Field.GOLD, 0.0, side * 1.04)
		3:
			for petal in 4 if lite else 7:
				var a = TAU * petal / (4 if lite else 7) + turn
				f.fan(p + Vector2.from_angle(a) * 40, a, 3 + verse, 0.13, speed, beat % 2 == 0)
		4:
			for i in n:
				var pos = Vector2(60 + ((i * 101 + beat * 73) % 860), 685)
				f.shard(
					pos,
					Vector2(sin(i + turn) * 40, -speed - 22 * cos(i)),
					g.Field.ROSE,
					0.25 * side
				)
		5:
			for i in n:
				var a = TAU * i / n + turn
				f.shard(p, Vector2.from_angle(a) * (speed + 34 * cos(5 * a)), g.Field.GOLD, -0.55)
			f.fan(p, PI / 2 + 0.54 * sin(turn * 2), 3, 0.18, 156)
		6:
			for i in n / 2:
				var a = PI / 2 + 0.18 * (i - n / 4) + 0.32 * sin(turn)
				f.shard(p, Vector2.from_angle(a) * speed, g.Field.LILAC)
				f.shard(Vector2(984 - p.x, 680), Vector2.from_angle(a + PI) * speed, g.Field.ICE)
		7:
			var season = (beat / 3 + verse) % 4
			for i in n:
				var a = TAU * i / n + turn
				f.shard(
					p,
					Vector2.from_angle(a) * (speed + 12 * season),
					[g.Field.ROSE, g.Field.ICE, g.Field.GOLD, g.Field.LILAC][season],
					(season - 1.5) * 0.28
				)


# The opening card quotes the road. Later cards move the firing points,
# change the direction of travel, then combine both with a timed respite.
static func spell(g, id, p, beat, card):
	if card == 0:
		motif(g, id, p, beat, 0)
		return
	var f = g.field
	var side = 1 if beat % 2 == 0 else -1
	var t = beat * 0.26
	var ink = INK[id]
	if card == 3 and beat % 6 == 5:
		# One aimed volley, with no new curtain, gives time to change lanes.
		f.fan(p, p.angle_to_point(g.player), 3, 0.17, 156, true)
		return
	match id:
		0:
			for sign_x in [-1, 1]:
				var q = p + Vector2(sign_x * (226 + 74 * sin(t)), 0)
				if card == 1:
					f.fan(q, PI / 2 + side * 0.46, 9, 0.089, 162, sign_x == side)
				elif card == 2:
					for j in 11:
						f.shard(
							q,
							Vector2(-sign_x * (34 + j * 10), 97 + 5 * j),
							f.ROSE if sign_x > 0 else f.ICE,
							sign_x * 0.16 * side
						)
				else:
					for j in 14:
						f.shard(
							q,
							Vector2.from_angle(j * TAU / 14 + t * sign_x) * 135,
							ink,
							0,
							sign_x * 0.88
						)
		1:
			if card == 2:
				for j in 18:
					f.shard(
						Vector2(50 + j * 52, 36),
						Vector2(26 * sin(t + j), 116 + 20 * cos(j)),
						f.ICE,
						0.19 * side
					)
			else:
				for sign_x in [-1, 1]:
					var q = p + Vector2(sign_x * 146, 0) if card == 1 else p
					for j in 16:
						var a = TAU * j / 16
						f.shard(
							q,
							Vector2.from_angle(a + sign_x * t) * (121 + 28 * cos(4 * a)),
							ink if sign_x > 0 else f.LILAC,
							sign_x * 0.29
						)
		2:
			for j in 22:
				var a = TAU * j / 22 + t
				if card == 1 and cos(a) * side > 0.6:
					continue
				var q = p + Vector2(182 * side, 0) if card == 2 else p
				var v = Vector2.from_angle(a) * (132 if card < 3 else (78 if beat % 3 else 185))
				f.shard(
					q, v, f.GOLD if side > 0 else f.LILAC, 0, side * (1.55 if card == 2 else 0.66)
				)
		3:
			for j in 6:
				var a = t + j * PI / 3
				var q = (
					p + Vector2(168 * (1 if j % 2 else -1), 0)
					if card == 1
					else p + Vector2.from_angle(a) * 88
				)
				f.fan(q, a if card < 3 else a + PI, 5, 0.09, 127 + card * 8, j % 2 == 0)
		4:
			if card == 1:
				for sign_x in [-1, 1]:
					f.fan(
						Vector2(492 + sign_x * (234 + 76 * sin(t)), 698),
						-PI / 2 - sign_x * 0.28,
						9,
						0.14,
						121,
						true
					)
			else:
				for j in 17:
					var up = card == 3 and (j + beat) % 2 == 0
					f.shard(
						Vector2(66 + j * 53, 696 if up else 24),
						Vector2(34 * sin(t), -126 if up else 126),
						f.ICE if up else f.ROSE
					)
		5:
			for sign_x in [-1, 1]:
				var q = p + Vector2(sign_x * 202, 0) if card == 1 else p
				for j in 15:
					var a = TAU * j / 15
					var v = Vector2.from_angle(a + t * sign_x) * (136 + 38 * cos(a * 5))
					if card == 2:
						v.y += 68
					f.shard(
						q,
						v,
						f.GOLD if sign_x > 0 else f.ICE,
						sign_x * 0.26,
						sign_x * 1.2 if card == 3 else 0.0
					)
		6:
			for j in 10:
				var x = 122 + 80 * j + 44 * sin(t)
				var dx = 0 if card == 1 else 62 * side
				f.shard(Vector2(x, 22), Vector2(dx, 122), f.LILAC, 0, 0.83 if card == 3 else 0.0)
				f.shard(
					Vector2(984 - x, 698), Vector2(-dx, -122), f.ICE, 0, -0.83 if card == 3 else 0.0
				)
		7:
			for j in 24:
				var a = j * TAU / 24 + t
				if card == 1:
					f.shard(p, Vector2.from_angle(a) * (88 + 12 * (j % 6)), f.GOLD, 0.42 * side)
				elif card == 2:
					f.shard(
						Vector2(50 + 38 * j, 32), Vector2(54 * sin(a), 115), f.ROSE, 0, side * 0.82
					)
				else:
					f.shard(p, Vector2.from_angle(a) * (143 + 34 * cos(a * 6)), f.ICE, 0.12 * side)

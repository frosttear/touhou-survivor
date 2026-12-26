extends "res://campaign.gd"
const RouteUI = preload("res://route_ui.gd")

const PortraitRun = preload("res://portrait_run.gd")
var tall = null
var checkpoint = preload("res://run_checkpoint.gd").new()
var journal = preload("res://journal_ui.gd").new()

const Soundtrack = preload("res://soundtrack.gd")
const MagicFx = preload("res://magic_fx.gd")
const Intro = preload("res://boss_intro.gd")
const DIFFICULTY = Rect2(75, 114, 208, 60)
const PRACTICE = Rect2(75, 614, 230, 72)
var cavern: Texture2D
var stage_packs
var hall_requested := false
var hall_retry := 0.0
var hall_poll := 0.0

const BG = preload("res://assets/lake.png")
const ACTORS = preload("res://assets/actors.png")
const ART = [
	preload("res://assets/reimu.jpg"),
	preload("res://assets/marisa.jpg"),
	preload("res://assets/cirno.jpg")
]
# Each non-wheel view uses the same portrait. The four anonymous cameos
# fill gaps in the supplied portrait collection.
const CAMEOS = preload("res://assets/cameos.png")


static func cameo(index):
	var texture = AtlasTexture.new()
	texture.atlas = CAMEOS
	var cell = CAMEOS.get_size() * 0.5
	texture.region = Rect2(Vector2(index % 2, index / 2) * cell, cell).grow(-4)
	texture.filter_clip = true
	return texture


static var ALLY = [
	preload("res://assets/yukari.jpg"),
	preload("res://assets/patchouli.jpg"),
	preload("res://assets/sakuya.jpg"),
	preload("res://assets/youmu.jpg"),
	preload("res://assets/alice.jpg"),
	ART[2],
	preload("res://assets/remilia.jpg"),
	preload("res://assets/yuyuko.jpg"),
	cameo(0),
	preload("res://assets/ran.jpg"),
	preload("res://assets/kaguya.jpg"),
	preload("res://assets/eirin.jpg"),
	preload("res://assets/reisen.jpg"),
	preload("res://assets/yuuka.jpg"),
	preload("res://assets/komachi.jpg"),
	preload("res://assets/eiki.jpg"),
	preload("res://assets/okuu.jpg"),
	preload("res://assets/orin.jpg"),
	preload("res://assets/satori.jpg"),
	cameo(1),
	preload("res://assets/byakuren.jpg"),
	cameo(2),
	preload("res://assets/shinmyoumaru.jpg"),
	preload("res://assets/seija.jpg"),
	cameo(3),
	preload("res://assets/okina.jpg"),
	preload("res://assets/satono.jpg"),
	preload("res://assets/mai.jpg"),
]
const SANS = preload("res://assets/Sans.otf")
const SERIF = preload("res://assets/Serif.otf")
const GOLD = Color("ffdf9e")
const WHITE = Color("fff9ef")
const MUTED = Color("b5c9e5")
const SKY = Color("8ee9ff")
const ROSE = Color("ff7995")
const DARK = Color("0c1530f6")
const RULE = Color("708bb481")
const FULL = Rect2(0, 0, 1280, 720)
const START = Rect2(865, 544, 307, 64)
const GUIDE = Rect2(810, 622, 198, 40)
const BACK = Rect2(493, 570, 294, 54)
const AGAIN = Rect2(648, 567, 233, 55)
const HOME = Rect2(399, 567, 233, 55)
const DETAIL = Rect2(997, 466, 264, 42)
const GRADE_COLORS = [MUTED, SKY, Color("cfa7ff"), GOLD, ROSE, Color("fff4bd")]
const TOUCH_FIRE = Rect2(1114, 12, 65, 72)
const FIRE_SWITCH = Rect2(1084, 38, 104, 40)
const PAUSED_FIRE = Rect2(641, 144, 224, 59)
const DECLARE_FIRE = Rect2(987, 106, 246, 62)
const TOUCH_PAUSE = Rect2(1186, 12, 78, 72)
const TOUCH_SKILL = Rect2(998, 606, 129, 92)
const TOUCH_SPELL = Rect2(1135, 606, 129, 92)
const MOUSE_POINTER := -2
const ENTRY_TITLE_TIME := 1.15
const ENTRY_RING_TIME := 0.90
const TOUCH_DETAIL = Rect2(998, 222, 266, 64)
const TOUCH_BACK = Rect2(489, 612, 302, 84)
const PAUSE = Rect2(1197, 38, 44, 40)
const CENTER = HORIZONTAL_ALIGNMENT_CENTER
const RIGHT = HORIZONTAL_ALIGNMENT_RIGHT
var stick = preload("res://touch_stick.gd").new()
var touch_ui := false
enum ThumbSpace { AUTO, NORMAL, WIDE, OFF }
var thumb_space := ThumbSpace.AUTO
var installed_app := false
var play_scale := 1.0
var clock := 0.0
var mouse := Vector2.ZERO
var card_select := 0
var standby_view := false
const PAUSE_STANDBY = Rect2(399, 386, 482, 51)
const FORK_GUARD := 0.55
const SKIP_CONFIRM := Rect2(849, 554, 266, 60)
var fork_guard := 0.0
var skip_pending := false
var resume_mode := Mode.PLAY
var hud := Node2D.new()
var canvas: Node2D
var music_enabled := true
var music: Soundtrack
var sounds: Node
const MENU_MUSIC = Rect2(75, 40, 208, 60)
const PAUSE_OFFERS = Rect2(399, 313, 482, 90)
const RESET_TEST = Rect2(399, 449, 233, 60)
const TEST_MUSIC = Rect2(648, 449, 233, 60)
const PAUSE_MUSIC = Rect2(536, 449, 208, 60)

var background_callback
var aid_feedback := -1
var aid_time := 0.0
var offer_preview := 0.0
const READY_SKILL = Color("6dffdc")
const READY_SPELL = Color("ffda73")
var ready_timers := [0.0, 0.0]
var was_ready := [false, false]
var skill_duration := 8.0
var skill_flash := 0.0
var spell_flash := 0.0
enum Wheel { PLAYER, FIXED, FLOATING }
var wheel_mode := Wheel.PLAYER
var choices_below := false
var fixed_wheel: bool:
	get:
		return wheel_mode == Wheel.FIXED
const WHEEL_CENTER = Vector2(1131, 652)
var action_started := 0
var action_offset := Vector2.ZERO
var action_origin := Vector2.ZERO
var action_dragged := false
var tapped_card := -1
const DRAG_THRESHOLD := 18.0
var slide_box := Rect2()
var slide_id := -1
var slide_slot := -1
var slide_stored := false
var started_with_standby := false
const INSPECT_DELAY := 0.8
var inspect_elapsed := 0.0


func reset_slide():
	inspect_elapsed = 0.0
	slide_box = Rect2()
	slide_id = -1
	slide_slot = -1
	slide_stored = false
	started_with_standby = false


# Keep the upper fan stable if a new draft arrives during a gesture.
func upper_stored():
	return (
		not standby.is_empty()
		and (offers.is_empty() or (stick.concentrated() and started_with_standby))
	)


func wheel_stored():
	return slide_stored or upper_stored()


func wheel_cards():
	return standby if wheel_stored() else offers


func wheel_column(slot, count):
	if count == 1:
		return 1
	if count == 2:
		return slot * 2
	return slot


func slide_valid():
	var cards = standby if slide_stored else offers
	return slide_slot >= 0 and slide_slot < cards.size() and cards[slide_slot] == slide_id


func aim_slide(pos):
	if trial_active:
		return
	action_offset = pos - action_origin
	var box = Rect2()
	var id = -1
	var slot = -1
	var stored = false
	var angle = rad_to_deg(Vector2.UP.angle_to(action_offset))
	if action_offset.length() >= 52:
		if abs(angle) >= 54 and abs(angle) <= 125:
			box = TOUCH_SKILL if angle < 0 else TOUCH_SPELL
		else:
			var down = abs(angle) > 125
			stored = upper_stored() or down
			var cards = standby if stored else offers
			if cards and (not down or (offers and not upper_stored())):
				if down:
					angle = rad_to_deg(
						Vector2.UP.angle_to(Vector2(action_offset.x, -action_offset.y))
					)
				slot = clampi(floori((angle + 54) * cards.size() / 108.0), 0, cards.size() - 1)
				box = quick_box(wheel_column(slot, cards.size()))
				id = cards[slot]
			else:
				stored = false
	if slot != slide_slot or id != slide_id or stored != slide_stored:
		inspect_elapsed = 0.0
	slide_box = box
	slide_id = id
	slide_slot = slot
	slide_stored = stored


func update_inspection(dt):
	if slide_slot < 0 or not stick.concentrated():
		return
	if not can_read_offers(slide_stored) or not slide_valid():
		reset_slide()
		return
	inspect_elapsed += dt
	if inspect_elapsed >= INSPECT_DELAY:
		# Detach the wheel finger before opening the cards. Lifting it is neutral.
		read_offers(slide_slot, slide_stored)


func draw_inspect_ring(center, radius):
	if inspect_elapsed <= 0:
		return
	var end = -PI / 2 + TAU * minf(1, inspect_elapsed / INSPECT_DELAY)
	canvas.draw_arc(center, radius, -PI / 2, end, 48, DARK, 6, true)
	canvas.draw_arc(center, radius, -PI / 2, end, 48, GOLD, 3.5, true)


func confirm_slide():
	if slide_id >= 0 and (trial_active or not slide_valid()):
		return
	if slide_box == TOUCH_SKILL:
		activate()
	elif slide_box == TOUCH_SPELL:
		spell()
	elif slide_slot >= 0:
		read_offers(slide_slot, slide_stored)


func draw_petals():
	if not full_effects:
		return
	for petal in trial_petals:
		var points = PackedVector2Array()
		for b in petal:
			if not b.alive or b.age > 1.65 or b.pos.distance_to(player) < 70:
				break
			points.append(b.pos)
		if points.size() == 7:
			points.append(points[0])
			draw_polyline(
				points,
				Color(petal[1].ink, 0.52 * (1 - smoothstep(0.75, 1.65, petal[0].age))),
				1.8,
				true
			)


func draw_watch():
	if stop_left > 0:
		for radius in [watch_radius(), WATCH_INNER]:
			draw_arc(
				stop_origin,
				radius,
				-PI / 2,
				TAU * stop_left / 0.75 - PI / 2,
				96,
				Color(SKY, 0.72),
				3,
				true
			)
	var left = maxf(0, timers[2])
	var fraction = clampf(left / watch_period(), 0, 1)
	var ink = GOLD if left < 0.85 else SKY
	var r = WATCH_INNER
	draw_arc(player, r, 0, TAU, 72, Color(DARK, 0.7), 4, true)
	draw_arc(player, r, -PI / 2, TAU * fraction - PI / 2, 72, Color(ink, 0.88), 2.5, true)
	for i in 12:
		var d = Vector2.from_angle(i * TAU / 12)
		draw_line(player + d * (r - 3), player + d * (r + (5 if i % 3 == 0 else 1)), ink, 2, true)
	var tip = player + Vector2.UP.rotated(TAU * fraction) * r
	diamond(tip.x, tip.y, 5, ink)
	if left < 0.85:
		draw_arc(player, watch_radius(), 0, TAU, 96, Color(ink, 0.5), 1.6, true)
	var tag = player + Vector2(108 if player.x < 830 else -108, 0)
	draw_rect(Rect2(tag.x - 23, tag.y - 13, 46, 24), DARK)
	mid("%.1f" % (ceilf(left * 10) / 10), tag.x, tag.y + 5, 16, ink)


func link_value(i):
	if i == 6:
		return "减%.1f秒 回灵%d" % [link_saved, link_sp]
	var value = "%d伤害" % link_damage[i]
	if i == 3:
		value = "消%d弹" % thaw_count + (" · " + value if link_damage[i] else "")
	return value


func show_links():
	var row = 0
	var active = []
	for i in BONDS.size():
		if time < link_until[i] and bond_stage(i):
			active.append(i)
	active.sort_custom(func(a, b): return link_until[a] > link_until[b])
	for i in active.slice(0, 3):
		var y = 143 + row * 36
		if player.x < 394 and absf(player.y - y) < 78:
			continue
		hud.draw_rect(Rect2(32, y - 23, 348, 33), Color(DARK, 0.85))
		var title = AWAKEN[i] if triggers[i] else BONDS[i][2]
		var ink = GOLD if triggers[i] else SKY
		var pair = BONDS[i]
		for side in 2:
			hud.draw_rect(
				Rect2(32 + side * 174, y + 8, 174 * clampf((link_until[i] - time) / 1.6, 0, 1), 2),
				HUES[pair[side]]
			)
		pair_portraits(i, 37, y - 20, 26)
		label(("觉醒" if triggers[i] else "联动") + " · " + title, 98, y, 16, ink)
		label(
			link_feedback.get(i, link_value(i) if link_damage[i] or i in [3, 6] else "已触发"),
			218,
			y,
			15,
			WHITE,
			151,
			RIGHT
		)
		row += 1


func pause_bonds():
	var rows = []
	for i in BONDS.size():
		var pair = BONDS[i]
		if bond_enabled[i] and (levels[pair[0]] or levels[pair[1]]):
			if bond_stage(i):
				rows.push_front(i)
			else:
				rows.append(i)
	for n in rows.size():
		var i = rows[n]
		var b = BONDS[i]
		var per_side = maxi(5, ceili(rows.size() / 2.0))
		var x = 44 if n < per_side else 892
		var y = 157 + (n % per_side) * floori(390.0 / per_side)
		var active = bond_stage(i) != Link.MISSING
		var ink = GOLD if awakened(i) else (SKY if active else MUTED)
		var state = "觉醒" if awakened(i) else "成型"
		var info = link_effect(i)
		if not active:
			var missing = b[0] if not levels[b[0]] else b[1]
			state = "待搭配"
			info = "缺「" + CARDS[missing] + "」 · " + b[3]
		elif not stage_uses(i):
			state += " · 待触发"
		else:
			state += " · %d 次" % stage_uses(i)
		hud.draw_rect(Rect2(x, y - 26, 344, mini(69, floori(390.0 / per_side) - 3)), DARK)
		pair_portraits(i, x + 9, y - 21, 27)
		label(AWAKEN[i] if awakened(i) else b[2], x + 76, y, 19, ink)
		label(state, x + 196, y, 16, ink, 136, RIGHT)
		label(info, x + 11, y + 20, 14 if info.length() > 20 else 16, WHITE)


func aid_help(id):
	if levels[id] >= 2:
		return mastery_help(id)
	if hero == 1 and id == 4:
		return ["人偶助射，主弹命中横向分裂", "双人偶，分裂更远更强"][levels[id]]
	return HELP[id][levels[id]]


func skill_hint():
	return "结界消弹触发时停斩" if hero == 0 else "星光炮扫过火圈引爆"


func aid_tag(id):
	var links = bond_changes(id)
	if links:
		return "觉醒" if awakened(links[0], id) else "成型"
	if levels[id] == 2:
		return "极意"
	return "强化" if levels[id] else "新"


func tier_badge(id):
	if levels[id] == 2:
		return "3阶 极意"
	var links = bond_changes(id)
	return "%d阶" % (levels[id] + 1) + (" " + aid_tag(id) if links else "")


func quick_hint(id):
	var links = bond_changes(id)
	if links:
		var i = links[0]
		var partner = BONDS[i][0] if id == BONDS[i][1] else BONDS[i][1]
		return CARDS[partner] + " · " + (AWAKEN[i] if awakened(i, id) else BONDS[i][2])
	return aid_help(id)


func slide_hint(id):
	var links = bond_changes(id)
	if not links:
		return aid_help(id)
	var i = links[0]
	return marks(i) + " · " + link_effect(i, id)


func clear_controls(keep_thumb := false):
	reset_slide()
	stick.clear(keep_thumb)
	focus = false


func retry():
	if checkpoint.fixture:
		checkpoint.resume(self)
		return
	book.finish(self)
	if drill:
		journal.lab.start(self)
	elif act >= 0:
		plan()
	elif spell_lab:
		journal.select(self, book.selected)
	else:
		start_classic()


func draft():
	var empty = offers.is_empty()
	super.draft()
	if empty and offers:
		offer_preview = 2.4


func apply_aid(id):
	super.apply_aid(id)
	reset_slide()
	aid_feedback = id
	aid_time = 2.90 if changed_links else 1.75


func activate():
	var ready = skill_ready()
	super.activate()
	if ready and skill_cd > 0:
		if not trial_active:
			skill_duration = skill_period()
		skill_flash = 0.45
		ready_timers[0] = 0.0
		was_ready[0] = false


func spell():
	var before = sp
	super.spell()
	if sp < before:
		spell_flash = 0.45
		ready_timers[1] = 0.0
		was_ready[1] = false


func begin_gift(first = false):
	super.begin_gift(first)
	card_select = 0
	clear_controls()
	fork_guard = 0.35


func choose_trial(index):
	reset_meters()
	fork_guard = 0
	skip_pending = false
	super.choose_trial(index)
	checkpoint.save(self, true)


func complete_phase():
	super.complete_phase()
	if tall and mode in [Mode.GIFT, Mode.FORK]:
		won = true
		mode = Mode.RESULT
	if act >= 0 and mode == Mode.GIFT:
		fork_guard = 0.35
		card_select = 0
	if mode == Mode.FORK:
		clear_controls()
		card_select = 0
		skip_pending = false
		fork_guard = FORK_GUARD


func finish_trial():
	super.finish_trial()
	if act >= 0 and mode == Mode.GIFT:
		fork_guard = 0.4
	reset_meters()


func pick_gift(index):
	var first = opening
	super.pick_gift(index)
	if first and not opening and checkpoint.path:
		checkpoint.begin(self)
	else:
		checkpoint.save(self, true)


func start_run():
	checkpoint.active = false
	checkpoint.confirmation = ""
	damage_tab = -1
	standby_view = false
	card_select = 0
	reset_meters()
	fork_guard = 0
	skip_pending = false
	skill_duration = 8.0
	ready_timers.fill(0.0)
	was_ready.fill(false)
	aid_time = 0
	offer_preview = 0
	skill_flash = 0
	spell_flash = 0
	if sounds:
		sounds.silence()
	clear_controls()
	super.start_run()


func _ready():
	if OS.has_feature("web"):
		installed_app = bool(
			(
				JavaScriptBridge
				. eval(
					"!!(navigator.standalone || matchMedia('(display-mode: standalone), (display-mode: fullscreen), (display-mode: minimal-ui)').matches)"
				)
			)
		)
		stage_packs = JavaScriptBridge.get_interface("window").stagePacks
		background_callback = JavaScriptBridge.create_callback(_web_background)
		var doc = JavaScriptBridge.get_interface("document")
		doc.addEventListener("visibilitychange", background_callback)
		doc.addEventListener("freeze", background_callback)
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", background_callback)
	sounds = preload("res://combat_audio.gd").new()
	add_child(sounds)
	audio_cue.connect(sounds.play)
	music = Soundtrack.new()
	add_child(music)
	var live = get_tree().current_scene == self
	var args = OS.get_cmdline_user_args()
	var vertical = "--test=portrait" in args
	var test_slot = "--test=3-3" in args
	var boosted = "--test=3-3-boost" in args
	var red = "--test=scarlet" in args
	var watch = "--test=scarlet-dodge" in args
	var manor = "--test=manor" in args
	if OS.has_feature("web"):
		var loc = JavaScriptBridge.get_interface("location")
		vertical = loc.search == "?test=portrait" or loc.hash == "#test=portrait"
		test_slot = loc.search == "?test=3-3" or loc.hash == "#test=3-3"
		boosted = loc.search == "?test=3-3-boost" or loc.hash == "#test=3-3-boost"
		red = loc.search == "?test=scarlet" or loc.hash == "#test=scarlet"
		watch = loc.search == "?test=scarlet-dodge" or loc.hash == "#test=scarlet-dodge"
		manor = loc.search == "?test=manor" or loc.hash == "#test=manor"
	if live and (test_slot or boosted or red or watch or manor):
		checkpoint.load_fixture(self, boosted, red or watch, watch, manor)
	else:
		book.open(self)
		if live:
			checkpoint.open(self)
	touch_ui = DisplayServer.is_touchscreen_available()
	get_viewport().size_changed.connect(clear_controls)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(field)
	add_child(hud)
	hud.draw.connect(render_hud)
	hud.draw.connect(draw_gutters)
	canvas = self
	if live and vertical:
		open_vertical()


func open_vertical():
	tall = PortraitRun.new()
	tall.enter(self)


func hero_box(i):
	return Rect2(646 + 273 * i, 151, 253, 360)


func choice_box(i):
	return Rect2(60 + (3 - choice_count()) * 196 + i * 392, 121, 376, 468)


func action_hit(box, point):
	if fixed_wheel:
		var side = -1 if box == TOUCH_SKILL else 1
		return point.distance_to(WHEEL_CENTER + Vector2(94 * side, 0)) <= 45
	return box.has_point(point)


func quick_box(i):
	if touch_ui and fixed_wheel:
		return Rect2(1000 + 89 * i, 490 if i != 1 else 469, 84, 102)
	if touch_ui:
		return Rect2(998, 292 + 102 * i, 266, 96)
	return Rect2(998, 510 + 69 * i, 264, 65)


func choice_count():
	return standby.size() if standby_view else 3


func confirm_choice(index):
	if standby_view:
		deploy_gift(index)
		standby_view = false
		card_select = 0
	else:
		pick(index)
	checkpoint.save(self, true)


func standby_box():
	var header = TOUCH_DETAIL if touch_ui else DETAIL
	return Rect2(header.end.x - 139, header.position.y, 139, header.size.y)


func can_read_offers(stored = false):
	return (
		not practice
		and not trial_active
		and not spell_lab
		and (not standby.is_empty() if stored else not offers.is_empty())
		and (mode == Mode.PLAY or (mode == Mode.PAUSE and resume_mode == Mode.PLAY))
	)


func read_offers(slot = 0, stored = false):
	if (
		not can_read_offers(stored)
		or slot < 0
		or slot >= (standby.size() if stored else offers.size())
	):
		return
	standby_view = stored
	choice_origin = mode
	clear_controls(true)
	card_select = slot
	mode = Mode.CHOICE


func _exit_tree():
	if tall:
		tall.buttons.clear()
	checkpoint.save(self, true)
	if background_callback != null:
		var doc = JavaScriptBridge.get_interface("document")
		doc.removeEventListener("visibilitychange", background_callback)
		doc.removeEventListener("freeze", background_callback)
		JavaScriptBridge.get_interface("window").removeEventListener(
			"pagehide", background_callback
		)


func _web_background(args):
	if args[0].type == "visibilitychange" and not JavaScriptBridge.get_interface("document").hidden:
		return
	background_pause()


func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		background_pause()


func background_pause():
	clear_controls()
	if mode in [Mode.PLAY, Mode.RETREAT, Mode.DIALOGUE, Mode.DECLARE, Mode.FINALE]:
		pause_game()
	else:
		checkpoint.save(self, true)


func pause_game():
	resume_mode = mode
	clear_controls(true)
	mode = Mode.PAUSE
	checkpoint.save(self, true)


func practice_switch():
	return Rect2(1001, 404 if touch_ui else 597, 260, 78)


func switch_counter():
	echoes.clear()
	levels[3] = (levels[3] + 1) % (MAX_AID_LEVEL + 1)
	stack = 0
	graze_cd = 0
	counter_flash = 0


func return_home():
	book.finish(self)
	if drill:
		drill = null
		spell_lab = false
		act = -1
		mode = Mode.TRAINING
		journal.lab.opened = true
		return
	if checkpoint.fixture:
		if OS.has_feature("web"):
			var loc = JavaScriptBridge.get_interface("location")
			if loc.protocol in ["https:", "http:"]:
				JavaScriptBridge.get_interface("history").replaceState(null, "", loc.pathname)
		checkpoint = preload("res://run_checkpoint.gd").new()
		book = preload("res://chronicle.gd").new()
		journal = preload("res://journal_ui.gd").new()
		start_run()
		hero = 0
		if is_inside_tree() and get_tree().current_scene == self:
			book.open(self)
			checkpoint.open(self)
	mode = Mode.MENU


func pause_music_box():
	return TEST_MUSIC if checkpoint.fixture or drill else PAUSE_MUSIC


func music_hover():
	return (
		(mode == Mode.MENU and MENU_MUSIC.has_point(mouse))
		or (mode == Mode.PAUSE and pause_music_box().has_point(mouse))
	)


func toggle_music():
	music_enabled = not music_enabled
	if music_enabled and music and music.volume == 0:
		music.volume = 0.6
	book.settings(self)


func music_button(rect):
	var title = "音乐  " + ("开" if music_enabled else "关")
	button(rect, title if touch_ui else title + "    [ M ]", false)


func continue_menu(key, point = null):
	if mode != Mode.MENU or not checkpoint.pending:
		return false
	if checkpoint.confirmation:
		if key == KEY_ESCAPE or (point != null and checkpoint.CANCEL.has_point(point)):
			checkpoint.confirmation = ""
		elif (
			key in [KEY_ENTER, KEY_KP_ENTER]
			or (point != null and checkpoint.REPLACE.has_point(point))
		):
			if checkpoint.confirmation == "classic":
				start_classic()
			else:
				plan()
		return true
	if key == KEY_R or (point != null and checkpoint.ACTION.has_point(point)):
		checkpoint.resume(self)
	elif key in [KEY_ENTER, KEY_KP_ENTER] or (point != null and START.has_point(point)):
		checkpoint.confirmation = "route"
	elif key == KEY_C or (point != null and RouteUI.CLASSIC.has_point(point)):
		checkpoint.confirmation = "classic"
	else:
		return false
	return true


func fire_box():
	if trial_active or watch_scarlet:
		return Rect2()
	match mode:
		Mode.PLAY:
			return TOUCH_FIRE if touch_ui else FIRE_SWITCH
		Mode.DECLARE:
			return DECLARE_FIRE
		Mode.PAUSE:
			if resume_mode in [Mode.PLAY, Mode.DECLARE]:
				return PAUSED_FIRE
	return Rect2()


func toggle_fire():
	if not fire_box().has_area():
		return
	set_ceasefire(not ceasefire)
	cue("capture" if ceasefire else "rank")
	checkpoint.save(self, true)


func fire_button():
	var box = fire_box()
	if not box.has_area():
		return
	var ink = GOLD if ceasefire else SKY
	var text = "停火中" if ceasefire else "开火中"
	var hotkey = "G" if mode == Mode.PAUSE else "F"
	if mode != Mode.PLAY:
		button(
			box,
			("恢复射击" if ceasefire else "停止射击") + ("" if touch_ui else "  [" + hotkey + "]"),
			ceasefire
		)
		return
	hud.draw_rect(box, Color("552e40") if ceasefire else Color("162d46"))
	trim(box, WHITE if box.has_point(mouse) else ink)
	if not touch_ui:
		mid(text + " [F]", box.get_center().x, 65, 18, ink, true)
		return
	mid(text, box.get_center().x, 43, 16, ink, true)
	mid("点开火" if ceasefire else "点停火", box.get_center().x, 70, 15, WHITE)


func tap(point: Vector2, pointer := MOUSE_POINTER):
	mouse = point
	if fire_box().has_point(point):
		toggle_fire()
		return
	if continue_menu(KEY_NONE, point):
		return
	var tab = damage_at(point)
	if tab >= 0:
		damage_tab = tab
		return
	if RouteUI.tap(self, point) or journal.tap(self, point):
		return
	if mode == Mode.PAUSE and drill and RESET_TEST.has_point(point):
		retry()
		return
	if mode == Mode.PAUSE and checkpoint.fixture and RESET_TEST.has_point(point):
		checkpoint.resume(self)
		return
	if music_hover():
		toggle_music()
		return
	if intermission():
		intermission_tap(point)
		return
	match mode:
		Mode.DIALOGUE:
			advance_dialogue(Intro.SKIP.has_point(point))
		Mode.MENU:
			for i in 2:
				if hero_box(i).has_point(mouse):
					hero = i
			if DIFFICULTY.has_point(mouse):
				hard = not hard
				book.settings(self)
			elif START.has_point(mouse):
				plan()
			elif PRACTICE.has_point(mouse):
				start_practice()
			elif GUIDE.has_point(mouse):
				mode = Mode.GUIDE
		Mode.GUIDE:
			if BACK.has_point(mouse):
				mode = Mode.MENU
		Mode.PLAY:
			if (TOUCH_PAUSE if touch_ui or trial_active else PAUSE).has_point(mouse):
				pause_game()
			elif practice and practice_switch().has_point(mouse):
				switch_counter()
			elif can_read_offers(true) and standby_box().has_point(mouse):
				read_offers(0, true)
			elif touch_ui and not trial_active and offers and TOUCH_DETAIL.has_point(mouse):
				read_offers()
			elif touch_ui and not stick.concentrated() and pointer >= 0 and mouse.x >= 640:
				stick.press_slow(pointer)
				started_with_standby = not offers and not standby.is_empty()
				action_started = Time.get_ticks_msec()
				action_origin = point
				action_offset = Vector2.ZERO
				action_dragged = false
				tapped_card = -1
				if not trial_active and (offers or fixed_wheel):
					var cards = wheel_cards()
					for i in cards.size():
						if quick_box(wheel_column(i, cards.size())).has_point(point):
							tapped_card = cards[i]
			elif touch_ui and action_hit(TOUCH_SKILL, mouse):
				activate()
			elif touch_ui and action_hit(TOUCH_SPELL, mouse):
				spell()
			elif not trial_active and not offers.is_empty():
				if (TOUCH_DETAIL if touch_ui else DETAIL).has_point(mouse):
					read_offers()
				else:
					for i in 3:
						if quick_box(i).has_point(mouse):
							read_offers(i)
							break
		Mode.CHOICE:
			if (touch_ui or choice_origin == Mode.PAUSE) and TOUCH_BACK.has_point(mouse):
				mode = choice_origin
				standby_view = false
				return
			for i in choice_count():
				if choice_box(i).has_point(mouse):
					confirm_choice(i)
					return
		Mode.PAUSE, Mode.RESULT:
			if mode == Mode.PAUSE and can_read_offers(true) and PAUSE_STANDBY.has_point(mouse):
				read_offers(0, true)
			elif mode == Mode.PAUSE and pause_offer_box().has_point(mouse):
				read_offers()
			elif HOME.has_point(mouse):
				return_home()
			elif AGAIN.has_point(mouse):
				if mode == Mode.PAUSE:
					mode = resume_mode
				else:
					retry()


# Web touch identifiers are signed 32-bit values. Reserve negative IDs for
# the idle and mouse sentinels while preserving all 32 bits of each touch.
func touch_id(index: int) -> int:
	return index & 0xffffffff


# Preserve Godot's full input surface, including its existing letterbox.
# Only shrink the battle, and only by the extra space needed for both thumbs.
func thumb_scale(pixels: Vector2i) -> float:
	if not touch_ui or pixels.y <= 0 or pixels.x <= pixels.y:
		return 1.0
	if thumb_space == ThumbSpace.OFF or (thumb_space == ThumbSpace.AUTO and not installed_app):
		return 1.0
	if (
		mode
		not in [
			Mode.PLAY,
			Mode.PAUSE,
			Mode.CHOICE,
			Mode.DECLARE,
			Mode.DIALOGUE,
			Mode.FINALE,
			Mode.RETREAT
		]
	):
		return 1.0
	var fraction = 0.19 if thumb_space == ThumbSpace.WIDE else 0.15
	var aspect = float(pixels.x) / pixels.y
	return minf(1.0, maxf(1.0, aspect * 720 / 1280) * (1 - 2 * fraction))


func play_transform() -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * play_scale, 0.0, FULL.get_center() * (1.0 - play_scale))


func draw_gutters():
	if play_scale >= 1.0:
		return
	# Cover attacks that normally extend beyond the clipped 1280 x 720 field.
	hud.draw_rect(Rect2(-640, -360, 2560, 360), Color.BLACK)
	hud.draw_rect(Rect2(-640, 720, 2560, 360), Color.BLACK)
	hud.draw_rect(Rect2(-640, 0, 640, 720), Color.BLACK)
	hud.draw_rect(Rect2(1280, 0, 640, 720), Color.BLACK)


func _input(event):
	if event is InputEventKey and event.echo:
		return
	if tall:
		tall.input(self, event)
		return
	if mode == Mode.MENU and event.is_pressed():
		if (
			(event is InputEventKey and event.keycode == KEY_P)
			or (
				(event is InputEventScreenTouch or event is InputEventMouseButton)
				and PortraitRun.ENTRY.has_point(event.position)
			)
		):
			open_vertical()
			return
	# Do not include camera shake in the hit boxes.
	if (
		play_scale < 1.0
		and (
			event is InputEventScreenTouch
			or event is InputEventScreenDrag
			or event is InputEventMouse
		)
	):
		event = event.xformed_by(play_transform().affine_inverse())
	handle_input(event)
	if (
		checkpoint.active
		and (
			event is InputEventKey
			or event is InputEventScreenTouch
			or event is InputEventMouseButton
		)
		and event.is_pressed()
	):
		checkpoint.save(self, mode in [Mode.GIFT, Mode.ROUTE])


func handle_input(event):
	if event is InputEventScreenTouch:
		var finger_id = touch_id(event.index)
		touch_ui = true
		if not event.pressed or event.canceled:
			if finger_id == stick.slow_finger and not trial_active:
				if action_dragged and not event.canceled and mode == Mode.PLAY:
					if event.position.distance_to(action_origin) >= 52:
						confirm_slide()
				elif (
					not event.canceled
					and Time.get_ticks_msec() - action_started <= 250
					and not action_dragged
					and mode == Mode.PLAY
					and event.position.distance_to(action_origin) < DRAG_THRESHOLD
				):
					if action_hit(TOUCH_SKILL, action_origin):
						activate()
					elif action_hit(TOUCH_SPELL, action_origin):
						spell()
					elif tapped_card >= 0 and not trial_active:
						var cards = wheel_cards()
						for i in cards.size():
							if (
								quick_box(wheel_column(i, cards.size())).has_point(action_origin)
								and cards[i] == tapped_card
							):
								read_offers(i, wheel_stored())
								break
				reset_slide()
			stick.release(finger_id)
		elif (
			mode != Mode.PLAY
			or event.position.x >= 640
			or not stick.begin(finger_id, event.position)
		):
			tap(event.position, finger_id)
		return
	if event is InputEventScreenDrag:
		var finger_id = touch_id(event.index)
		if mode == Mode.PLAY and finger_id == stick.slow_finger:
			if event.position.distance_to(action_origin) >= DRAG_THRESHOLD:
				action_dragged = true
			aim_slide(event.position)
		stick.drag(finger_id, event.position, mode == Mode.PLAY)
		return
	if event is InputEventMouseMotion:
		mouse = event.position
		if mode in [Mode.FORK, Mode.GIFT, Mode.CONTRACT] and fork_guard <= 0 and not skip_pending:
			for i in 3:
				if offer_box(i).has_point(mouse):
					card_select = i
		if mode == Mode.CHOICE:
			for i in choice_count():
				if choice_box(i).has_point(mouse):
					card_select = i
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not event.canceled:
			tap(event.position)
		else:
			stick.release(MOUSE_POINTER)
		return
	if not event is InputEventKey or not event.pressed:
		return
	var k = event.keycode
	if continue_menu(k):
		return
	if RouteUI.key(self, k) or journal.key(self, k):
		return
	if (mode in [Mode.PLAY, Mode.DECLARE] and k == KEY_F) or (mode == Mode.PAUSE and k == KEY_G):
		toggle_fire()
		return
	if k == KEY_V and can_read_offers(true):
		read_offers(0, true)
		return
	if k == KEY_M:
		toggle_music()
		return
	var enter = k in [KEY_ENTER, KEY_KP_ENTER]
	if intermission():
		intermission_key(k, enter)
		return
	match mode:
		Mode.DIALOGUE:
			if enter or k in [KEY_Z, KEY_SPACE, KEY_ESCAPE]:
				advance_dialogue(k == KEY_ESCAPE)
		Mode.MENU:
			if k == KEY_N:
				hard = not hard
				book.settings(self)
			if k == KEY_T:
				start_practice()
			if k in [KEY_LEFT, KEY_A, KEY_1]:
				hero = 0
			if k in [KEY_RIGHT, KEY_D, KEY_2]:
				hero = 1
			if k == KEY_H:
				mode = Mode.GUIDE
			if enter:
				plan()
		Mode.GUIDE:
			if enter or k in [KEY_ESCAPE, KEY_H]:
				mode = Mode.MENU
		Mode.PLAY:
			if practice and k == KEY_T:
				switch_counter()
			if k == KEY_Q:
				read_offers(0, upper_stored())
			if not trial_active and k in [KEY_1, KEY_2, KEY_3] and k - KEY_1 < wheel_cards().size():
				read_offers(k - KEY_1, upper_stored())
			if k in [KEY_P, KEY_ESCAPE]:
				pause_game()
			if k == KEY_SPACE:
				spell()
			if k == KEY_E:
				activate()
		Mode.PAUSE:
			if k == KEY_R and drill:
				retry()
			elif k == KEY_R and checkpoint.fixture:
				checkpoint.resume(self)
			elif k == KEY_F:
				read_offers()
			elif enter or k in [KEY_P, KEY_ESCAPE]:
				mode = resume_mode
			if k == KEY_Q:
				return_home()
		Mode.CHOICE:
			if k in [KEY_Q, KEY_ESCAPE]:
				mode = choice_origin
				standby_view = false
				return
			if k in [KEY_LEFT, KEY_A]:
				card_select = posmod(card_select - 1, choice_count())
			if k in [KEY_RIGHT, KEY_D]:
				card_select = (card_select + 1) % choice_count()
			if k in [KEY_1, KEY_2, KEY_3] and k - KEY_1 < choice_count():
				card_select = k - KEY_1
			if enter:
				confirm_choice(card_select)
		Mode.RESULT:
			if not spell_lab and k >= KEY_1 and k <= KEY_4:
				damage_tab = k - KEY_1
			if enter or k == KEY_R:
				retry()
			if k == KEY_ESCAPE:
				return_home()


func _physics_process(dt):
	page_guard = maxf(0, page_guard - dt)
	if fork_guard > 0:
		fork_guard = maxf(0, fork_guard - dt)
	if mode in [Mode.RETREAT, Mode.DIALOGUE, Mode.DECLARE, Mode.FINALE]:
		var declaring = mode == Mode.DECLARE
		tick_intro(dt)
		if declaring and mode == Mode.PLAY:
			journal.lab.discover(self)
		return
	if mode != Mode.PLAY:
		return
	update_inspection(dt)
	if mode != Mode.PLAY:
		return
	if hit_stop > 0:
		hit_stop = maxf(0, hit_stop - dt)
		return
	var axis = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	axis += Vector2(
		int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	)
	var slow = Input.is_key_pressed(KEY_SHIFT) or stick.concentrated()
	if stick.finger != -1:
		axis = stick.axis()
	var in_trial = trial_active
	step(dt, axis, slow)
	if in_trial and not trial_active:
		hit_stop = 0
	update_readiness(dt)
	if (
		RouteUI.active(self)
		or intermission()
		or mode in [Mode.RETREAT, Mode.DIALOGUE, Mode.DECLARE, Mode.FINALE]
	):
		clear_controls()
		card_select = 0


func wants_hall():
	return (
		lake_clear
		or (not practice and not spell_lab and phase in [1, 2])
		or (clock > 1.0 and book.reached_hall())
	)


func load_hall(dt):
	if cavern or (not hall_requested and not wants_hall()):
		return
	if stage_packs:
		hall_poll -= dt
		if hall_poll > 0:
			return
		hall_poll = 0.25
		if not hall_requested:
			hall_requested = true
			stage_packs.request("hall")
			return
		if hall_retry > 0:
			if clock >= hall_retry:
				hall_retry = 0
				stage_packs.retry("hall")
			return
		var state = stage_packs.status("hall")
		if state == "loading":
			return
		if state != "ready" or not ProjectSettings.load_resource_pack("/tmp/hall.pck"):
			hall_retry = clock + 10
			return
	cavern = load("res://assets/cavern.png")


func _process(dt):
	load_hall(dt)
	if mode == Mode.PLAY:
		update_meters(dt)
		offer_preview = maxf(0, offer_preview - dt)
		aid_time = maxf(0, aid_time - dt)
		skill_flash = maxf(0, skill_flash - dt)
		spell_flash = maxf(0, spell_flash - dt)
	if not tall:
		book.track(self)
		book.finish(self)
		checkpoint.save(self)
	music.update(self, dt)
	play_scale = thumb_scale(get_window().size)
	transform = play_transform()
	if mode == Mode.FINALE and shake_enabled and not finale.timeout:
		var age = intro_elapsed - Finale.BREAK_AT
		if age >= 0 and age < 0.26:
			position += Vector2(sin(118 * age), sin(159 * age)) * 6 * (1 - age / 0.26)
	if shake_enabled and flash > 0.08 and mode == Mode.PLAY:
		position += Vector2(sin(flash * 148), cos(flash * 112)) * flash * 13
	if tall:
		tall.layout(self)
	clock += dt
	field.visible = mode in [Mode.PLAY, Mode.CHOICE, Mode.PAUSE]
	var hand = false
	match mode:
		Mode.DIALOGUE:
			hand = true
		Mode.RETREAT, Mode.DECLARE, Mode.FINALE:
			hand = false
		Mode.MENU:
			hand = (
				hero_box(0).has_point(mouse)
				or hero_box(1).has_point(mouse)
				or DIFFICULTY.has_point(mouse)
				or PRACTICE.has_point(mouse)
				or START.has_point(mouse)
				or (checkpoint.pending and checkpoint.ACTION.has_point(mouse))
				or PortraitRun.ENTRY.has_point(mouse)
				or GUIDE.has_point(mouse)
			)
		Mode.PLAY:
			hand = (
				(TOUCH_PAUSE if touch_ui else PAUSE).has_point(mouse)
				or (practice and practice_switch().has_point(mouse))
			)
			hand = hand or (can_read_offers(true) and standby_box().has_point(mouse))
			if not trial_active and not offers.is_empty():
				hand = hand or (TOUCH_DETAIL if touch_ui else DETAIL).has_point(mouse)
				for i in 3:
					hand = hand or quick_box(i).has_point(mouse)
		Mode.CHOICE:
			hand = (touch_ui or choice_origin == Mode.PAUSE) and TOUCH_BACK.has_point(mouse)
			for i in choice_count():
				hand = hand or choice_box(i).has_point(mouse)
		Mode.GUIDE:
			hand = BACK.has_point(mouse)
		Mode.FORK, Mode.CONTRACT, Mode.GIFT, Mode.NOMINATE:
			hand = intermission_hover(mouse)
		_:
			hand = AGAIN.has_point(mouse) or HOME.has_point(mouse) or damage_at(mouse) >= 0
			hand = hand or (can_read_offers() and pause_offer_box().has_point(mouse))
			hand = hand or (can_read_offers(true) and PAUSE_STANDBY.has_point(mouse))
	Input.set_default_cursor_shape(
		(
			Input.CURSOR_POINTING_HAND
			if (
				hand
				or (checkpoint.fixture and mode == Mode.PAUSE and RESET_TEST.has_point(mouse))
				or RouteUI.hover(self)
				or fire_box().has_point(mouse)
				or music_hover()
				or journal.hover(self)
			)
			else Input.CURSOR_ARROW
		)
	)
	queue_redraw()
	hud.queue_redraw()


func label(s, x, y, size, c = WHITE, width = -1, align = HORIZONTAL_ALIGNMENT_LEFT, title = false):
	var font = SERIF if title else SANS
	if c != DARK:
		canvas.draw_string(font, Vector2(x + 1, y + 2), s, align, width, size, Color("030a1aab"))
	canvas.draw_string(font, Vector2(x, y), s, align, width, size, c)


func mid(s, x, y, size, c = WHITE, title = false):
	label(s, x - 340, y, size, c, 680, CENTER, title)


func line(x, y, x2, y2, c = RULE, w = 1.0):
	canvas.draw_line(Vector2(x, y), Vector2(x2, y2), c, w, true)


func diamond(x, y, r, c):
	if r < 0.5:  # Subpixel quads can collapse during triangulation near the end of a fade.
		return
	canvas.draw_colored_polygon(
		PackedVector2Array(
			[Vector2(x - r, y), Vector2(x, y - r), Vector2(x + r, y), Vector2(x, y + r)]
		),
		c
	)


func trim(r, c = GOLD):
	canvas.draw_rect(r, c, false, 1.2)
	for x in [r.position.x, r.end.x]:
		for y in [r.position.y, r.end.y]:
			var dx = signf(r.get_center().x - x)
			var dy = signf(r.get_center().y - y)
			line(x + dx * 17, y, x, y + dy * 17, c, 1.5)
			diamond(x, y, 4, c)


func button(r, s, primary = true):
	var hover = r.has_point(mouse)
	var c = Color("e64263") if hover else Color("b7284c")
	if not primary:
		c = Color("2a4269") if hover else DARK
	canvas.draw_rect(r, c)
	trim(r.grow(-4), GOLD if primary or hover else MUTED)
	mid(s, r.get_center().x, r.get_center().y + 8, 23, WHITE, true)


func bar(x, y, w, h, value, c):
	canvas.draw_rect(Rect2(x, y, w, h), Color("34405d"))
	canvas.draw_rect(Rect2(x, y, w * clampf(value, 0, 1), h), c)


func wheel_mark(id, r):
	var ink = HUES[id]
	var pos = r.get_center()
	var radius = r.size.x * 0.45
	canvas.draw_rect(r, DARK)
	canvas.draw_circle(pos, radius, Color(ink, 0.18))
	canvas.draw_arc(pos, radius, 0, TAU, 44, ink, 1.3, true)
	for n in 4:
		var edge = pos + Vector2.from_angle(n * PI / 2 + PI / 4) * radius
		canvas.draw_circle(edge, maxf(radius * 0.065, 1), ink)
	mid(MARKS[id], pos.x, pos.y + radius * 0.46, int(radius * 1.32), ink, true)


# Hero textures have no aid mark. Every aid portrait carries the exact
# glyph and color used by the corresponding wheel slot.
func portrait(subject, r):
	if subject is Texture2D:
		canvas.draw_texture_rect(subject, r, false)
		canvas.draw_rect(r, Color("f4ddb488"), false, 1)
		return
	var ink = HUES[subject]
	canvas.draw_texture_rect(ALLY[subject], r, false)
	canvas.draw_rect(r, ink, false, 1)
	var radius = clampf(r.size.x * 0.24, 8.5, 26)
	var center = (r.end - Vector2.ONE * (radius - 2)).round()
	canvas.draw_circle(center, radius + 1, DARK)
	canvas.draw_arc(center, radius, 0, TAU, 32, ink, 1.2, true)
	var size = roundi(radius * 1.52)
	mid(MARKS[subject], center.x, center.y + roundi(size * 0.36), size, ink, true)


func pair_portraits(i, x, y, size):
	for j in 2:
		portrait(BONDS[i][j], Rect2(x + j * (size + 3), y, size, size))


func yin(p, r, c):
	canvas.draw_circle(p, r, c, true, -1, true)
	canvas.draw_arc(p, r / 2, 0, PI, 32, DARK, r, true)
	for i in [-1, 1]:
		var center = p + Vector2(i * r / 2, 0)
		canvas.draw_circle(center, r / 2, c if i == 1 else DARK, true, -1, true)
		canvas.draw_circle(center, r / 7, DARK if i == 1 else c, true, -1, true)
	canvas.draw_arc(p, r + 3, 0, TAU, 64, c, 1, true)


# Both arcs stay centred on the hit point, even at the edge of the field.
const METER_RADIUS := 72.0
const METER_HALF_ANGLE := PI * 0.28
const METER_FLASH := 0.72
var last_left := -1
var last_right := -1
var left_flash := 0.0
var right_flash := 0.0
var lost_segment := -1


func reset_meters():
	last_left = -1
	last_right = -1
	left_flash = 0.0
	right_flash = 0.0
	lost_segment = -1


func left_slots():
	if trial_active:
		return TRIAL_HITS if trial == Trial.SAFE else TRIAL_GRAZES
	return 1 if spell_lab else 5


func left_value():
	if trial_active:
		return (
			maxi(0, TRIAL_HITS - trial_hits)
			if trial == Trial.SAFE
			else mini(trial_grazes, TRIAL_GRAZES)
		)
	return practice_hits if practice else hp


func right_value():
	return trial_time if trial_active else sp / 20.0


func update_meters(dt):
	left_flash = maxf(0, left_flash - dt)
	right_flash = maxf(0, right_flash - dt)
	var left = left_value()
	var right = floori(right_value())
	if last_left >= 0 and left != last_left:
		left_flash = METER_FLASH
		lost_segment = last_left - 1 if left < last_left else -1
	if last_right >= 0 and right != last_right:
		if not trial_active or right in [4, 8, 9, 10, 11]:
			right_flash = METER_FLASH
	last_left = left
	last_right = right


func meter_angle(side, fraction):
	# Mirror the same bottom-to-top fill on both sides.
	return (PI if side < 0 else 0.0) + side * METER_HALF_ANGLE * (1.0 - 2.0 * fraction)


func draw_meter(side, slots, value, ink, pulse, breathing):
	var opacity = 0.39
	if breathing:
		opacity += 0.14 + 0.12 * sin(clock * 3.4)
	opacity = lerpf(opacity, 0.82, smoothstep(0.0, 0.52, pulse))
	var health = side < 0 and not trial_active
	var gap = (3.6 if health else 0.9) / METER_RADIUS
	if health:
		opacity = lerpf(0.70, 0.97, smoothstep(0.0, 0.52, pulse))
	var width = 6.5 if health else 4.0
	for i in slots:
		var a = meter_angle(side, float(i) / slots) - side * gap
		var b = meter_angle(side, float(i + 1) / slots) + side * gap
		draw_arc(
			player,
			METER_RADIUS,
			a,
			b,
			16,
			Color(DARK, 0.83 if health else 0.32),
			9.0 if health else 6.0,
			true
		)
		draw_arc(
			player,
			METER_RADIUS,
			a,
			b,
			16,
			Color(WHITE, 0.18 if health else 0.13),
			width - 0.5,
			true
		)
		var fill = clampf(value - i, 0, 1)
		if fill > 0:
			draw_arc(
				player, METER_RADIUS, a, lerpf(a, b, fill), 16, Color(ink, opacity), width, true
			)
		elif side < 0 and i == lost_segment and pulse > 0.48:
			draw_arc(
				player, METER_RADIUS, a, b, 16, Color(WHITE, (pulse - 0.48) / 0.24), width, true
			)


func meter_notice(side, text, pulse, ink):
	if pulse <= 0:
		return
	var center = player + Vector2(side * 100, 33)
	if not AREA.grow(-30).has_point(center):
		return
	var pos = center + Vector2(-52, 6)
	var alpha = minf(1, pulse * 4)
	draw_string_outline(SANS, pos, text, CENTER, 104, 17, 4, Color(DARK, alpha))
	draw_string(SANS, pos, text, CENTER, 104, 17, Color(ink, alpha))


# This layer is below hostile bullets. Exact values stay available in the sidebar.
func draw_local_status():
	if trial_active and (trial_intro > 0 or trial_break > 0):
		return
	if ceasefire and not trial_active:
		var p = player + Vector2(0, -46 if player.y > 80 else 46)
		draw_circle(p, 10, Color(DARK, 0.74))
		draw_arc(p, 9, 0, TAU, 20, Color(GOLD, 0.86), 1.8, true)
		draw_line(p - Vector2(6, 6), p + Vector2(6, 6), GOLD, 2, true)
	var left = left_value()
	var slots = left_slots()
	if trial_active:
		var bold = trial == Trial.BOLD
		var complete = bold and left == slots
		var goal_ink = READY_SKILL if complete else (SKY if bold else ROSE)
		var timer_ink = GOLD if TRIAL_SECONDS - trial_time <= 3 else SKY
		draw_meter(-1, slots, left, goal_ink, left_flash, complete)
		draw_meter(1, int(TRIAL_SECONDS), right_value(), timer_ink, right_flash, false)
		if not bold:
			meter_notice(-1, "容错 %d/%d" % [left, slots], left_flash, ROSE)
		meter_notice(1, "%d/%d 秒" % [int(trial_time), int(TRIAL_SECONDS)], right_flash, timer_ink)
		return
	if practice:
		meter_notice(-1, "受击 %d" % practice_hits, left_flash, ROSE)
	else:
		draw_meter(-1, slots, left, ROSE, left_flash, false)
		meter_notice(-1, "%d/%d" % [left, slots], left_flash, ROSE)
	draw_meter(1, sp_limit() / 20, right_value(), GOLD, right_flash, sp >= 100)
	meter_notice(1, "%d%%" % sp, right_flash, GOLD)


func _draw():
	canvas = self
	if tall and mode == Mode.MENU:
		return
	var second = (
		lake_clear
		and not trial_active
		and (
			mode
			not in [Mode.MENU, Mode.GUIDE, Mode.FORK, Mode.ARCHIVE, Mode.TRAINING, Mode.OPTIONS]
		)
	)
	draw_texture_rect(cavern if second and cavern else BG, FULL, false)
	if RouteUI.active(self):
		return
	if act >= 0 and mode not in [Mode.MENU, Mode.ARCHIVE, Mode.OPTIONS, Mode.GUIDE, Mode.TRAINING]:
		if incident == 0 and not in_ex:
			Manor.backdrop(self)
		elif incident in [1, 2] and not in_ex:
			Seasons.backdrop(self)
		else:
			Incidents.scene(self, incident, Rect2(0, 0, 984, 720))
	if mode == Mode.FINALE:
		finale.draw(self)
		return
	if (
		intermission()
		or mode in [Mode.DIALOGUE, Mode.DECLARE, Mode.ARCHIVE, Mode.TRAINING, Mode.OPTIONS]
	):
		return
	if mode in [Mode.MENU, Mode.GUIDE, Mode.RESULT, Mode.ARCHIVE]:
		for i in 90:
			var opacity = 0.70 * pow(i / 90.0, 2)
			draw_rect(Rect2(0, i * 8, 1280, 8), Color(0.01, 0.03, 0.11, opacity))
		for i in 52:
			var p = Vector2(
				fposmod(i * 267.2 + clock * 24 + sin(i + clock) * 16, 1300) - 10,
				fposmod(i * 97.45 + clock * (12 + i % 17), 740) - 10
			)
			draw_set_transform(p, i + clock, Vector2(1, 0.46))
			draw_circle(Vector2.ZERO, 2.5 + i % 4, Color("ffb5daaa"), true, -1, true)
		draw_set_transform(Vector2.ZERO)
		if mode not in [Mode.RESULT, Mode.ARCHIVE]:
			menu()
	else:
		draw_rect(FULL, Color("050c24a8"))
		if mode == Mode.PLAY and not trial_active:
			draw_entry_art()
		for patch in snow:
			draw_circle(patch.p, 70, Color(SKY, 0.15))
			draw_arc(patch.p, 70, 0, TAU, 48, Color(SKY, 0.55), 2, true)
		if touch_ui and mode == Mode.PLAY and not tall:
			draw_stick()
		if trial_active:
			enemy_shadow()
			draw_petals()
			draw_trial_ice()
			draw_arc(trial_pos, 58 + 6 * sin(trial_time * 6), 0, TAU, 60, SKY, 2, true)
			actor(2, trial_pos, 105, false)
		elif boss and boss.hp > 0 and mode != Mode.RETREAT:
			enemy_shadow()
		var can_blast = hero == 1 and not pools.is_empty() and skill_bond() >= 0
		for pool in pools:
			if can_blast and not pool.spent:
				draw_arc(pool.p, pool.r, 0, TAU, 64, Color(GOLD, 0.72), 2.5, true)
			draw_circle(pool.p, pool.r, Color(HUES[1], 0.12))
			if full_effects:
				sigil(pool.p, pool.r, HUES[1])
		for blade in blades:
			for i in 6:
				var a = i * TAU / 6 + blade.r * 0.01
				draw_arc(blade.p, blade.r, a, a + 0.81, 16, HUES[3], 4, true)
				draw_arc(blade.p, blade.r + 5, a + 0.4, a + 0.86, 10, WHITE, 2, true)
		if last_link >= 0 and full_effects and not trial_active:
			var u = (time - pulse_at) / 0.5
			if u >= 0 and u < 1:
				for i in 2:
					var start = i * PI + u * 2
					var ink = Color(HUES[BONDS[last_link][i]], (1 - u) * 0.85)
					draw_arc(player, 39 + 22 * u, start, start + 2.65, 24, ink, 3, true)
					if awakened(last_link):
						draw_arc(player, 45 + 22 * u, -start, -start + 1.9, 20, ink, 2, true)
		MagicFx.draw_casts(self)
		# Render feedback below actors and hostile bullets.
		if not trial_active and not tall:
			rank_badge()
		if mode == Mode.RETREAT:
			for i in departing.size():
				var p = retreat_position(i)
				var trail = p.lerp(departing[i].p, 0.15)
				draw_line(p, trail, Color(SKY, 0.48), 3, true)
				mob(departing[i], p)
		for e in enemies:
			if mode == Mode.RETREAT:
				continue
			if e.big:
				sigil(e.p, 63, SKY)
				if visiting():
					director.Road.draw_visitor(self, e, e.p)
				elif shade():
					draw_shade(e.p)
				elif phase == 4:
					crystal(e.p, time, e.blink > 0)
				else:
					actor(2, e.p, 105, e.blink > 0)
			else:
				mob(e, e.p)
		for s in shots:
			if s.kind in [3, 4]:
				draw_line(s.p - s.heading * 24, s.p, SKY, 5, true)
				diamond(s.p.x, s.p.y, 5, WHITE)
			elif s.kind == 0:
				draw_set_transform(s.p, s.v.angle())
				draw_rect(Rect2(-11, -4, 22, 8), Color("ff697f"))
				draw_rect(Rect2(-8, -3, 13, 6), WHITE)
				draw_set_transform(Vector2.ZERO)
			else:
				diamond(s.p.x, s.p.y, 9, GOLD)
				diamond(s.p.x, s.p.y, 5, WHITE)
		for fx in effects:
			if fx.has("link"):
				Duo.draw(self, fx)
				continue
			var a = fx.t / fx.d
			if fx.a == fx.b:
				if full_effects and fx.w <= 40:
					for i in 6:
						var dir = Vector2.from_angle(i * TAU / 6 + fx.a.x)
						draw_line(
							fx.a + dir * fx.w * (1 - a),
							fx.a + dir * fx.w * (1.35 - a),
							Color(fx.c, a),
							2.5,
							true
						)
				draw_arc(fx.a, fx.w * (1 - a * a), 0, TAU, 64, Color(fx.c, a), 4, true)
			else:
				draw_line(fx.a, fx.b, Color(fx.c, a * 0.65), fx.w * a, true)
				draw_line(fx.a, fx.b, Color(WHITE, a), fx.w * a * 0.25, true)
		if not trial_active and levels[4] == 3:
			draw_line(doll(0), doll(1), Color(HUES[4], 0.36), 6, true)
			draw_line(doll(0), doll(1), Color(WHITE, 0.8), 1.5, true)
		for i in 0 if trial_active else mini(2, levels[4]):
			var p = doll(i)
			draw_circle(p, 10, DARK)
			diamond(p.x, p.y, 9, GOLD)
			draw_circle(p, 4, WHITE)
		var entry_age = time - entry_start
		if (
			mode == Mode.PLAY
			and not trial_active
			and entry_age >= 0
			and entry_age < ENTRY_TITLE_TIME
		):
			if entry_age < ENTRY_RING_TIME:
				draw_aid_entry(entry_age)
			draw_entry_title(entry_age)
		if levels[2] and not trial_active and not ceasefire:
			draw_watch()
		if barrier_left > 0:
			draw_barrier()
		elif inv > 0:
			sigil(player, 41, GOLD)
		actor(hero, player, 68, false, player_opacity())
		if practice or focus or stick.precise():
			draw_arc(player, 36, 0, TAU, 48, SKY if focus else Color("ffffff88"), 1.6, true)
		if focus:
			for side in [-1, 1]:
				diamond(player.x + side * 36, player.y, 4, SKY)
		if mode == Mode.PLAY:
			draw_local_status()
		MagicFx.draw_graze(self)
		# The field child draws hostile bullets over these controls.
		if mode == Mode.PLAY and not trial_active:
			var keyboard = keyboard_wheel(Input.is_key_pressed(KEY_TAB))
			if (
				keyboard
				or (touch_ui and (tall or wheel_mode == Wheel.PLAYER))
				or (aid_time > 0.55 and (entry_left > 0 or not touch_ui or changed_links))
			):
				draw_player_choices(keyboard)
			if (
				not keyboard
				and (aid_time <= 0.55 or (touch_ui and not changed_links and entry_left <= 0))
			):
				draw_ready_notice()
		if flash > 0:
			draw_rect(AREA, Color(1, 0.1, 0.2, flash * (0.6 if full_effects else 0.23)))


func sigil(p, r, c):
	draw_arc(p, r, 0, TAU, 72, Color(c, 0.66), 1.8, true)
	draw_arc(p, r * 0.89, 0, TAU, 72, Color(c, 0.6), 1, true)
	for i in 6:
		var a = time + i * PI / 3
		draw_line(
			p + Vector2.from_angle(a) * r,
			p + Vector2.from_angle(a + 2 * PI / 3) * r,
			Color(c, 0.48),
			1.2,
			true
		)


func player_opacity():
	return 0.46 if inv > 0 else 1.0


func actor(id, p, w, blink, opacity = 1.0):
	draw_texture_rect_region(
		ACTORS,
		Rect2(p - Vector2.ONE * w / 2, Vector2.ONE * w),
		Rect2(724 * id, 0, 724, 724),
		Color(1.45, 1.45, 1.45, 0.85) if blink else Color(1, 1, 1, opacity)
	)


const LAKE_FAIRY = preload("res://assets/lake_fairy.png")


func mob(e, p):
	if not magic.beams.is_empty():
		draw_circle(p, 23, Color("091631bb"), true, -1, true)
	var c = director.COLORS[e.get("role", director.FAN)]
	if "role" in e and mode != Mode.RETREAT:
		director.warning(self, e, p)
	if "route" in e:
		if act >= 0:
			if director.Road.is_visitor(self, e):
				director.Road.draw_visitor(self, e, p)
			else:
				director.Road.draw_spirit(self, e, p)
			return
		var w = 78 if e.role == director.ELITE else (53 if e.fairy else 39)
		var tilt = clampf(e.get("motion", Vector2.ZERO).x / 1100.0, -0.21, 0.21)
		var tint = Color(1.6, 1.6, 1.6) if e.blink > 0 else Color.WHITE
		if e.fairy:
			draw_circle(p, w * 0.45, Color(c, 0.18), true, -1, true)
		draw_set_transform(p, tilt)
		draw_texture_rect(LAKE_FAIRY, Rect2(-w * 0.5, -w * 0.5, w, w), false, tint)
		draw_set_transform(Vector2.ZERO)
		if e.fairy:
			diamond(p.x, p.y - w * 0.52, 5, c)
		return
	for j in [-1, 1]:
		var v = Vector2(j * 17, sin(time * 13 + p.x * 0.01) * 6 - 5)
		draw_circle(p + v, 8, Color(c, 0.6))
		draw_circle(p + v * 1.17, 4, WHITE)
	for i in 8:
		draw_circle(p + Vector2.from_angle(i * PI / 4 + time) * 10, 7, c)
	draw_circle(p, 12, DARK if e.blink <= 0 else WHITE)
	for j in [-1, 1]:
		draw_circle(p + Vector2(j * 4, -1), 2.6, WHITE)
	if e.fairy:
		diamond(p.x, p.y - 16, 6, ROSE)


func menu():
	journal.menu(self)
	music_button(MENU_MUSIC)
	button(DIFFICULTY, ("困难" if hard else "普通") + ("   切换" if touch_ui else "   [ N ]"), false)
	if hard:
		label("交错增援", 513, 137, 15, GOLD)
		label("符卡追加对射", 513, 160, 15, GOLD)
	if checkpoint.warning:
		mid(checkpoint.warning, 315, 608, 15, ROSE)
	if checkpoint.pending:
		checkpoint.draw(self)
	else:
		yin(Vector2(92, 438), 18, GOLD)
		label("异 变 调 查    /    E C H O E S", 128, 445, 17, GOLD)
		line(404, 438, 500, 438, GOLD)
		diamond(502, 438, 4, GOLD)
		label("幻想乡", 65, 568, 106, WHITE, -1, 0, true)
		draw_rect(Rect2(413, 482, 41, 84), Color("ab2144"))
		draw_rect(Rect2(416, 485, 35, 78), GOLD, false)
		for i in 2:
			mid("异变"[i], 434, 516 + i * 35, 25, WHITE, true)
	button(PRACTICE, "擦弹练习" if touch_ui else "擦弹练习   [ T ]", false)
	line(646, 101, 799, 101, GOLD)
	diamond(800, 101, 5, GOLD)
	line(1019, 101, 1172, 101, GOLD)
	diamond(1018, 101, 5, GOLD)
	mid("选择自机", 909, 112, 34, WHITE, true)
	for i in 2:
		var r = hero_box(i)
		var selected = i == hero
		var c = ROSE if i == 0 else GOLD
		var x = r.get_center().x
		if selected:
			draw_rect(r.grow(5), Color(GOLD, 0.18))
		draw_rect(r, DARK)
		portrait(ART[i], Rect2(r.position + Vector2(6, 6), Vector2(241, 241)))
		line(r.position.x + 6, 399, r.end.x - 6, 399, c, 2)
		mid(HERO[i], x, 446, 29, WHITE, true)
		mid(["追踪灵符 · 判定点更小", "预判星弹 · 低速向上贯穿"][i], x, 481, 17, c)
		if not selected:
			draw_rect(r, Color("08112b32"))
		trim(r, GOLD if selected else (WHITE if r.has_point(mouse) else RULE))
		if selected:
			draw_rect(r.grow(-3), GOLD, false, 1)
			diamond(x, 399, 17, GOLD)
			diamond(x, 399, 13, DARK)
			line(x - 6, 399, x - 1, 404, GOLD, 2)
			line(x - 1, 404, x + 6, 394, GOLD, 2)
	button(PortraitRun.ENTRY, "竖版红雾" if touch_ui else "竖版红雾  [ P ]", false)
	button(RouteUI.CLASSIC, "雾之湖" if touch_ui else "雾之湖  [ C ]", false)
	button(START, "三幕调查   ›" if touch_ui else "三幕调查  [ Enter ]")
	mid(
		"触控说明" if touch_ui else "操作说明   [ H ]",
		909,
		650,
		18,
		GOLD if GUIDE.has_point(mouse) else MUTED
	)


func render_hud():
	canvas = hud
	if tall:
		tall.draw(self)
		return
	if RouteUI.active(self):
		RouteUI.draw(self)
		return
	if lake_clear and not cavern and not trial_active and mode == Mode.PLAY:
		mid("背景加载失败，自动重试" if hall_retry > 0 else "正在加载回廊背景", 492, 683, 16, GOLD)
	match mode:
		Mode.MENU, Mode.FINALE:
			return
		Mode.DIALOGUE, Mode.DECLARE:
			Intro.render(self)
			if mode == Mode.DECLARE and fire_box().has_area():
				fire_button()
				mid("整卡停火、无伤、不用技能或符卡，撑到结束可无射击收取", 855, 694, 17, GOLD)
		Mode.OPTIONS, Mode.ARCHIVE, Mode.TRAINING:
			journal.draw(self)
		Mode.RESULT:
			if spell_lab:
				journal.practice_result(self)
				return
			result_screen()
		Mode.FORK, Mode.GIFT, Mode.NOMINATE, Mode.CONTRACT:
			intermission_screen()
		Mode.GUIDE:
			guide_screen()
		_:
			status()
			if mode == Mode.CHOICE:
				choice_screen()
			if mode == Mode.PAUSE:
				hud.draw_rect(FULL, Color("040920d8"))
				if fire_box().has_area():
					mid("暂停 · 停火中" if ceasefire else "暂停 · 开火中", 516, 186, 29, GOLD, true)
					fire_button()
				else:
					mid("暂时休息", 640, 193, 52, GOLD, true)
				if checkpoint.fixture:
					var start = (
						"取证测试 · 第 40 秒挑战强化首领"
						if checkpoint.pending.state.enhanced
						else "测试起点 · 第三幕道中第三批"
					)
					if checkpoint.pending.get("scarlet", false):
						start = "红魔馆测试 · 从第一张符卡开始"
					if watch_scarlet:
						start = "红魔馆测试 · 已关闭伤害输出"
					if checkpoint.pending.get("manor", false):
						start = "红魔馆测试 · 第 40 秒道中首领"
					mid(start + "   /   不写入正式存档", 640, 226, 17, GOLD)
				elif checkpoint.active:
					var message = "已保存本局，返回选角后可继续调查" if not trial_active else "已保存本局，重新载入将从耐久宣告开始"
					mid(
						checkpoint.warning if checkpoint.warning else message,
						640,
						226,
						17,
						ROSE if checkpoint.warning else GOLD
					)
				if fire_box().has_area():
					mid("停火关闭自动攻击、反击和自动消弹", 640, 251, 17, SKY)
					mid("技能、符卡和手动援护仍可用，擦弹照常回灵", 640, 276, 17, WHITE)
				else:
					mid("耐久符卡 · 仅可移动、低速集中与擦弹" if trial_active else "继续后返回当前演出或战斗", 640, 264, 20)
				pause_offers()
				if not trial_active:
					treasure_list()
					if not practice and not spell_lab:
						pause_bonds()
				if investigating:
					mid(evidence_text(), 640, 542, 17, GOLD)
				if drill:
					button(RESET_TEST, "重试练习" if touch_ui else "重试练习 [ R ]", false)
				elif checkpoint.fixture:
					button(RESET_TEST, "重置测试" if touch_ui else "重置测试  [ R ]", false)
				music_button(pause_music_box())
				nav("继续战斗")
				if not practice and not spell_lab and upgrades:
					draw_lineup(628)


func treasure_list():
	TreasureUI.pause_list(self)


func pause_offer_box():
	var r = PAUSE_OFFERS
	if standby:
		r.position.y -= 24
	return r


func pause_offers():
	if trial_active:
		mid("生命与构筑已保留，继续后恢复挑战。", 640, 365, 19, MUTED)
		return
	if practice or resume_mode != Mode.PLAY:
		mid("擦弹可回复灵力，攒满后释放符卡清屏。", 640, 365, 19, MUTED)
		return
	if can_read_offers(true):
		button(PAUSE_STANDBY, ("待命援护  × %d" % standby.size()) + ("" if touch_ui else "   [ V ]"))
	if not can_read_offers():
		mid("暂无待选援助", 640, 365, 22, MUTED)
		return
	var r = pause_offer_box()
	hud.draw_rect(r, Color("29496c") if r.has_point(mouse) else Color("172e50"))
	trim(r.grow(-4), GOLD)
	for i in 3:
		portrait(offers[i], Rect2(r.position + Vector2(20 + i * 55, 19), Vector2(52, 52)))
	var title = "选择援助  × %d" % pending()
	label(
		title if touch_ui else title + "    [ F ]",
		610,
		r.position.y + 54,
		25,
		GOLD,
		241,
		CENTER,
		true
	)
	label("›", 850, r.position.y + 54, 28, GOLD)


func nav(action):
	button(HOME, "返回练习" if drill else ("退出测试" if checkpoint.fixture else "返回选角"), false)
	button(AGAIN, action)


func guide_screen():
	hud.draw_rect(FULL, Color("040920cc"))
	hud.draw_rect(Rect2(250, 61, 780, 600), DARK)
	trim(Rect2(259, 70, 762, 582))
	mid("操作说明", 640, 140, 36, GOLD, true)
	var keys = ["WASD / 方向键", "Shift", "E", "空格", "1 / 2 / 3", "Esc / P"]
	var desc = [
		"移动，魔理沙低速射击固定朝上",
		"低速集中火力，松开恢复高速散射",
		["博丽结界，消除附近弹幕并短暂无敌", "星光炮，定向持续发射，移动可横扫"][hero],
		["梦想封印，清弹后八枚灵珠引爆全场", "极限火花，清弹后持续发射宽幅魔炮"][hero],
		"预选援助，回车确认，按住 Tab 看轮盘",
		"暂停或继续"
	]
	if touch_ui:
		keys = ["左半屏", "右半屏", "技能", "符卡", "援助", "右上角"]
		desc[0] = "按下处就是摇杆中心，轻推微调，松手停下"
		desc[1] = "按住低速，左右推放招，回中取消"
		desc[4] = "上推松开看详情，再点卡确认"
	for i in keys.size():
		label(keys[i], 332, 206 + i * 46, 19, SKY)
		label(desc[i], 522, 206 + i * 46, 19)
	line(325, 469, 955, 469)
	mid("贴近敌弹而不被击中即可擦弹，回复灵力并积累反击。", 640, 507, 18, MUTED)
	mid("连破、连擦和极限闪避可升档，受击降档。搭档到齐，任一方二阶即觉醒。", 640, 539, 18, MUTED)
	button(BACK, "返回选角")


func draw_standby():
	var r = standby_box()
	hud.draw_rect(r, Color("413451"))
	trim(r.grow(-2), GOLD)
	var size = 35 if touch_ui else 30
	portrait(standby[0], Rect2(r.position.x + 6, r.get_center().y - size * 0.5, size, size))
	var text = "待命 ×%d" % standby.size()
	if touch_ui:
		text = ("上推" if upper_stored() else "下拉") + "待命%d" % standby.size()
	label(
		text if touch_ui else text + " [V]",
		r.position.x + 43,
		r.get_center().y + 6,
		18 if touch_ui else 15,
		GOLD
	)


func progress(x, y, w):
	var prev = 0 if upgrades == 0 else limits[upgrades - 1]
	var done = upgrades == limits.size()
	var title = "援助 %d次" % (upgrades - standby.size())
	var goal = "已集齐" if done else "%d / %d 击破" % [kills - prev, limits[upgrades] - prev]
	if act >= 0 and not done and limits.size() >= 4 and upgrades >= limits.size() - 4 and not in_ex:
		var seconds = ceili(AID_BY[upgrades - limits.size() + 4] - (time - stage_origin))
		goal = (
			"待选择" if pending() > 0 else "再击破%d或等%d秒" % [limits[upgrades] - kills, maxi(seconds, 0)]
		)
	label(title, x, y, 17, GOLD)
	if standby:
		w = 114
	else:
		label(goal, x, y, 16, MUTED, w, RIGHT)
	bar(
		x, y + 12, w, 4, 1 if done else float(kills - prev) / maxi(1, limits[upgrades] - prev), GOLD
	)


func rank_badge():
	if player.x < 306 and player.y < 205:
		return
	var g = grade()
	var ink = GRADE_COLORS[g]
	var p = Vector2(89, 91)
	var pulse = clampf((rank_flash - 0.9) / 0.45, 0, 1)
	var r = 40 + pulse * 9
	draw_circle(p, r + 4, Color("081630d7"), true, -1, true)
	draw_arc(p, r, 0, TAU, 56, Color(ink, 0.42), 1.5, true)
	var progress_value = 1.0 if g == 5 else fmod(style, 20) / 20
	if progress_value > 0:
		draw_arc(p, r, -PI / 2, TAU * progress_value - PI / 2, 64, ink, 3.5, true)
	for i in 4:
		var tip = p + Vector2.from_angle(PI / 2 * i + time * 0.34) * (r + 6)
		diamond(tip.x, tip.y, 3 + pulse * 3, ink)
	mid(RANKS[g], p.x, p.y + 14, (32 if g == 5 else 42) + int(pulse * 10), ink, true)
	if rank_flash > 0:
		var t = 1.35 - rank_flash
		draw_arc(
			p, r + 5 + 28 * minf(1, t * 2), 0, TAU, 64, Color(ink, maxf(0, 1 - t * 2)), 2.5, true
		)
		label("评价提升", 149, 87, 21, ink, -1, 0, true)
		label(rank_trigger, 149, 114, 16)
	elif reason_t > 0:
		label(reason, 144, 88, 17, ROSE if rank_delta < 0 else WHITE)
		if rank_delta:
			label("%+d" % rank_delta, 144, 113, 19, ROSE if rank_delta < 0 else ink)


func quick_offers():
	var highlight = 0.25 + 0.25 * sin(clock * 7) if assist_flash > 0 else 0.12
	hud.draw_rect(DETAIL, Color(GOLD, 0.25 if DETAIL.has_point(mouse) else highlight))
	if standby:
		label("援助 ×%d [Q]" % pending(), 1003, 493, 17, GOLD)
	else:
		label("援助 ×%d  [Tab] 轮盘" % pending(), 998, 493, 15, GOLD)
		label("[Q] 暂停细看", 1146, 493, 16)
	for i in 3:
		var r = quick_box(i)
		var y = r.position.y
		var id = offers[i]
		var c = HUES[id]
		hud.draw_rect(r, Color(c, 0.27 if r.has_point(mouse) else 0.09))
		line(r.position.x, y, r.position.x, r.end.y, c, 2)
		portrait(id, Rect2(1006, y + 6, 42, 42))
		label("[%d]  %s" % ([i + 1, CARDS[id]]), 1058, y + 21, 17, c)
		label(tier_badge(id), 1175, y + 21, 14, GOLD, 80, RIGHT)
		label(aid_help(id), 1058, y + 41, 14, WHITE)
		label(offer_link(id), 1058, y + 59, 14, SKY)


func offer_link(id):
	var links = inspection_links(id)
	if not links:
		return "本局无羁绊"
	var i = links[0]
	var pair = BONDS[i]
	var other = pair[1] if pair[0] == id else pair[0]
	var name_text = AWAKEN[i] if awakened(i, id) else pair[2]
	return ("缺 " if not levels[other] else "与 ") + ALLIES[other] + " · " + name_text


func draw_build(top, bottom):
	# A full route can have thirteen different allies. Keep a bond row visible.
	var rows_needed = (levels.size() - levels.count(0) + 1) / 2
	var pitch = mini(31, int((bottom - top - 39) / maxi(1, rows_needed)))
	var n = 0
	for id in levels.size():
		if levels[id]:
			compact_aid(id, n, top, pitch)
			n += 1
	if not n:
		if not touch_ui:
			label(
				"按 V 选择登场时机" if standby else ("按击破或时间获得援助" if act >= 0 else "击破 5 只敌人后选择援助"),
				1006,
				551,
				17,
				MUTED
			)
		return 0
	var y = top + rows_needed * pitch + 3
	var active = []
	var missing = []
	for i in BONDS.size():
		var pair = BONDS[i]
		if not bond_enabled[i] or not (levels[pair[0]] or levels[pair[1]]):
			continue
		if bond_stage(i) == Link.MISSING:
			missing.append(i)
		else:
			active.append(i)
	var rows = active + missing
	if not rows:
		label("暂无可搭配的羁绊", 1000, y + 21, 16, MUTED)
		return n
	var count = mini(rows.size(), int((bottom - y) / 36))
	line(998, y, 1264, y, RULE)
	for j in count:
		var i = rows[j]
		var pair = BONDS[i]
		var live = i in active
		var ink = (GOLD if awakened(i) else SKY) if live else MUTED
		var title = AWAKEN[i] if awakened(i) else pair[2]
		var state = (
			("觉醒" if awakened(i) else "成型")
			if live
			else "缺 " + ALLIES[pair[1] if levels[pair[0]] else pair[0]]
		)
		pair_portraits(i, 998, y + 4, 28)
		label(title, 1064, y + 25, 16, ink)
		if j == count - 1 and count < rows.size():
			state += " +%d" % (rows.size() - count)
		label(state, 1150, y + 25, 14 if state.length() > 6 else 15, ink, 112, RIGHT)
		y += 36
	return n


func status():
	hud.draw_circle(player, 8, Color("130e28"))
	hud.draw_circle(player, 6, WHITE)
	hud.draw_circle(player, hit_radius(), Color("ff0949"))
	trim(AREA, Color("b9d9fe9a"))
	var sidebar_x = stick.SIDEBAR_X
	hud.draw_rect(Rect2(sidebar_x, 0, FULL.size.x - sidebar_x, FULL.size.y), DARK)
	line(sidebar_x + 1, 0, sidebar_x + 1, FULL.size.y, GOLD)
	if trial_active:
		trial_panel()
		enemy_marker()
		return
	if touch_ui:
		touch_panel()
	else:
		desktop_panel()
	if mode == Mode.PLAY:
		fire_button()
	if treasures.held:
		TreasureUI.strip(self)
	if mode != Mode.RETREAT:
		stage_status()
		show_links()
		if boss and boss.hp > 0:
			enemy_marker()
			spell_clock()
	if inv > 0:
		invincibility_status()


func desktop_panel():
	label(
		(
			("EX" if in_ex else "第%d幕" % (act + 1))
			if act >= 0
			else "练习" if practice else ("试炼" if trial_active else ("回廊" if lake_clear else "雾之湖"))
		),
		1006,
		51,
		21,
		WHITE,
		-1,
		0,
		true
	)
	label("%02d:%02d" % [int(time) / 60, int(time) % 60], 1006, 77, 19, GOLD)
	hud.draw_rect(PAUSE, Color("314870") if PAUSE.has_point(mouse) else Color("23314c"))
	for i in 2:
		line(1214 + i * 10, 50, 1214 + i * 10, 66, WHITE, 4)
	line(1006, 90, 1254, 90)
	portrait(ART[hero], Rect2(1006, 109, 66, 66))
	label(HERO[hero], 1087, 135, 21, WHITE, -1, 0, true)
	label(
		"无限练习" if practice else ("生命已保留" if trial_active else "残机  ×  %d" % life),
		1087,
		166,
		16,
		MUTED
	)
	for i in 5:
		hud.draw_rect(Rect2(1006 + i * 50, 193, 46, 10), ROSE if i < hp else Color("3c3853"))
	action_icon(Vector2(1018, 229), false, 15)
	action_icon(Vector2(1018, 279), true, 15)
	label(
		"符卡可用" if spell_ready() else "%d%%" % sp, 1038, 236, 16, READY_SPELL if sp >= 100 else SKY
	)
	label("[空格]  " + SPELL[hero], 1100, 236, 16, GOLD if sp >= 100 else MUTED, 150, RIGHT)
	bar(1006, 247, 246, 6, action_progress(false), READY_SPELL)
	label("[ E ]   " + SKILL[hero], 1038, 286, 16)
	label(
		action_status(true), 1151, 286, 18, READY_SKILL if action_ready(true) else MUTED, 100, RIGHT
	)
	bar(
		1006,
		297,
		246,
		6,
		action_progress(true),
		READY_SKILL if skill_cd > 0 or action_ready(true) else MUTED
	)
	var g = grade()
	var c = GRADE_COLORS[g]
	mid(RANKS[g], 1066, 380, 48, c, true)
	label("战斗评价", 1138, 341, 17, MUTED)
	label(reason if reason_t > 0 else "最高  " + RANKS[peak], 1138, 370, 16, c)
	var next = "最高档" if g == 5 else "距 %s 还差 %d" % [RANKS[g + 1], 20 - int(style) % 20]
	label(next, 1138, 394, 14, MUTED)
	bar(1006, 405, 246, 5, 1 if g == 5 else fmod(style, 20) / 20, c)
	label("受击  %d" % practice_hits if practice else "击破  %d" % kills, 1006, 444, 17)
	label("擦弹  %d" % grazes, 1138, 444, 17, SKY if graze_cd > 0 else WHITE)
	for i in 0 if ceasefire else counter_threshold():
		diamond(1143 + i * 16, 457, 4, SKY if i < stack else RULE)
	if practice:
		practice_panel()
	elif spell_lab:
		mid("符卡练习", 1131, 533, 26, GOLD, true)
		mid("无限生命" if drill and drill.infinite else "一次受击结束", 1131, 579, 20)
	elif not offers.is_empty():
		quick_offers()
	else:
		progress(1006, 488, 246)
		draw_build(515, 712)


func spell_clock():
	var left = spell_remaining()
	var ink = ROSE if left <= 5 else GOLD
	var seconds = "%.1f" % (ceilf(left * 10) / 10) if left <= 5 else str(ceili(left))
	# Keep the timer visible when the player moves under the health bar.
	var x = 195 if player.y < 100 and absf(player.x - 794) < 88 else 794
	hud.draw_rect(Rect2(x - 47, 20, 94, 45), DARK)
	mid(seconds + " 秒", x, 51, 24, ink, true)
	if shade():
		for i in 3:
			bar(
				x - 43 + i * 30,
				61,
				26,
				4,
				clampf(phase_time * 3.0 / duration - i, 0, 1),
				stage_colors()[i]
			)
	else:
		bar(x - 43, 61, 86, 3, left / (duration if act >= 0 else SPELL_LIMITS[phase]), ink)


func road_status():
	var elapsed = time - stage_origin
	var remaining = ceili((director.Road.ROAD_END if approaching else BOSS_AT) - elapsed)
	if approaching:
		elapsed = director.Road.scenery_time(self)
	for e in enemies:
		if e.get("role", -1) != director.ELITE or e.hp <= 0:
			continue
		var warden = e.get("warden", false)
		var limit = e.get("full_hp", 840 if warden else director.HP[director.ELITE])
		var goal = "强化精英  ·  击破取得异源之证" if warden else "精英 · 金线间避花弹，击破恢复两格生命"
		if e.get("detour", false):
			limit = e.get("full_hp", 840)
			goal = "岔路精英 · 金线间避花弹，红线预警瞄准弹"
		if director.Road.is_visitor(self, e):
			var name = ALLIES[director.Road.visitor(incident, act)]
			goal = name + (" · 击破取得异源之证" if warden else " · 击破恢复两格生命")
		var left = ceili(e.born + e.expiry - time) if e.has("expiry") else remaining
		var ink = ROSE if warden or left <= 3 else GOLD
		mid(goal + "    /    %d 秒后撤退" % maxi(0, left), 492, 45, 19, ink)
		bar(257, 53, 468, 5, e.hp / float(limit), ink)
		return
	var section = clampi(director.section, 0, director.STARTS.size() - 1)
	var step = ["先锋", "两翼夹击", "纵队推进", "收尾", "收尾", "最后攻势"][section]
	if incident == 0:
		step = Manor.PLACES[Manor.location(elapsed)]
	elif incident in [1, 2]:
		step = Seasons.PLACES[incident - 1][Manor.location(elapsed)]
	var ink = Incidents.INK[incident]
	mid(
		(
			route_name()
			+ "  /  "
			+ PACT_NAMES[pact]
			+ "  /  "
			+ step
			+ (
				"  /  道中首领还有 %d 秒" % ceili(40 - elapsed)
				if elapsed < 40
				else "  /  关底还有 %d 秒" % remaining
			)
		),
		492,
		45,
		16,
		ink
	)
	for i in director.STARTS.size():
		var start = director.STARTS[i]
		var end = director.STARTS[i + 1] if i + 1 < director.STARTS.size() else BOSS_AT
		var scale = 468.0 / BOSS_AT
		bar(
			257 + start * scale,
			54,
			(end - start) * scale - 3,
			4,
			clampf((elapsed - start) / (end - start), 0, 1),
			ink
		)


func stage_status():
	if practice:
		if player.y > 110:
			hud.draw_rect(Rect2(211, 24, 562, 44), DARK)
			if counter_flash > 0:
				mid("擦弹反击  ×  %d" % counters, 492, 55, 25, GOLD, true)
			elif banner_t > 0:
				mid(banner, 492, 54, 20, GOLD)
			else:
				mid("擦弹练习    /    每 0.1 秒最多叠 1 层    /    受击清层，生命不限", 492, 54, 20, SKY)
		return
	if act >= 0:
		if player.y > 110:
			hud.draw_rect(Rect2(241, 20, 502, 45), DARK)
			if boss:
				var staged = shade()
				mid(
					(
						(ALLIES[boss.guest] + " · " + spell_label + "  %d / 2" % (boss.part + 1))
						if visiting()
						else spell_label + "   %d / %d" % [card + 1, card_count]
					),
					420 if staged else 492,
					45,
					19,
					Incidents.INK[incident]
				)
				bar(257, 53, 468, 5, boss.hp / float(max_health), Incidents.INK[incident])
				if staged:
					Scarlet.indicator(self)
			else:
				road_status()
	elif phase == 3:
		if player.y > 100:
			mid(
				"核心现身    %02d 秒     /     %s" % [ceili(HALL_SECONDS - hall_time), PACT_NAMES[pact]],
				492,
				55,
				18
			)
	elif phase == 4:
		if player.y > 95 or player.x < 206 or player.x > 775:
			hud.draw_rect(Rect2(241, 20, 502, 45), DARK)
			label("冰晶核心    /    " + BOSS_SPELLS[phase], 257, 45, 18, SKY)
			label(PACT_NAMES[pact], 625, 45, 17, PACT_COLORS[pact], 100, RIGHT)
			bar(257, 53, 468, 5, boss.hp / float(CORE_HP), SKY)
	elif phase and (player.y > 95 or player.x < 206 or player.x > 775):
		hud.draw_rect(Rect2(241, 20, 502, 45), DARK)
		portrait(ART[2], Rect2(245, 23, 38, 38))
		label("琪露诺    /    " + BOSS_SPELLS[phase], 294, 45, 17)
		label("%d / 2" % phase, 671, 45, 16, SKY)
		bar(294, 53, 431, 5, boss.hp / MAX_BOSS, SKY)
	elif phase == 0 and player.y > 95:
		mid("首领降临    %02d 秒" % ceili(BOSS_AT - time), 492, 53, 17, MUTED)
	var elapsed = time - stage_origin
	var first_elite = act == 2 and elapsed >= 24 and elapsed < 26
	if (
		phase == 0
		and (
			first_elite
			or ((38 if act >= 0 else 46) <= elapsed and elapsed < (40 if act >= 0 else 48))
		)
	):
		var warning_y = 103 if player.y > 137 else 623
		if act >= 0 and not first_elite:
			var visitor = director.Road.visitor(incident, act)
			hud.draw_rect(Rect2(207, warning_y - 35, 570, 76), DARK)
			portrait(ALLY[visitor], Rect2(214, warning_y - 29, 64, 64))
			mid(
				"道中首领 · " + ALLIES[visitor] + ("  /  已强化，击破取证" if enhanced else "  /  同来调查"),
				524,
				warning_y - 5,
				19,
				HUES[visitor]
			)
			mid(director.Road.CLUES[incident], 524, warning_y + 25, 20, WHITE)
		else:
			hud.draw_rect(Rect2(283, warning_y - 30, 418, 42), DARK)
			mid("精英接近  ·  击破恢复两格生命", 492, warning_y, 21, GOLD, true)
	elif player.y > 130 and (freeze > 0 or night_stop):
		mid("冰晶冻结" if freeze > 0 else "永夜停顿 · 即将加速", 492, 97, 20, SKY, true)
	elif (
		time < treasures.until
		and player.y > 137
		and (banner_t <= 0 or time < 2 or "精英击破" in banner)
	):
		var text = treasures.message
		var half = SANS.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2 + 22
		hud.draw_rect(Rect2(492 - half, 73, half * 2, 40), Color("101932df"))
		diamond(504 - half, 93, 4, GOLD)
		mid(text, 492, 100, 18, GOLD)
	elif player.y > 137 and banner_t <= 0 and detour.active(self, detour.CLUE):
		mid(
			(
				"隐藏调查 · 擦弹 %d/12 · 剩余 %d 秒"
				% [grazes - detour.start_grazes, ceili(40 - time + stage_origin)]
			),
			492,
			98,
			18,
			GOLD
		)
	elif banner_t > 0 and player.y > 137:
		hud.draw_rect(Rect2(293, 74, 398, 43), Color("07132cce"))
		mid(banner, 492, 103, 20, GOLD, true)


func compact_aid(id, n, top, pitch):
	var x = 1000 + 133 * (n % 2)
	var y = top + n / 2 * pitch
	var size = mini(24, pitch - 2)
	portrait(id, Rect2(x, y, size, size))
	label(CARDS[id] + " " + str(levels[id]), x + 27, y + 18, 15, HUES[id])


func draw_bonds(id, x, y):
	var hints = bond_preview(id)
	if skill_bond(id) >= 0:
		hints.insert(mini(2, hints.size()), skill_hint())
	if hints.is_empty():
		mid("极意 · " + mastery_help(id) if levels[id] < 2 else "极意 · 最高阶", x, y, 16, MUTED)
	for i in mini(hints.size(), 3):
		mid(hints[i], x, y + i * (17 if mode == Mode.GIFT else 22), 16, GOLD)


# List immediate changes first, then active and reachable partners. Only
# show links that are both unlocked and possible on the current route.
func inspection_links(id):
	var rows = bond_changes(id)
	for i in BONDS.size():
		if bond_enabled[i] and id in BONDS[i] and i not in rows:
			rows.append(i)
	return rows


func draw_inspection(id, x):
	var rows = inspection_links(id)
	if rows.is_empty():
		mid("本局没有可搭配的羁绊", x, 411, 19, MUTED)
		mid("极意 · " + mastery_help(id) if levels[id] < 2 else "极意 · 最高阶", x, 454, 18, WHITE)
		return
	for n in rows.size():
		var i = rows[n]
		var pair = BONDS[i]
		var other = pair[0] if pair[1] == id else pair[1]
		var y = 320 + n * mini(57, int(240.0 / rows.size()))
		var after = bond_stage(i, id)
		var state = "缺搭档"
		var ink = MUTED
		if after == Link.AWAKE:
			state = "已觉醒" if awakened(i) else "可觉醒"
			ink = GOLD
		elif after == Link.FORMED:
			state = "可成型"
			ink = SKY
		var title = AWAKEN[i] if after == Link.AWAKE else pair[2]
		hud.draw_rect(
			Rect2(x - 173, y, 346, mini(53, int(240.0 / rows.size()) - 2)), Color(ink, 0.08)
		)
		portrait(other, Rect2(x - 167, y + 4, 43, 43))
		label(ALLIES[other] + " · " + title, x - 113, y + 21, 17, ink)
		label(state, x + 93, y + 21, 16, ink, 71, RIGHT)
		label(link_effect(i, id), x - 113, y + 39, 16, WHITE)
	if skill_bond(id) >= 0:
		mid("自机联动  ·  " + skill_hint(), x, 578, 16, GOLD)


func choice_screen():
	hud.draw_rect(FULL, Color("030a20ed"))
	var title = "待命援护" if standby_view else "援助与羁绊"
	var tip = "点卡选择，或暂存返回" if touch_ui else "数字键预选，回车确认"
	var info = "确认后登场、消弹并强化" if standby_view else "待选 %d 次" % pending()
	var hint = "战斗已暂停    /    " + info + "    /    " + tip
	if upgrades:
		mid(title, 255, 25, 24, GOLD, true)
		mid(hint, 765, 24, 18, WHITE)
		draw_lineup(30)
	else:
		mid(title, 640, 58, 36, GOLD, true)
		mid(hint, 640, 98, 20)
	for i in choice_count():
		var id = standby[i] if standby_view else offers[i]
		var r = choice_box(i)
		var x = r.get_center().x
		var c = HUES[id]
		hud.draw_rect(r, Color("233353") if card_select == i else DARK)
		trim(r, GOLD if card_select == i else RULE)
		if card_select == i:
			hud.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), GOLD)
		portrait(id, Rect2(x - 164, 144, 113, 113))
		label(ALLIES[id], x - 27, 173, 20, c)
		label(CARDS[id], x - 27, 215, 28, WHITE, -1, 0, true)
		label(["初鸣  ·  1阶", "共鸣  ·  1阶 → 2阶", "极意  ·  2阶 → 3阶"][levels[id]], x - 27, 249, 18, GOLD)
		if not touch_ui:
			label("[ %d ]" % (i + 1), x + 110, 173, 19, GOLD)
		mid(aid_help(id), x, 299, 18, WHITE)
		line(x - 168, 315, x + 168, 315)
		draw_inspection(id, x)
	if choice_origin == Mode.PAUSE:
		button(TOUCH_BACK, "返回暂停菜单" if touch_ui else "返回暂停菜单   [ Esc ]", false)
	elif touch_ui:
		button(TOUCH_BACK, "暂存并返回", false)
	else:
		mid("回车或点卡确认    /    Q 或 Esc 暂存返回", 640, 672, 17, MUTED)


const DamageGroup = preload("res://run_stats.gd").Group
const DAMAGE_LABELS = ["自机", "援护", "羁绊", "珍宝与契约"]
const DAMAGE_COLORS = [GOLD, SKY, Color("ebaaff"), Color("9fedc4")]
var damage_tab = -1


func damage_box(i):
	return Rect2(278 + i * 183, 335, 176, 61)


func damage_at(point):
	if mode == Mode.RESULT and not spell_lab:
		for i in DAMAGE_LABELS.size():
			if damage_box(i).has_point(point):
				return i
	return -1


func current_damage_tab():
	if damage_tab >= 0:
		return damage_tab
	return DamageGroup.AID if levels.count(0) < levels.size() else DamageGroup.PILOT


func draw_damage_chart(data, tab):
	var totals = data.totals
	var total = 0
	for amount in totals:
		total += amount
	label("总伤害  %d" % total, 280, 324, 19, WHITE, -1, 0, true)
	label("点选查看明细" if touch_ui else "点击或按 1 至 4 查看明细", 619, 323, 16, MUTED, 378, RIGHT)
	for i in totals.size():
		var box = damage_box(i)
		var ink = DAMAGE_COLORS[i]
		var share = float(totals[i]) / maxi(1, total)
		hud.draw_rect(box, Color(ink, 0.18 if i == tab else 0.05))
		hud.draw_rect(box, ink if i == tab else RULE, false, 2 if i == tab else 1)
		var x = box.position.x + 10
		label(DAMAGE_LABELS[i], x, 357, 17, ink)
		label("%.1f%%" % (share * 100), x + 83, 357, 16, ink, 72, RIGHT)
		label(str(totals[i]), x, 382, 22, WHITE, -1, 0, true)
		hud.draw_rect(Rect2(x, 387, 155, 4), Color(ink, 0.16))
		hud.draw_rect(Rect2(x, 387, 155 * share, 4), ink)
	var ids = []
	match tab:
		DamageGroup.AID:
			ids = data.aids
		DamageGroup.BOND:
			ids = data.links
		DamageGroup.PILOT:
			ids = [Origin.SHOT, Origin.SKILL, Origin.SPELL, Origin.COUNTER]
		DamageGroup.EXTRA:
			for id in [Origin.PETAL, Origin.COMET, Origin.PACT, Origin.ECHO]:
				if data.direct.has(id):
					ids.append(id)
	var bond = tab == DamageGroup.BOND
	var high = 1
	for id in ids:
		high = maxi(high, data.link_damage[id] if bond else data.direct.get(id, 0))
	var rows = (ids.size() + 1) / 2 if ids.size() > 6 else maxi(1, ids.size())
	var width = 352 if ids.size() > 6 else 714
	var pitch = mini(34, 138 / rows)
	for i in ids.size():
		var id = ids[i]
		var x = 280 + 368 * (i / rows)
		var y = 412 + (i % rows) * pitch
		var ink = DAMAGE_COLORS[tab]
		var amount = data.link_damage[id] if bond else data.direct.get(id, 0)
		var offset = 145
		if bond:
			pair_portraits(id, x, y - 10, 20)
			var name_text = BONDS[id][2]
			if data.triggers[id] and width > 400:
				name_text += " · " + AWAKEN[id]
			label(name_text, x + 48, y + 6, 16, ink)
			offset = 356 if width > 400 else 180
			var count_x = 215 if width > 400 else 132
			label(
				(
					("触发%d 觉醒%d" % [data.reactions[id], data.triggers[id]])
					if width > 400
					else "×%d" % data.reactions[id]
				),
				x + count_x,
				y + 5,
				14,
				MUTED
			)
		elif tab == DamageGroup.AID:
			ink = HUES[id]
			portrait(id, Rect2(x, y - 10, 20, 20))
			label(CARDS[id], x + 26, y + 6, 16, ink, 79)
			label(
				AID_STAGES[data.levels[id] - 1],
				x + 105,
				y + 5,
				14,
				GOLD if data.levels[id] == 3 else MUTED
			)
		else:
			var names = {
				Origin.SHOT: "普通射击",
				Origin.SKILL: SKILL[data.hero],
				Origin.SPELL: SPELL[data.hero],
				Origin.COUNTER: "擦弹反击",
				Origin.ECHO: Treasures.NAMES[Treasures.WATCH],
				Origin.PETAL: Treasures.NAMES[Treasures.PETAL],
				Origin.COMET: Treasures.NAMES[Treasures.COMET],
				Origin.PACT: PACT_NAMES[Pact.MIST]
			}
			label(names[id], x, y + 6, 17, ink)
		var length = width - offset - 73
		hud.draw_rect(Rect2(x + offset, y - 5, length, 10), Color(ink, 0.15))
		if amount:
			var fill = length * float(amount) / high
			hud.draw_rect(Rect2(x + offset, y - 5, fill, 10), ink)
			hud.draw_rect(Rect2(x + offset, y - 5, fill, 2), Color(WHITE, 0.38))
		label(str(amount), x + width - 73, y + 6, 16, GOLD if amount == high else WHITE, 73, RIGHT)
	if not ids:
		mid(["", "暂无输出援护", "本局尚未形成羁绊", "珍宝和契约未直接造成伤害"][tab], 640, 467, 19, MUTED)
	var notes = ["符卡消弹 %d" % data.cleaned, "反击 %d" % data.counters, "联动 %d" % data.combos]
	if data.levels[2]:
		notes.append("怀表消弹 %d" % data.contrib[2])
	if data.levels[5]:
		notes.append("冻结 %d 次" % data.contrib[5])
	if bond:
		notes = ["联动 %d 次" % data.combos]
		if data.thaw_count:
			notes.append("碎冰消弹 %d 发" % data.thaw_count)
		if data.reactions[6] and data.has("link_saved"):
			notes.append("须臾减%.1f秒 回灵%d" % [data.link_saved, data.link_sp])
		if data.has("duo_totals"):
			var gains = data.duo_totals
			if gains.moon or gains.saved:
				notes.append("药方回灵%.1f 减%.1f秒" % [gains.moon, gains.saved])
			if gains.lotus:
				notes.append("宝光回灵%.1f" % gains.lotus)
	if tab == DamageGroup.EXTRA and data.get("benefits", {}):
		notes = []
		for id in data.benefits:
			var amount = data.benefits[id]
			match id:
				"chain":
					notes.append("连破回灵 %.1f" % amount)
				Treasures.BELL, Treasures.SASH:
					notes.append(("神铃" if id == Treasures.BELL else "羽衣") + "减冷却 %.1f 秒" % amount)
				Treasures.LOTUS:
					notes.append("皮衣消弹 %d 发" % amount)
				Treasures.COMET:
					notes.append("龙玉发射 %d 星弹" % amount)
				Treasures.PEARL:
					notes.append("潮珠回复 %.1f 灵力" % amount)
	mid("    /    ".join(notes), 640, 553, 15, SKY)


func result_screen(data = null, history_tab = -1):
	var archive = data != null
	if not archive:
		data = book.last_result if book.last_result else book.report(book.snapshot(self))
	var tab = history_tab if archive else current_damage_tab()
	if tab < 0:
		tab = DamageGroup.AID if data.levels.count(0) < data.levels.size() else DamageGroup.PILOT
	hud.draw_rect(FULL, Color("060d26b5"))
	hud.draw_rect(Rect2(249, 45, 782, 553 if archive else 630), DARK)
	trim(Rect2(258, 54, 764, 535 if archive else 612))
	mid(
		(
			(("山谷初声  ·  真结局" if data.in_ex else "三幕调查完成") if data.won else data.route + "止步")
			if data.act >= 0
			else "雾之湖调查完成" if data.won else ("回廊止步" if data.lake_clear else "未能突破")
		),
		640,
		131,
		47,
		GOLD if data.won else WHITE,
		true
	)
	mid(
		(
			(
				("  ›  ".join(data.itinerary.map(func(id): return Incidents.NAMES[id])) + "   /   ")
				if data.act >= 0
				else (
					"撑过冰晶核心   /   "
					if data.core
					else ("雾之湖已通关   /   " if data.lake_clear else "雾之湖   /   ")
				)
			)
			+ "%s   /   %02d:%02d" % [HERO[data.hero], int(data.time) / 60, int(data.time) % 60]
		),
		640,
		174,
		19,
		MUTED
	)
	for i in 6:
		var x = 330 + 124 * i
		mid(["最高评价", "击破", "擦弹", "完美收取", "关底超时", "无射击收取"][i], x, 244, 17, MUTED)
		mid(
			[
				RANKS[data.peak],
				str(data.kills),
				str(data.grazes),
				(
					str(data.captures)
					+ (" / 15" if data.in_ex else " / 9" if data.act >= 0 else " / 3")
				),
				str(data.survived),
				str(data.get("silent_count", 0))
			][i],
			x,
			276,
			34,
			GOLD,
			true
		)
	line(331, 300, 949, 300)
	draw_damage_chart(data, tab)
	if data.get("endurance", []):
		mid(data.note, 640, 194, 15, SKY)
		mid("新耐久成就  ·  " + "、".join(data.endurance), 640, 215, 17, GOLD)
	elif data.note:
		mid(data.note, 640, 206, 16, SKY)
	var items = []
	for item in data.treasures:
		items.append(
			(
				(Treasures.title(item) if data.has("benefits") else Treasures.NAMES[item])
				+ " ×%d" % data.treasures[item]
			)
		)
	if items:
		mid("珍宝触发    " + "    /    ".join(items), 640, 78, 16, GOLD)
	journal.result(self, data, archive)
	if not archive:
		nav("重置测试" if checkpoint.fixture else "再来一局")


func draw_stick():
	if play_scale < 1 and (stick.finger == -1 or stick.center.x < 0):
		return
	var active = stick.finger != -1
	var p = stick.center.clamp(Vector2(45, 45), Vector2(stick.SIDEBAR_X - 45, 675))
	var ink = SKY if focus or stick.precise() else WHITE
	var bright = 0.68 if active else 0.32
	draw_circle(p, stick.RADIUS, Color(DARK, 0.32 if active else 0.2))
	draw_arc(p, stick.RADIUS, 0, TAU, 64, Color(ink, bright), 2.5, true)
	if not stick.concentrated():
		draw_arc(p, stick.PRECISION, 0, TAU, 48, Color(SKY, bright * 0.7), 2, true)
	for i in 4:
		var tip = p + Vector2.from_angle(i * PI / 2) * 85
		diamond(tip.x, tip.y, 7, Color(ink, bright))
	draw_circle(p + stick.offset, 35, Color(ink, bright * 0.63), true, -1, true)
	draw_arc(p + stick.offset, 35, 0, TAU, 40, Color(ink, bright), 2, true)


func action_ready(skill):
	if trial_active:
		return false
	if not skill:
		return spell_ready()
	return skill_ready() and (hero == 0 or nearest(player) != null)


func action_progress(skill):
	if not skill:
		return clampf(sp / 100.0, 0, 1)
	var duration = 8.0 if trial_active else skill_duration
	return clampf(1.0 - skill_cd / duration, 0, 1)


func action_status(skill):
	if action_ready(skill):
		return "可用"
	if not skill:
		return "%d%%" % sp
	return "%.1fs" % (ceilf(skill_cd * 10) / 10) if skill_cd > 0 else "无目标"


func update_readiness(dt):
	for i in 2:
		var available = action_ready(i == 0)
		ready_timers[i] = maxf(0, ready_timers[i] - dt) if available else 0.0
		if available and not was_ready[i]:
			ready_timers[i] = 1.15
		was_ready[i] = available


func draw_ready_notice():
	if touch_ui and wheel_mode == Wheel.PLAYER:
		if (
			(stick.concentrated() and action_offset.length() >= DRAG_THRESHOLD)
			or aid_time > 0.55
			or (offers and assist_flash > 0.35)
		):
			return
	var both = ready_timers[0] > 0 and ready_timers[1] > 0
	for i in 2:
		if ready_timers[i] <= 0 or not action_ready(i == 0):
			continue
		var x = clampf(player.x, 144, 840) + (64 * (2 * i - 1) if both else 0)
		var y = player.y + (98 if player.y < 160 else -98)
		var ink = READY_SKILL if i == 0 else READY_SPELL
		var rect = Rect2(x - 59, y - 16, 118, 32)
		draw_rect(rect, DARK)
		draw_rect(rect, ink, false, 2)
		mid("技能可用" if i == 0 else "符卡可用", x, y + 7, 21, ink, true)


# Shared vector glyphs for the wheel and both side panels.
func action_icon(pos, skill, radius):
	var ink = READY_SKILL if skill else READY_SPELL
	var ready = action_ready(skill)
	var edge = ink if ready else Color("a9b5d2")
	var core = WHITE if ready else MUTED
	canvas.draw_set_transform(pos, 0, Vector2.ONE * radius / 20.0)
	canvas.draw_circle(Vector2.ZERO, 20, DARK, true, -1, true)
	canvas.draw_arc(Vector2.ZERO, 19, 0, TAU, 48, Color(edge, 0.46), 1.5, true)
	if hero == 0 and skill:
		var shield = PackedVector2Array(
			[
				Vector2(0, -14),
				Vector2(12, -9),
				Vector2(10, 4),
				Vector2(6, 10),
				Vector2(0, 15),
				Vector2(-6, 10),
				Vector2(-10, 4),
				Vector2(-12, -9),
				Vector2(0, -14)
			]
		)
		canvas.draw_colored_polygon(shield, Color(edge, 0.25))
		canvas.draw_polyline(shield, edge, 2.5, true)
		diamond(0, 0, 7, core)
		diamond(0, 0, 3, DARK)
	elif hero == 0:
		yin(Vector2.ZERO, 12, edge)
		for i in 4:
			var point = Vector2.from_angle(i * PI / 2 + PI / 4) * 15
			diamond(point.x, point.y, 2.5, core)
	elif skill:
		var points = PackedVector2Array()
		for i in 10:
			points.append(Vector2.UP.rotated(i * PI / 5) * (15 if i % 2 == 0 else 7))
		canvas.draw_colored_polygon(points, edge)
		MagicFx.star(canvas, Vector2.ZERO, 8, DARK)
	else:
		for i in [-1, 0, 1]:
			var tip = Vector2(10, -10) + Vector2(6, 6) * i
			var color = MagicFx.SPECTRUM[3 + i * 2] if ready else edge
			canvas.draw_line(Vector2(-8, 8), tip, color, 5, true)
		canvas.draw_line(Vector2(-8, 8), Vector2(11, -11), core, 3, true)
		MagicFx.star(canvas, Vector2(-7, 7), 10, edge)
	canvas.draw_set_transform(Vector2.ZERO)


func action_badge(pos, skill, radius):
	var ready = action_ready(skill)
	var selected = slide_box == (TOUCH_SKILL if skill else TOUCH_SPELL)
	var ink = READY_SKILL if skill else READY_SPELL
	var pulse = ready_timers[0 if skill else 1]
	var flash = skill_flash if skill else spell_flash
	if ready:
		canvas.draw_circle(pos, radius + 4, Color(ink, 0.22 + 0.25 * pulse))
	canvas.draw_circle(pos, radius, ink if ready else DARK)
	if ready:
		canvas.draw_arc(pos, radius, 0, TAU, 64, ink, 2, true)
	else:
		var fraction = action_progress(skill)
		var start = -PI / 2
		var ring = radius - 2
		canvas.draw_arc(pos, ring, 0, TAU, 64, Color("40506a"), 6, true)
		if fraction > 0:
			var end = start + TAU * fraction
			var progress_ink = MUTED if fraction >= 1 else ink
			canvas.draw_arc(pos, ring, start, end, 64, progress_ink, 6, true)
			canvas.draw_circle(pos + Vector2.from_angle(end) * ring, 3.4, WHITE, true, -1, true)
	if selected or flash > 0:
		canvas.draw_arc(
			pos, radius + 4, 0, TAU, 48, WHITE if selected else Color(ink, flash / 0.45), 3, true
		)
	var text_color = DARK if ready else MUTED
	action_icon(pos + Vector2(0, -10), skill, radius * 0.49)
	mid(action_status(skill), pos.x, pos.y + 23, 16 if ready else 15, text_color)


func touch_action(rect, title, ink, ready):
	var p = rect.get_center()
	var skill = rect == TOUCH_SKILL
	var flash = skill_flash if skill else spell_flash
	hud.draw_rect(rect, ink if ready else Color(ink, 0.05 + flash))
	if not ready:
		bar(
			rect.position.x + 8,
			rect.end.y - 12,
			rect.size.x - 16,
			6,
			action_progress(skill),
			ink if action_progress(skill) < 1 else MUTED
		)
	trim(rect.grow(-4), DARK if ready else RULE)
	action_icon(p + Vector2(0, -15), skill, 24)
	mid(
		title + "可用" if ready else action_status(skill),
		p.x,
		p.y + 30,
		19,
		DARK if ready else WHITE,
		true
	)


func touch_panel():
	portrait(ART[hero], Rect2(992, 24, 44, 44))
	label("%02d:%02d" % [int(time) / 60, int(time) % 60], 1040, 43, 18, WHITE)
	label("练习" if practice else ("已保留" if trial_active else "残机 × %d" % life), 1040, 70, 15, GOLD)
	hud.draw_rect(TOUCH_PAUSE, Color("233550"))
	for i in 2:
		line(1217 + i * 16, 35, 1217 + i * 16, 61, WHITE, 5)
	for i in 5:
		hud.draw_rect(Rect2(998 + i * 54, 96, 50, 12), ROSE if i < hp else Color("3c3853"))
	label("%d" % sp if sp_limit() > 100 else "灵力", 998, 143, 18, SKY)
	bar(1052, 131, 212, 10, action_progress(false), READY_SPELL)
	label(RANKS[grade()], 998, 188, 31, GRADE_COLORS[grade()], -1, 0, true)
	label("受击 %d" % practice_hits if practice else "击破 %d" % kills, 1072, 184, 19)
	label("擦弹 %d" % grazes, 1179, 184, 19)
	bar(998, 200, 266, 5, 1 if grade() == 5 else fmod(style, 20) / 20, GRADE_COLORS[grade()])
	if not trial_active and not practice:
		for i in 0 if ceasefire else counter_threshold():
			diamond(
				1186 + i * 16, 193, 4, GOLD if counter_flash > 0 else (SKY if i < stack else RULE)
			)
	if practice:
		practice_panel()
	elif spell_lab:
		mid("符卡练习", 1131, 321, 26, GOLD, true)
		mid("无限生命" if drill and drill.infinite else "一次受击结束", 1131, 370, 20)
	elif fixed_wheel and wheel_stored():
		label("待命援护", 1007, 262, 21, GOLD)
		draw_fixed_offers()
	elif offers.is_empty():
		progress(998, 245, 266)
		var row = draw_build(296 if standby else 270, 590)
		if row == 0 and standby:
			mid("援护已待命", 1131, 339, 23, GOLD, true)
			mid("上推选择登场时机", 1131, 380, 19, SKY)
		elif row == 0:
			mid("左手移动 · 右手选招", 1131, 339, 23, WHITE, true)
			mid("左推技能，右推符卡", 1131, 380, 20, SKY)
			mid("上推援助，按住低速", 1131, 419, 19, MUTED)
	else:
		hud.draw_rect(TOUCH_DETAIL, Color(GOLD, 0.14 + maxf(0, assist_flash) * 0.15))
		label("援助 × %d" % pending(), 1007, 262, 21, GOLD)
		if not standby:
			label("暂停查看  ›", 1151, 262, 20)
		if fixed_wheel:
			draw_fixed_offers()
		else:
			draw_vertical_offers()
	if fixed_wheel:
		draw_fixed_wheel()
	else:
		draw_action_buttons()
	if not fixed_wheel:
		if slide_box.has_area() and not slide_stored:
			trim(slide_box, GOLD)
		if stick.concentrated() and wheel_mode == Wheel.FLOATING:
			draw_action_stick()


func draw_fixed_offers():
	var cards = wheel_cards()
	if slide_valid():
		var id = slide_id
		mid(CARDS[id] + " · " + ["1阶 初鸣", "2阶 共鸣", "3阶 极意"][levels[id]], 1131, 313, 21, GOLD, true)
		mid(aid_help(id), 1131, 339, 17, WHITE)
		var hint = quick_hint(id)
		if hint != aid_help(id):
			mid(hint, 1131, 363, 16, SKY)
	else:
		mid("上推预选待命" if wheel_stored() else "上推预选援助", 1131, 325, 22, WHITE, true)
		mid("松开查看 · 回中取消", 1131, 355, 18, MUTED)
	for i in cards.size():
		var id = cards[i]
		portrait(id, Rect2(1004, 372 + i * 30, 26, 26))
		label(offer_link(id), 1040, 392 + i * 30, 16, SKY)
	for i in cards.size():
		var id = cards[i]
		var box = quick_box(wheel_column(i, cards.size()))
		var active = slide_box == box
		var color = GOLD if active else HUES[id]
		var p = box.position
		var x = box.get_center().x
		hud.draw_rect(box, Color(color, 0.23 if active else 0.08))
		wheel_mark(id, Rect2(x - 25, p.y + 5, 50, 50))
		if active:
			draw_inspect_ring(Vector2(x, p.y + 30), 26)
		mid(CARDS[id], x, p.y + 75, 18, color)
		var tier = tier_badge(id)
		mid(tier, x, p.y + 96, 17, GOLD if bond_changes(id) else WHITE)
		if active:
			trim(box, GOLD)


func draw_fixed_wheel():
	var p = WHEEL_CENTER
	var active = stick.concentrated()
	var ink = SKY if active else MUTED
	hud.draw_circle(p, 46, Color(ink, 0.15 if active else 0.06))
	hud.draw_arc(p, 46, 0, TAU, 48, Color(ink, 0.95 if active else 0.55), 2, true)
	for degrees in [-90, -36, 0, 36, 90]:
		var dir = Vector2.UP.rotated(deg_to_rad(degrees))
		diamond(p.x + dir.x * 40, p.y + dir.y * 40, 3, ink)
	var thumb = p + (action_offset.limit_length(31) if active else Vector2.ZERO)
	hud.draw_line(p, thumb, Color(ink, 0.55), 6, true)
	hud.draw_circle(thumb, 16, Color(ink, 0.48 if active else 0.22))
	hud.draw_arc(thumb, 16, 0, TAU, 32, ink, 2, true)
	for side in [-1, 1]:
		action_badge(p + Vector2(side * 94, 0), side < 0, 39)


func draw_vertical_offers():
	for i in 3:
		var r = quick_box(i)
		var y = r.position.y
		var id = offers[i]
		var c = HUES[id]
		hud.draw_rect(r, Color(c, 0.12))
		portrait(id, Rect2(1005, y + 7, 50, 50))
		label(CARDS[id], 1065, y + 26, 21, c)
		label(tier_badge(id), 1170, y + 26, 16, GOLD, 87, RIGHT)
		label(aid_help(id), 1065, y + 52, 15, WHITE)
		label(offer_link(id), 1008, y + 82, 17, SKY)


func draw_action_buttons():
	touch_action(TOUCH_SKILL, "技能", READY_SKILL, action_ready(true))
	touch_action(TOUCH_SPELL, "符卡", READY_SPELL, action_ready(false))


# Render behind hostile bullets. Anchor to the original pick, then fade near the pilot.
func draw_entry_art():
	var age = time - entry_start
	var duration = [1.25, 1.35, 1.50, 1.65][entry_tier]
	if age < 0 or age >= duration or aid_feedback < 0:
		return
	var side = -1 if entry_origin.x >= 492 else 1
	draw_entry_panel(aid_feedback, side, age, duration)
	if entry_tier >= 2 and changed_links:
		var pair = BONDS[changed_links[0]]
		draw_entry_panel(pair[1] if pair[0] == aid_feedback else pair[0], -side, age, duration)


func draw_entry_panel(id, side, age, duration):
	var fade = smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(duration - 0.30, duration, age))
	var glide = pow(1.0 - minf(age / 0.22, 1.0), 3)
	var size = [308, 324, 320, 348][entry_tier] if full_effects else 244
	if tall:
		size = 208
	var center = Vector2(
		492 + side * (AREA.size.x / 2 + 4 - size * 0.44), 278 if entry_origin.y > 360 else 450
	)
	var alpha = fade * smoothstep(size * 0.49, size * 0.85, player.distance_to(center))
	if alpha < 0.01:
		return
	if full_effects:
		center.x += side * (glide * size - 13 * age + 54 * (1.0 - fade))
	var ink = HUES[id]
	var edge = GOLD if entry_tier == 3 or mastery_entry() else ink
	var axis = Vector2(-side, 0)
	var box = PackedVector2Array()
	var uv = PackedVector2Array()
	var art = ALLY[id]
	var region = Rect2(0, 0, 1, 1)
	if art is AtlasTexture:
		region = Rect2(
			art.region.position / art.atlas.get_size(), art.region.size / art.atlas.get_size()
		)
		art = art.atlas
	# Diagonal silk panel with a narrow gilded border. Keep the original aspect ratio.
	for corner in [
		Vector2(-0.43, -0.5), Vector2(0.43, -0.44), Vector2(0.32, 0.5), Vector2(-0.43, 0.44)
	]:
		var local = Vector2(-side * corner.x, corner.y)
		box.append(center + local * size)
		uv.append(region.position + (local + Vector2.ONE * 0.5) * region.size)
	var outline = box.duplicate()
	outline.append(box[0])
	draw_polyline(outline, Color(ink, alpha * 0.28), 16, true)
	draw_polyline(outline, Color(DARK, alpha), 9, true)
	draw_polygon(box, PackedColorArray([Color(Color.WHITE, alpha)]), uv, art)
	draw_polyline(outline, Color(edge, alpha), 3, true)
	for k in [0, 2]:
		var start = box[k] + Vector2.DOWN * (-8 if k == 0 else 8)
		var end = box[k + 1] + Vector2.DOWN * (-8 if k == 0 else 8)
		draw_line(start, end, Color(GOLD, alpha), 1.4, true)
		diamond(start.x, start.y, 5, Color(WHITE, alpha))
	var base = center + Vector2.DOWN * size * 0.314
	draw_polygon(
		PackedVector2Array(
			[
				base - axis * size * 0.43 + Vector2.UP * 25,
				base + axis * size * 0.46 + Vector2.UP * 25,
				base + axis * size * 0.37 + Vector2.DOWN * 25,
				base - axis * size * 0.43 + Vector2.DOWN * 25
			]
		),
		PackedColorArray([Color(DARK, alpha * 0.91)])
	)
	draw_line(
		base - axis * size * 0.43 + Vector2.DOWN * 25,
		base + axis * size * 0.37 + Vector2.DOWN * 25,
		Color(edge, alpha),
		2,
		true
	)
	var seal = base + axis * size * 0.29
	draw_circle(seal, 25, Color(DARK, alpha))
	draw_arc(seal, 23, 0, TAU, 48, Color(ink, alpha), 2, true)
	mid(MARKS[id], seal.x, seal.y + 11, 31, Color(ink, alpha), true)
	mid(ALLIES[id], base.x - axis.x * size * 0.09, base.y + 10, 28, Color(WHITE, alpha), true)
	if not full_effects:
		return
	var flare = box[1].lerp(box[2], clampf(age * 2.4, 0, 1))
	if age < 0.42:
		draw_line(flare - axis * 94, flare + axis * 50, Color(WHITE, alpha), 2, true)
		diamond(flare.x, flare.y, 11, Color(WHITE, alpha))
	for j in 14:
		var f = fposmod(j * 0.618 + age * 0.66, 1.0)
		var pos = box[2].lerp(box[1], f) + axis * (16 + 30 * sin(j * 9.2 + age * 4))
		var r = (2 + j % 5) * sin(f * PI)
		diamond(pos.x, pos.y, r, Color(edge if j % 2 else WHITE, alpha))
		if j % 3 == 0:
			draw_line(
				pos - Vector2.UP * r * 2,
				pos + Vector2.UP * r * 2,
				Color(WHITE, alpha * 0.8),
				1.5,
				true
			)


func mastery_entry():
	return entry_tier == 2 and not changed_links


func entry_title():
	if not changed_links:
		return CARDS[aid_feedback]
	var link = changed_links[0]
	return AWAKEN[link] if entry_tier == 3 else BONDS[link][2]


func draw_entry_title(age):
	var alpha = smoothstep(0, 0.08, age) * (1.0 - smoothstep(0.85, ENTRY_TITLE_TIME, age))
	if alpha <= 0:
		return
	var ink = GOLD if entry_tier == 3 or mastery_entry() else HUES[aid_feedback]
	var y = 360.0
	# Keep the declaration off the hit point. Preserve the side chosen at pickup.
	if absf(entry_origin.y - y) < 128:
		y += -144 if entry_origin.y >= y else 144
	if absf(player.x - 492) < 262:
		alpha *= smoothstep(62, 116, absf(player.y - y))
	var reveal = 1.0 - pow(1.0 - minf(1, age / 0.19), 3) if full_effects else 1.0
	var center = Vector2(492, y)
	var span = 196 + 116 * reveal
	# Feather the ribbon into the illustration on each side.
	for side in [-1, 1]:
		var end = center + Vector2(side * span, 0)
		var rise = Vector2(0, 60)
		draw_polygon(
			PackedVector2Array(
				[center - rise, center + rise, end + rise * 0.72, end - rise * 0.72]
			),
			PackedColorArray(
				[
					Color(DARK, alpha * 0.97),
					Color(DARK, alpha * 0.97),
					Color(DARK, 0),
					Color(DARK, 0)
				]
			)
		)
		for sign_y in [-1, 1]:
			var offset = Vector2(0, sign_y * 54)
			var line_end = end + offset * 0.83
			draw_line(center + offset, line_end, Color(ink, alpha * 0.8), 1.6, true)
			draw_line(
				center + offset * 1.10,
				center.lerp(end, 0.66) + offset,
				Color(GOLD, alpha * 0.6),
				1,
				true
			)
			diamond(line_end.x, line_end.y, 5, Color(WHITE, alpha))
		var star = center + Vector2(side * (144 + 35 * reveal), 10)
		diamond(star.x, star.y, 9, Color(ink, alpha))
		diamond(star.x, star.y, 4, Color(WHITE, alpha))
		draw_line(star - Vector2.UP * 21, star + Vector2.UP * 21, Color(ink, alpha), 1.5, true)
	var tag = ["援 护  ·  初 鸣", "援 护  ·  共 鸣", "羁 绊  ·  成 型", "羁 绊  ·  觉 醒"][entry_tier]
	if mastery_entry():
		tag = "援 护  ·  极 意"
	var size = roundi(52 + 14 * (1 - reveal))
	var title = entry_title()
	draw_string(SANS, center + Vector2(-200, -26), tag, CENTER, 400, 21, Color(ink, alpha))
	for width in [12, 5]:
		draw_string_outline(
			SERIF,
			center + Vector2(-200, 31),
			title,
			CENTER,
			400,
			size,
			width,
			Color(ink if width == 12 else DARK, alpha * (0.35 if width == 12 else 1.0))
		)
	draw_string(SERIF, center + Vector2(-200, 31), title, CENTER, 400, size, Color(WHITE, alpha))


func draw_entry_sparks(age, ink):
	for point in entry_sparks:
		var delta = point - entry_origin
		var start = 0.30 * delta.length() / ENTRY_RADII[entry_tier]
		var f = (age - start) / 0.30
		if f < 0 or f >= 1:
			continue
		var p = point + delta.normalized() * 24 * f
		var r = 11 * (1 - f)
		draw_line(p - Vector2.UP * r, p + Vector2.UP * r, Color(WHITE, 1 - f), 2, true)
		draw_line(p - Vector2.RIGHT * r, p + Vector2.RIGHT * r, Color(ink, 1 - f), 2, true)
		diamond(p.x, p.y, r * 0.5, Color(WHITE, 1 - f))


# The burst stays where bullets were erased. The protection arc follows the pilot.
func draw_aid_entry(age):
	var t = 1.0 - entry_left / ENTRY_TIME
	var sweep = minf(1.0, age / 0.30)
	var radius = lerpf(22, ENTRY_RADII[entry_tier], sweep)
	var alpha = 1.0 - smoothstep(0.48, ENTRY_RING_TIME, age)
	var ink = HUES[aid_feedback]
	var accent = GOLD if mastery_entry() else ink
	if changed_links:
		var pair = BONDS[changed_links[0]]
		accent = HUES[pair[1] if pair[0] == aid_feedback else pair[0]]
	var origin = entry_origin
	var strength = 1.0 if full_effects else 0.45
	# Bright leading edge, colored wake and an inner echo at the actual clear radius.
	draw_circle(origin, radius, Color(ink, alpha * strength * 0.11))
	for width in [48, 26, 14]:
		draw_arc(
			origin, radius, 0, TAU, 112, Color(ink, alpha * strength * 6.0 / width), width, true
		)
	draw_arc(origin, radius, 0, TAU, 112, Color(ink, alpha), 10, true)
	draw_arc(origin, radius, 0, TAU, 112, Color(WHITE, alpha), 4, true)
	draw_arc(origin, radius * 0.86, 0, TAU, 112, Color(accent, alpha * 0.9), 2, true)
	if entry_left > 0:
		draw_arc(player, 46, -PI / 2, -PI / 2 + TAU * (1 - t), 56, Color(WHITE, 0.9), 2.5, true)
	if entry_tier >= 2:
		draw_arc(origin, radius - 9, 0, TAU, 96, Color(accent, alpha), 2, true)
	if not full_effects:
		return
	draw_entry_sparks(age, ink)
	var count = [12, 16, 20, 24][entry_tier]
	for j in count:
		var a = TAU * j / count + t * 0.38 + aid_feedback * 0.43
		var ray = Vector2.from_angle(a)
		var hue = accent if j % 2 else ink
		var tip = origin + ray * radius
		var tail = ray * (8 + entry_tier * 4) * sweep
		draw_line(tip - tail, tip, Color(hue, alpha * 0.72), 2, true)
		diamond(tip.x, tip.y, 3 + entry_tier, Color(WHITE, alpha))
		if entry_tier >= 1:
			var spark = tip - tail * (1.6 + sin(j * 19.0))
			diamond(spark.x, spark.y, 3, Color(hue, alpha))
		if entry_tier == 3 and j % 3 == 0:
			draw_arc(origin, radius - 17, a - 0.28, a + 0.28, 20, Color(GOLD, alpha), 3, true)


func player_choice_anchor():
	# Leave space for the boss HUD above and the enemy marker below.
	return Vector2(clampf(player.x, AREA.position.x + 210, AREA.end.x - 210), player.y)


func choice_side():
	# Keep the current side through small dodges near the switching point.
	if player.y < 302:
		choices_below = true
	elif player.y > 366:
		choices_below = false
	return 1 if choices_below else -1


func keyboard_wheel(held):
	if mode != Mode.PLAY or trial_active or stick.concentrated() or aid_time > 0.55:
		return false
	return held or (not touch_ui and not offers.is_empty() and offer_preview > 0)


func draw_player_choices(keyboard = false):
	var p = player_choice_anchor()
	var side = choice_side()
	var showing = (
		keyboard
		or (
			wheel_mode == Wheel.PLAYER
			and stick.concentrated()
			and action_offset.length() >= DRAG_THRESHOLD
		)
	)
	var cards = wheel_cards()
	var available = not cards.is_empty() and not trial_active
	if not showing:
		if time - entry_start < ENTRY_TITLE_TIME:
			return
		var text = ""
		if aid_time > 0.55 and changed_links:
			var i = changed_links[0]
			var pos = Vector2(clampf(player.x, 202, 782), player.y + side * 115)
			var title = "觉醒 · " + AWAKEN[i] if awakened(i) else "成型 · " + BONDS[i][2]
			if changed_links.size() > 1:
				title += "  +%d" % (changed_links.size() - 1)
			draw_rect(Rect2(pos - Vector2(180, 30), Vector2(360, 60)), Color(DARK, 0.82))
			pair_portraits(i, pos.x - 172, pos.y - 21, 42)
			mid(title, pos.x + 44, pos.y - 5, 21, GOLD if awakened(i) else SKY, true)
			mid(link_effect(i), pos.x + 44, pos.y + 20, 18, WHITE)
			return
		if aid_time > 0.55:
			text = CARDS[aid_feedback] + " · %d阶" % levels[aid_feedback]
		elif available and assist_flash > 0.35:
			text = "上推松开看详情"
		if text:
			var pos = Vector2(clampf(player.x, 116, 868), p.y + side * 99)
			draw_rect(Rect2(pos - Vector2(87, 15), Vector2(174, 30)), Color(DARK, 0.8))
			if aid_time > 0.55:
				portrait(aid_feedback, Rect2(pos.x - 84, pos.y - 13, 26, 26))
				pos.x += 15
			mid(text, pos.x, pos.y + 7, 18, GOLD)
		return
	for i in 5:
		var skill = i == 0
		if skill or i == 4:
			var center = p + Vector2(-182 if skill else 182, side * 99)
			action_badge(center, skill, 35)
			if keyboard:
				draw_rect(Rect2(center + Vector2(-26, 36), Vector2(52, 23)), DARK)
				mid("E" if skill else "空格", center.x, center.y + 54, 17, WHITE)
		elif available and i <= cards.size():
			var slot = i - 1
			var id = cards[slot]
			var column = wheel_column(slot, cards.size())
			var pos = p + Vector2((column - 1) * 96, side * (159 if column == 1 else 133))
			var selected = slide_slot == slot and slide_id == id
			var r = Rect2(pos - Vector2(32, 32), Vector2(64, 64))
			var links = bond_changes(id)
			var ink = GOLD if selected else WHITE
			if links:
				ink = GOLD if awakened(links[0], id) else SKY
			wheel_mark(id, r)
			if selected:
				draw_inspect_ring(pos, 29)
			draw_rect(r.grow(2), ink, false, 4 if selected else 1)
			if links:
				var pair = BONDS[links[0]]
				var other = pair[0] if pair[1] == id else pair[1]
				var chip = pos + Vector2(29, -21)
				draw_circle(chip, 16, DARK)
				draw_arc(chip, 15, 0, TAU, 28, ink, 2, true)
				mid(MARKS[other], chip.x, chip.y + 7, 20, HUES[other], true)
			if keyboard:
				var key = pos + Vector2(-25, -25)
				draw_circle(key, 15, DARK)
				draw_arc(key, 14, 0, TAU, 32, GOLD, 2, true)
				mid(str(i), key.x, key.y + 7, 20, GOLD, true)
				draw_rect(Rect2(pos + Vector2(-44, -64), Vector2(88, 23)), Color(DARK, 0.9))
				mid(CARDS[id], pos.x, pos.y - 46, 17, HUES[id])
			var badge = tier_badge(id)
			draw_rect(Rect2(pos + Vector2(-44, 34), Vector2(88, 26)), Color(DARK, 0.86))
			mid(badge, pos.x, pos.y + 54, 18 if links else 20, ink)
	if standby and not slide_valid() and not slide_box.has_area():
		var hint = (
			("待命" if upper_stored() else "下拉待命")
			if not keyboard
			else ("待命" if upper_stored() else "V 待命")
		)
		if not upper_stored():
			for id in standby:
				hint += "  " + MARKS[id]
		var here = p + Vector2(0, side * (242 if keyboard else 215))
		draw_rect(Rect2(here - Vector2(102, 15), Vector2(204, 30)), DARK)
		mid(hint, here.x, here.y + 7, 19, GOLD)
	if keyboard:
		return
	var headline = ""
	var detail = ""
	if available and slide_valid():
		headline = (
			("待命 · " if slide_stored else "") + CARDS[slide_id] + " · " + aid_preview(slide_id)
		)
		detail = slide_hint(slide_id)
	elif slide_box == TOUCH_SKILL:
		headline = SKILL[hero]
		if skill_bond() >= 0:
			detail = skill_hint()
	elif slide_box == TOUCH_SPELL:
		headline = SPELL[hero]
	if headline:
		var pos = p + Vector2(0, side * (239 if available else 119))
		if side > 0 and available:
			pos.y += 6
		var half_width = 199 if slide_stored else (176 if detail else 68)
		draw_rect(
			Rect2(pos - Vector2(half_width, 17), Vector2(half_width * 2, 56 if detail else 34)),
			Color(DARK, 0.82)
		)
		mid(headline, pos.x, pos.y + 7, 21, GOLD, true)
		if detail:
			mid(detail, pos.x, pos.y + 30, 19, WHITE)


func aid_preview(id):
	var change = ["新获 1阶 初鸣", "1阶 → 2阶 共鸣", "2阶 → 3阶 极意"][levels[id]]
	if bond_changes(id):
		change += " · " + aid_tag(id)
	return change


func action_wheel_center() -> Vector2:
	# Move the HUD with the finger without changing the gesture origin.
	var finger = action_origin + action_offset
	var center = finger - Vector2(0, 168)
	# Ease sideways where the screen edge leaves no room above the finger.
	var shift = 208.0 * (1.0 - smoothstep(304.0, 398.0, finger.y))
	center.x -= shift
	return center.clamp(Vector2(140, 229), Vector2(1140, 650))


func draw_action_stick():
	var p = action_wheel_center()
	var ink = SKY
	var thumb = p + action_offset.limit_length(61)
	hud.draw_circle(p, 63, Color(DARK, 0.38))
	hud.draw_arc(p, 63, 0, TAU, 48, Color(ink, 0.7), 2, true)
	hud.draw_line(p, thumb, Color(ink, 0.45), 8, true)
	hud.draw_circle(thumb, 26, Color(ink, 0.36))
	hud.draw_arc(thumb, 26, 0, TAU, 40, ink, 2, true)
	var cards = wheel_cards()
	for i in 5:
		if i > 0 and i < 4 and (i > cards.size() or trial_active):
			continue
		var column = wheel_column(i - 1, cards.size()) if i > 0 and i < 4 else i - 1
		var angle = deg_to_rad([-90, -36, 0, 36, 90][column + 1])
		var target = p + Vector2.UP.rotated(angle) * 101
		var box = TOUCH_SKILL if i == 0 else (TOUCH_SPELL if i == 4 else quick_box(column))
		var selected = slide_box == box
		var color = GOLD if selected else ink
		if i > 0 and i < 4:
			var id = cards[i - 1]
			target = p + Vector2.UP.rotated(angle) * 133
			var r = Rect2(target - Vector2(25, 25), Vector2(50, 50))
			wheel_mark(id, r)
			if selected:
				draw_inspect_ring(target, 23)
			hud.draw_rect(r.grow(2), color, false, 4 if selected else 1.5)
			var badge = tier_badge(id)
			hud.draw_rect(Rect2(target.x - 38, target.y + 26, 76, 25), Color(DARK, 0.96))
			mid(badge, target.x, target.y + 46, 18, GOLD if selected or levels[id] else WHITE)
		else:
			action_badge(target, i == 0, 34)
	if slide_valid():
		hud.draw_rect(Rect2(p.x - 136, p.y - 224, 272, 60), Color(DARK, 0.94))
		mid(("待命 · " if slide_stored else "") + CARDS[slide_id], p.x, p.y - 200, 22, GOLD, true)
		mid(aid_preview(slide_id), p.x, p.y - 174, 20, WHITE)


func crystal(p, t, blink):
	if in_ex:
		Mountain.mask(self, p, t, blink)
		return
	var ice = WHITE if blink else SKY
	canvas.draw_circle(p, 35, Color("2848a9"))
	for i in 6:
		var v = Vector2.from_angle(i * TAU / 6 + t * 0.62)
		var a = p + v * 17
		var b = p + v * (54 + sin(3 * t) * 5)
		var d = p + v * 31
		var s = v.orthogonal() * 10
		canvas.draw_colored_polygon(PackedVector2Array([a, d + s, b]), ice)
		canvas.draw_colored_polygon(PackedVector2Array([a, d - s, b]), Color("5580ed"))
		canvas.draw_line(d + s, b, WHITE, 2, true)
	diamond(p.x, p.y, 25, ice)
	diamond(p.x, p.y, 20, Color("483191"))
	diamond(p.x, p.y, 13, Color("fc95ef"))
	diamond(p.x, p.y, 6, WHITE)


func intermission():
	return mode in [Mode.FORK, Mode.GIFT, Mode.NOMINATE, Mode.CONTRACT]


func draw_trial_ice():
	if trial_break > 0:
		var t = 1 - trial_break / TRIAL_BREAK
		for i in trial_ice.size():
			var pos = trial_ice[i]
			for j in 3:
				var dir = Vector2.from_angle(i * 2.4 + j * TAU / 3 + t)
				var point = pos + dir * (15 + i % 47) * t + Vector2.DOWN * 65 * t * t
				if AREA.has_point(point):
					draw_line(
						point, point + dir * 9 * (1 - t), Color(SKY if j else WHITE, 1 - t), 3, true
					)
		draw_arc(RING_CENTER, 50 + 450 * t, 0, TAU, 80, Color(SKY, 1 - t), 4, true)
	elif trial_time >= 4 and trial_time < 4.65:
		for bullet in field.bullets:
			draw_arc(bullet.pos, 10, 0, TAU, 12, Color(WHITE, 0.5), 1.5, true)
	elif trial_time >= 8:
		for i in 6:
			var angle = i * TAU / 6 + (trial_time - 8) * 0.46
			var d = Vector2.from_angle(angle)
			draw_line(RING_CENTER + 32 * d, RING_CENTER + 327 * d, Color(SKY, 0.13), 5, true)


func trial_panel():
	var left = maxf(0, TRIAL_SECONDS - trial_time)
	var danger = left <= 3
	var objective = TRIAL_OBJECTIVES[trial]
	portrait(ART[2], Rect2(1000, 18, 64, 64))
	label("琪露诺", 1078, 56, 24, SKY)
	hud.draw_rect(TOUCH_PAUSE, Color("233550"))
	for i in 2:
		line(1217 + i * 16, 35, 1217 + i * 16, 61, WHITE, 5)
	mid("耐久符卡", 1131, 130, 25, SKY, true)
	mid("绝对零度的十二秒", 1131, 169, 25, WHITE, true)
	mid("%.1f 秒" % (ceilf(left * 10) / 10), 1131, 240, 40, ROSE if danger else GOLD, true)
	bar(1004, 258, 254, 7, left / TRIAL_SECONDS, ROSE if danger else SKY)
	mid(trial_stage(), 1131, 311, 22, SKY)
	mid(TRIAL_NAMES[trial], 1131, 377, 26, GOLD, true)
	mid(objective, 1131, 413, 18, WHITE)
	mid("受击 %d   /   擦弹 %d" % [trial_hits, trial_grazes], 1131, 458, 22, WHITE)
	mid("左弧容错 · 右弧时间" if trial == Trial.SAFE else "左弧擦弹 · 右弧时间", 1131, 492, 17, MUTED)
	mid("射击、援助与羁绊封印", 1131, 527, 19, MUTED)
	mid("技能与符卡封印", 1131, 556, 19, MUTED)
	if trial_intro > 0:
		hud.draw_rect(Rect2(120, 231, 744, 220), Color(DARK, 0.93))
		trim(Rect2(125, 236, 734, 210), SKY)
		mid("琪露诺  /  耐久练习" if spell_lab else "琪露诺  /  耐久符卡", 492, 279, 23, SKY)
		mid("「绝对零度的十二秒」", 492, 335, 40, WHITE, true)
		mid("坚持 12 秒  ·  " + objective, 492, 379, 23, GOLD)
		mid(TRIAL_RULE, 492, 421, 19, WHITE)
	elif trial_break > 0:
		mid("冰晶碎裂" if left <= 0 else "挑战结束", 492, 335, 42, WHITE, true)
	elif player.y > 100:
		var hint = trial_stage()
		if trial_time >= 3.25 and trial_time < 4:
			hint = "即将冻结"
		if trial_time >= 4 and trial_time < 4.65:
			hint = "冻结 · 即将反向"
		if trial_time >= 7.2 and trial_time < 8:
			hint = "冰环将至 · 寻找金色缺口"
		mid(
			"耐久「绝对零度的十二秒」  /  %s    %.1f 秒" % [hint, ceilf(left * 10) / 10],
			492,
			56,
			22,
			ROSE if danger else SKY,
			true
		)


const NOMINATE_BUTTON = Rect2(476, 570, 328, 70)
const RETURN_BUTTON = Rect2(515, 568, 250, 72)
const PACT_COLORS = [ROSE, Color("cfa7ff"), SKY, GOLD]


func offer_box(i):
	return Rect2(142 + i * 340, 193, 316, 350)


func reroll_box(i):
	return Rect2(166 + i * 340, 564, 268, 72)


const SLOT_KEYS = [
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_Q, KEY_W, KEY_E, KEY_R
]


func ally_box(i):
	return Rect2(58 + i % 4 * 294, 118 + i / 4 * 141, 282, 130)


func block_fork_press():
	# Require a quiet interval after the last press. Never queue blocked inputs.
	if fork_guard <= 0:
		return false
	fork_guard = maxf(fork_guard, 0.30)
	return true


func confirm_skip():
	if mode == Mode.FORK and skip_pending:
		skip_pending = false
		choose_trial(Trial.SKIP)
		card_select = 0
		fork_guard = 0.35


func intermission_hover(pos):
	if fork_guard > 0:
		return false
	if mode == Mode.FORK and skip_pending and SKIP_CONFIRM.has_point(pos):
		return true
	if mode == Mode.NOMINATE:
		for i in treasures.deck:
			if ally_box(i).has_point(pos):
				return i not in treasures.choices
		return RETURN_BUTTON.has_point(pos)
	for i in 3:
		if offer_box(i).has_point(pos):
			return not inspecting or i == 2
		if (
			not inspecting
			and reward_available
			and trial == Trial.SAFE
			and reroll_box(i).has_point(pos)
		):
			return not treasures.alternatives(i).is_empty()
	return (
		reward_available
		and trial == Trial.BOLD
		and not inspecting
		and NOMINATE_BUTTON.has_point(pos)
	)


func intermission_tap(pos):
	if mode == Mode.GIFT and opening and RouteUI.BACK.has_point(pos):
		mode = Mode.MENU
		act = -1
		return
	if block_fork_press():
		return
	if mode == Mode.FORK and skip_pending and SKIP_CONFIRM.has_point(pos):
		confirm_skip()
		return
	if mode == Mode.NOMINATE:
		if RETURN_BUTTON.has_point(pos):
			mode = Mode.GIFT
		else:
			for i in treasures.deck:
				if ally_box(i).has_point(pos):
					nominate(i)
		return
	for i in 3:
		if offer_box(i).has_point(pos):
			decide(i)
			return
		if mode == Mode.GIFT and not inspecting and reroll_box(i).has_point(pos):
			reroll(i)
	if (
		mode == Mode.GIFT
		and reward_available
		and trial == Trial.BOLD
		and not inspecting
		and NOMINATE_BUTTON.has_point(pos)
	):
		mode = Mode.NOMINATE


func decide(i):
	match mode:
		Mode.FORK:
			if i == Trial.SKIP:
				skip_pending = true
				card_select = i
				return
			skip_pending = false
			choose_trial(i)
		Mode.GIFT:
			if inspecting and i != 2:
				return
			pick_gift(i)
		Mode.CONTRACT:
			enter_hall(i)
	card_select = 0


func intermission_key(k, confirm):
	if (confirm or k in [KEY_1, KEY_2, KEY_3, KEY_R]) and block_fork_press():
		return
	if fork_guard > 0:
		return
	if mode == Mode.FORK and skip_pending:
		if confirm:
			confirm_skip()
			return
		if k == KEY_ESCAPE:
			skip_pending = false
			card_select = 0
			return
		if k in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
			skip_pending = false
	if mode == Mode.NOMINATE:
		if k == KEY_ESCAPE:
			mode = Mode.GIFT
		elif k in SLOT_KEYS and SLOT_KEYS.find(k) < Treasures.NAMES.size():
			nominate(SLOT_KEYS.find(k))
		return
	if inspecting and k in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
		return
	if k in [KEY_A, KEY_LEFT]:
		card_select = (card_select + 2) % 3
	if k in [KEY_D, KEY_RIGHT]:
		card_select = (card_select + 1) % 3
	if k >= KEY_1 and k <= KEY_3:
		decide(k - KEY_1)
	elif confirm:
		decide(card_select)
	elif k == KEY_ESCAPE and mode == Mode.GIFT and opening:
		mode = Mode.MENU
		act = -1
	elif k == KEY_R and mode == Mode.GIFT and reward_available and not inspecting:
		if trial == Trial.SAFE:
			reroll(card_select)
		else:
			mode = Mode.NOMINATE


# Keep both groups in view while comparing rewards. A reserved copy has
# no active level and may also appear in the first group.
func draw_lineup(top):
	var active = []
	for id in levels.size():
		if levels[id] > 0:
			active.append(id)
	var total = active.size() + standby.size()
	if not total:
		mid("暂无已登场的援护", 640, top + 55, 21, MUTED)
		return
	var headers = 2 if active and standby else 1
	var pitch = minf(100, floorf((1220 - headers * 86.0) / total))
	var x = roundf((1280 - total * pitch - headers * 86) / 2.0)
	for held in [false, true]:
		var group = standby if held else active
		if group.is_empty():
			continue
		var ink = GOLD if held else SKY
		var width = group.size() * pitch + 86
		hud.draw_rect(Rect2(x + 3, top, width - 6, 87), Color(DARK, 0.91))
		hud.draw_rect(Rect2(x + 3, top, 80, 87), Color(ink, 0.10))
		line(x + 3, top, x + 3, top + 87, ink, 2)
		mid("待命" if held else "已登场", x + 43, top + 38, 19, ink, true)
		mid("× %d" % group.size(), x + 43, top + 66, 19, WHITE)
		x += 86
		for id in group:
			var cx = roundf(x + pitch / 2)
			portrait(id, Rect2(cx - 26, top + 5, 52, 52))
			if not held:
				hud.draw_rect(Rect2(cx - 34, top + 3, 33, 21), DARK)
				label(
					"%d阶" % levels[id],
					cx - 34,
					top + 19,
					15,
					GOLD if levels[id] >= 2 else WHITE,
					33,
					CENTER
				)
			mid(CARDS[id], cx, top + 80, 17, HUES[id])
			x += pitch


const TreasureUI = preload("res://treasure_ui.gd")


func intermission_screen():
	hud.draw_rect(FULL, Color("040c22ac"))
	if mode in [Mode.GIFT, Mode.NOMINATE]:
		TreasureUI.draw(self)
		return
	var heading = "琪露诺的耐久符卡"
	var sub = "雾之湖已通关  ·  援助已保留，试炼失败只失去额外奖励"
	if act >= 0:
		heading = "残响调查  ·  耐久符卡"
		sub = (
			route_name()
			+ ("    /    已取得残响之证" if Proof.ECHO in evidence else "    /    通过任一挑战获得残响之证")
		)
	elif 2 in survived_spells:
		sub = "撑过交错霜华  ·  雾之湖已通关，待选机会保留"
	var foot = TRIAL_RULE
	if mode == Mode.CONTRACT:
		heading = "第二幕  ·  冰晶回廊"
		sub = "珍宝已生效    /    出发时恢复 2 格生命    /    选择一份契约或直接出发"
		foot = "道中 28 秒    ·    击破核心或撑过 %d 秒    ·    契约持续到本局结束" % SPELL_LIMITS[4]
	if act == 2:
		heading = "终幕加赛  ·  耐久符卡"
		sub = "三幕已通关  ·  挑战成功可获得额外分数"
		if investigating and Proof.ECHO not in evidence:
			sub += "和残响之证"
		elif investigating:
			sub += "  /  残响之证已取得"
	mid(heading, 640, 100, 44, WHITE, true)
	mid(sub, 640, 149, 21, GOLD)
	for i in 3:
		var box = offer_box(i)
		var x = box.get_center().x
		var chosen = fork_guard <= 0 and (not touch_ui or skip_pending) and card_select == i
		var c = PACT_COLORS[pact_choices[i]] if mode == Mode.CONTRACT else [SKY, ROSE, GOLD][i]
		hud.draw_rect(box, DARK)
		hud.draw_rect(box, Color(c, 0.12 if chosen else 0.025))
		trim(box, GOLD if chosen else Color(c, 0.65))
		var pact_screen = mode == Mode.CONTRACT
		var id = pact_choices[i] if pact_screen else i
		var title = PACT_NAMES[id] if pact_screen else TRIAL_NAMES[i]
		var tag = ["稳妥  /  12 秒", "冒险  /  12 秒", "跳过试炼"][i]
		var cost = TRIAL_OBJECTIVES[i] if i < 2 else "照常选择珍宝"
		var gain = ["可重抽一件同类珍宝", "可指定一件珍宝进入候选", "跳过后不可返回"][i]
		if act == 2:
			if i == 2:
				title = "跳过挑战"
				tag = "直接继续"
				cost = "不获得加分"
				gain = final_destination() if Proof.ECHO in evidence else "普通结局"
			else:
				gain = "成功  +%d 分" % FINAL_REWARDS[i]
		if pact_screen:
			tag = "自由出发" if id == Pact.NONE else "异变契约"
			cost = PACT_COST[id]
			gain = PACT_GAIN[id]
		mid(tag, x, 245, 19, c)
		var p = Vector2(x, 328)
		hud.draw_circle(p, 54, Color(c, 0.12))
		hud.draw_arc(p, 54, 0, TAU, 60, c, 1.5, true)
		if i == 2:
			yin(p, 32, c)
		elif pact_screen and id == Pact.NIGHT:
			hud.draw_circle(p, 33, c, true, -1, true)
			hud.draw_circle(p + Vector2(12, -9), 29, DARK, true, -1, true)
			diamond(p.x + 19, p.y + 1, 8, c)
		elif pact_screen and id == Pact.MIST:
			for j in 3:
				var d = Vector2.from_angle(j * TAU / 3 + clock * 0.25)
				hud.draw_circle(p + d * 20, 19, Color(c, 0.38), true, -1, true)
				diamond(p.x + d.x * 33, p.y + d.y * 33, 7, c)
		elif not pact_screen and i == 1:
			crystal(p, clock, false)
		else:
			for j in 8:
				var v = Vector2.from_angle(j * PI / 4 + clock * 0.3)
				hud.draw_line(p + v * 14, p + v * 41, c, 2, true)
				diamond(p.x + v.x * 36, p.y + v.y * 36, 6, c)
			diamond(x, 328, 12, c)
		mid(title, x, 427, 30, WHITE, true)
		mid(cost, x, 470, 18)
		mid(gain, x, 510, 18, c)
		if not touch_ui:
			label(str(i + 1), box.position.x + 16, 225, 18, c)
	if fork_guard > 0 and mode in [Mode.FORK, Mode.GIFT]:
		for i in 3:
			hud.draw_rect(offer_box(i), Color(DARK, 0.35))
		bar(142, 175, 996, 4, 1 - fork_guard / (FORK_GUARD if mode == Mode.FORK else 0.35), SKY)
	if mode == Mode.FORK:
		if skip_pending:
			mid("也可直接选择左侧任一挑战", 492, 594, 20, MUTED)
			button(SKIP_CONFIRM, "确认跳过" if touch_ui else "确认跳过  [ Enter ]")
		elif fork_guard > 0:
			mid("请稍候，松开后再选择", 640, 592, 21, GOLD)
		else:
			mid("选择挑战或跳过试炼", 640, 592, 21, GOLD)
		label("特殊规则  /  " + TRIAL_RULE, 100, 643, 21, SKY, 1080, CENTER)
		var reminder = "失败只失去额外奖励，生命、残机和正关构筑全部保留"
		if act == 2:
			reminder = "失败或跳过不扣分，保留生命与构筑"
			if not investigating or Proof.SOURCE not in evidence:
				reminder += "  /  加赛后进入普通结局"
			elif Proof.ECHO in evidence:
				reminder += "  /  不影响后续追查"
			else:
				reminder = "通过后" + final_destination() + "，失败或跳过不扣分，进入普通结局"
		label(reminder, 100, 681, 19, WHITE, 1080, CENTER)
	else:
		mid(foot, 640, 697 if mode == Mode.GIFT else 620, 19, MUTED)


func practice_panel():
	var y = 252 if touch_ui else 498
	var n = counter_threshold()
	var ink = GOLD if counter_flash > 0 else SKY
	mid("擦弹反击   ×  %d" % counters, 1131, y, 25, ink, true)
	for i in n:
		var x = 1131 + (i - (n - 1) * 0.5) * 42
		diamond(x, y + 31, 12, ink if i < stack or counter_flash > 0.55 else RULE)
		diamond(x, y + 31, 5, WHITE if i < stack else DARK)
	var hint = "还差 %d 层" % (n - stack)
	if counter_flash > 0:
		hint = "斩击全场" if levels[3] else "光束反击"
	elif inv > 0:
		hint = "无敌期间不计擦弹"
	mid("停火中 · 暂停反击" if ceasefire else hint, 1131, y + 73, 19, ink)
	if touch_ui:
		mid("点下方按钮切换反击", 1131, 382, 17, MUTED)
	var title = ["基础反击", "半灵反击  I", "半灵反击  II", "半灵反击 · 极意"][levels[3]]
	button(practice_switch(), title + ("" if touch_ui else "   [ T ]"), false)


func enemy_marker():
	# Keep the label entirely below the playable rectangle even at minimum range.
	var x = trial_pos.x if trial_active else boss.p.x
	var y = AREA.end.y
	var ink = Color("ff4969")
	hud.draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(x - 60, y),
				Vector2(x + 60, y),
				Vector2(x + 42, y + 20),
				Vector2(x - 42, y + 20)
			]
		),
		Color("a21742")
	)
	line(x - 61, y, x + 61, y, ink, 2)
	for side in [-1, 1]:
		diamond(x + side * 41, y + 9, 4, GOLD)
		line(x + side * 65, y + 1, x + side * 51, y + 17, ink, 2)
	mid("ENEMY", x, y + 16, 15, WHITE, true)


func enemy_shadow():
	var p = Vector2(trial_pos.x if trial_active else boss.p.x, AREA.end.y - 15)
	var opacity = 0.18 if p.distance_to(player) < 65 else 0.60
	var ink = Color(ROSE, opacity)
	if phase == 4:
		for i in 6:
			var dir = Vector2.from_angle(i * PI / 3)
			draw_line(p, p + dir * 18, ink, 5, true)
	else:
		draw_texture_rect_region(
			ACTORS, Rect2(p - Vector2(24, 25), Vector2(48, 47)), Rect2(1448, 0, 724, 724), ink
		)
	draw_colored_polygon(
		PackedVector2Array([p + Vector2(-9, 16), p + Vector2(0, 6), p + Vector2(9, 16)]), ROSE
	)


func draw_barrier():
	var ratio = barrier_left / BARRIER_TIME
	var age = BARRIER_TIME - barrier_left
	var red = Color("ff315c")
	var ink = GOLD if barrier_left > 0.45 else ROSE
	# The pulse stays at the cast point. Only protection follows the player.
	if age < 0.48:
		var fade = 1.0 - smoothstep(0.17, 0.48, age)
		var pulse = (
			local_radius(BARRIER_RADIUS) * lerpf(0.22, 1.0, 1.0 - pow(1.0 - minf(1, age / 0.21), 3))
		)
		draw_circle(barrier_origin, pulse, Color(red, fade * 0.14))
		draw_arc(barrier_origin, pulse, 0, TAU, 96, Color(red, fade * 0.58), 16, true)
		draw_arc(barrier_origin, pulse, 0, TAU, 96, Color(WHITE, fade), 4, true)
		if full_effects:
			for i in 16:
				var dir = Vector2.from_angle(TAU * i / 16)
				draw_line(
					barrier_origin + dir * pulse * 0.75,
					barrier_origin + dir * pulse,
					Color(GOLD, fade),
					2,
					true
				)
	var r = METER_RADIUS + 30.0 + 6.0 * maxf(0, 1 - age * 4)
	draw_circle(player, r, Color(red, 0.11))
	draw_arc(player, r, 0, TAU, 96, Color(red, 0.38), 16, true)
	draw_arc(player, r, 0, TAU, 96, DARK, 10, true)
	draw_arc(player, r, 0, TAU, 96, Color(red, 0.62), 4, true)
	var end = -PI / 2 + TAU * ratio
	draw_arc(player, r, -PI / 2, end, 96, ink, 7, true)
	draw_arc(player, r, -PI / 2, end, 96, WHITE, 2, true)
	if full_effects:
		for i in 8:
			var start = Vector2.from_angle(age * 1.3 + i * TAU / 8)
			draw_line(
				player + start * (r - 7),
				player + start.rotated(PI / 2) * (r - 7),
				Color(GOLD, 0.6),
				1.6,
				true
			)
	for i in 8:
		var angle = i * TAU / 8 + age * 1.3
		draw_set_transform(player + Vector2.from_angle(angle) * (r - 13), angle)
		draw_rect(Rect2(-7, -13, 14, 26), red)
		draw_rect(Rect2(-5, -11, 10, 22), WHITE)
		diamond(0, 0, 5, red)
		draw_line(Vector2(0, -9), Vector2(0, 9), red, 1.5)
	draw_set_transform(Vector2.ZERO)
	draw_circle(player + Vector2.from_angle(end) * r, 6, WHITE)
	if (
		(
			touch_ui
			and wheel_mode == Wheel.PLAYER
			and stick.concentrated()
			and action_offset.length() >= DRAG_THRESHOLD
		)
		or keyboard_wheel(Input.is_key_pressed(KEY_TAB))
	):
		return
	var p = Vector2(clampf(player.x, 76, 908), player.y + (-125 if player.y > 568 else 125))
	draw_rect(Rect2(p - Vector2(71, 15), Vector2(142, 30)), DARK)
	draw_rect(Rect2(p - Vector2(71, 15), Vector2(142, 30)), ink, false, 1.5)
	mid("结界  ·  %.1f 秒" % (ceilf(barrier_left * 10) / 10), p.x, p.y + 7, 19, ink, true)


func invincibility_status():
	var ink = GOLD if inv > BARRIER_TIME * 0.25 else ROSE
	var rect = Rect2(1063, 49, 121, 36) if touch_ui else Rect2(1081, 142, 181, 39)
	hud.draw_rect(rect, DARK)
	mid("无敌  %.1f 秒" % (ceilf(inv * 10) / 10), rect.get_center().x, rect.position.y + 22, 18, ink)
	bar(rect.position.x + 6, rect.end.y - 8, rect.size.x - 12, 5, inv / BARRIER_TIME, ink)

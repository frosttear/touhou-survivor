extends RefCounted
# Times are measured inside the verse. The battle owns the clock and the
# checkpointed beat, so pauses and retries never advance the score.
const LEAD = 0.65


static func section(g, count):
	return clampi(floori((g.phase_time + 0.000001) * count / g.duration), 0, count - 1)


static func next_action(g, score):
	var stage = section(g, score.size())
	var span = float(g.duration) / score.size()
	if g.boss.get("verse", 0) != stage:
		g.boss.verse = stage
		g.beat = 0
		g.cue("alert")
	var cues = score[stage]
	if g.beat >= cues.size():
		return -1
	var when = stage * span + LEAD + cues[g.beat] * (span - LEAD)
	if g.phase_time + 0.000001 < when:
		return -1
	g.beat += 1
	return g.beat - 1

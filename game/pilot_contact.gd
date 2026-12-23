extends RefCounted

# A pair of upright cylinders. Both peers solve the same ordered pair
# after the same 120 Hz substep. Keep all contact out of the solo path.
const Arena=preload("res://game/arena.gd")
const SPACING=Arena.RADIUS*2.
const TOLERANCE=.00001

static func resolve(a,b,before_a:Vector3,before_b:Vector3):
	if absf(a.pos.y-b.pos.y)>=Arena.BODY:return
	var offset:Vector3=a.pos-b.pos
	offset.y=0.
	if offset.length_squared()>=SPACING*SPACING:return
	var distance=offset.length()
	var normal=offset/distance if distance>TOLERANCE else Vector3.RIGHT
	if distance<=TOLERANCE:
		var old=before_a-before_b
		old.y=0.
		if old.length_squared()>TOLERANCE:normal=old.normalized()

	# Return each pilot's share of the inward motion. A stationary pilot
	# cannot be pushed along a corridor. Parallel movement stays free.
	var into_a=maxf(0.,normal.dot(before_a-a.pos))
	var into_b=maxf(0.,normal.dot(b.pos-before_b))
	var share=.5
	if a.downed!=b.downed:share=float(b.downed)
	elif before_a.y-before_b.y>=Arena.BODY:share=1.
	elif before_b.y-before_a.y>=Arena.BODY:share=0.
	elif before_b==b.pos and before_a!=a.pos:share=1.
	elif before_a==a.pos and before_b!=b.pos:share=0.
	elif into_a+into_b>TOLERANCE:share=into_a/(into_a+into_b)
	var separation=SPACING-distance+TOLERANCE
	a.pos=a.arena.move_pilot(a.pos,normal*(separation*share))
	b.pos=b.arena.move_pilot(b.pos,-normal*(separation*(1.-share)))
	# Cover and rails have priority. If a partner ran out of space,
	# spend the remainder on the free side, still clipped by the arena.
	for pilot in [a,b]:
		var remaining=SPACING-normal.dot(a.pos-b.pos)
		if remaining<=0.:break
		var amount=(remaining+TOLERANCE)*(1. if pilot==a else -1.)
		pilot.pos=pilot.arena.move_pilot(pilot.pos,normal*amount)
	# In a tight doorway the first normal may be blocked on both
	# sides. Back out along the corridor instead of remaining stacked.
	var horizontal:Vector3=a.pos-b.pos
	horizontal.y=0.
	if horizontal.length_squared()<SPACING*SPACING-TOLERANCE:
		var tangent=normal.cross(Vector3.UP)
		if (before_a-before_b).dot(tangent)<0.:tangent=-tangent
		var first=a if share>=.5 else b
		var second=b if first==a else a
		if first==b:tangent=-tangent
		for axis in [tangent,-tangent]:
			if sidestep(first,second,axis) or sidestep(second,first,-axis):break
	var closing=normal.dot(b.vel-a.vel)
	if closing>0.:
		a.vel+=normal*(closing*share)
		b.vel-=normal*(closing*(1.-share))

static func sidestep(pilot,other,axis:Vector3) -> bool:
	var relative:Vector3=pilot.pos-other.pos
	relative.y=0.
	var along=relative.dot(axis)
	var amount=sqrt(maxf(0.,along*along+SPACING*SPACING-relative.length_squared()))-along
	var moved=pilot.arena.move_pilot(pilot.pos,axis*(amount+TOLERANCE))
	var offset:Vector3=moved-other.pos
	offset.y=0.
	if offset.length_squared()<SPACING*SPACING-TOLERANCE:return false
	pilot.pos=moved
	return true

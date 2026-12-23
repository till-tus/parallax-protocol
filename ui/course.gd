extends RefCounted

# Highlight only real doors, and never route through an unvisited room. A
# final unsealed doorway may be inspected before the pilot enters it.
static func route(run,index:int) -> Array:
	if run.endless or index==run.at or index<0 or index>=run.cells.size():return []
	if not run.cell().cleared or not run.cells[index].seen:return []
	var from={run.at:-1}
	var pending=[run.at]
	var read=0
	while read<pending.size():
		var at=pending[read]
		read+=1
		for dest in run.cells[at].links.values():
			if from.has(dest):continue
			var chamber=run.cells[dest]
			if not chamber.seen:continue
			from[dest]=at
			if dest==index:
				var path=[index]
				var step=at
				while step>=0:
					path.push_front(step)
					step=from[step]
				return path
			if chamber.cleared:pending.append(dest)
	return []

extends SceneTree
const Sector=preload("res://game/sector.gd")
func _initialize():
	var fails=0
	var loops=0
	var shops=0
	var totals=0
	var plain=0
	var studies=0
	var shortest=INF
	var longest=0
	var entries={}
	for code in range(310000,311000):
		for level in 5:
			var map=Sector.new()
			var cells=map.generate(code,level,level)
			totals+=cells.size()
			var edges=0
			var distance=map.distances()
			var boss=map.spine
			shortest=minf(shortest,distance[boss])
			longest=maxi(longest,distance[boss])
			var bad=cells.size()!=map.count or cells[0].links.size()<2 or cells[0].kind!="combat" or cells[boss].kind!="boss" or distance[boss]<6+level/2 or cells[boss].links.size()!=1 or distance.min()==-1
			var supply=false
			var shape=""
			var budget=0
			for i in cells.size():
				var c=cells[i]
				if c.reward=="standard":plain+=1
				if i!=0 or level>0:
					if c.reward in ["charm","double"]:
						studies+=1
						budget+=2 if c.reward=="double" else 1
				shape+=str(c.pos)
				var at=c.pos
				if c.kind=="supply":supply=true
				if c.kind in Sector.SAFE and (i<=boss or c.links.size()!=1):bad=true
				for d in c.links:
					var b=cells[c.links[d]]
					if at+Sector.VECTORS[d]!=b.pos or b.links.get(Sector.REVERSE[d],-1)!=i:bad=true
					edges+=1
			entries[shape.hash()]=true
			if edges/2>cells.size()-1:loops+=1
			if supply:shops+=1
			if bad or (level==0 and not supply) or budget not in [1,2]:
				fails+=1
				if fails<=3:print("Failed ",code," sector ",level)
	if plain*2<=totals:fails+=1
	print("Standard rooms ",plain," / ",totals," and ",studies," finding rooms")
	print("5000 sectors, ",entries.size()," unique shapes, ",totals," chambers, ",loops," with loops, ",shops," with stores, boss path ",shortest," to ",longest,", failures ",fails)
	quit(1 if fails>0 else 0)

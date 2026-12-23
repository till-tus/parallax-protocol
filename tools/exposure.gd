extends SceneTree

# Full-frame comparison with low-rate pixel sampling on the original screen
# captures. Highlight percentage is all channels, not a single saturated LED.
func _init():
	var args=OS.get_cmdline_user_args()
	var pics=0
	var total=0.
	var bright=0.
	var dark=0.
	var sum_v=0.
	var sum_sd=0.
	for key in args:
		var file=key if key.ends_with(".png") else ".work/"+key+".png"
		var img=Image.load_from_file("res://"+file)
		if img==null:
			quit(1)
			return
		var white=0.
		var washed=0.
		var soot=0.
		var mean=0.
		var mean2=0.
		var hist=PackedInt32Array()
		hist.resize(256)
		var total_px=0
		for j in range(1,img.get_height(),4):
			for i in range(1,img.get_width(),4):
				var c=img.get_pixel(i,j)
				var v=c.get_luminance()
				var value=mini(mini(c.r8,c.g8),c.b8)
				if value>=249:white+=1.
				if value>=235:washed+=1.
				if v<.061:soot+=1.
				total_px+=1
				mean+=v
				mean2+=v*v
				hist[clampi(roundi(v*255.),0,255)]+=1
		white*=100./total_px
		washed*=100./total_px
		soot*=100./total_px
		mean/=total_px
		var sd=sqrt(mean2/total_px-mean*mean)
		var v=0
		var n=0
		var points=[]
		for level in [.01,.1,.5,.9,.99]:
			while n<total_px*level and v<=255:
				n+=hist[v]
				v+=1
			points.append(v-1)
		print("%-29s >248%6.2f%%  >234%6.2f%% black %4.1f%%   Y %.3f std %.3f   %s"%[key,white,washed,soot,mean,sd,str(points)])
		total+=white
		bright+=washed
		dark+=soot
		sum_v+=mean
		sum_sd+=sd
		pics+=1
	if pics:print("Sample %d   >248 %.3f%%   >234 %.3f%%   dark %.3f%%    Y %.3f   std %.3f"%[pics,total/pics,bright/pics,dark/pics,sum_v/pics,sum_sd/pics])
	quit(0)

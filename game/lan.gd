extends RefCounted

# A single reliable, ordered stream. Both peers consume the same quantized
# inputs at 60 Hz. No object deserialization, remote calls or profile data.
const C=preload("res://game/catalog.gd")
const PORT=42761
const MAGIC=0x50504301
const SIZE=36
const TICK=1./60.
const WINDOW=4
enum {IDLE, LISTENING, CONNECTING, HANDSHAKE, PLAYING}
enum {NONE, USE, TRAVEL, PICK, REPLACE, SKIP, CANCEL, ROLL, RESTOCK}
var version:String=ProjectSettings.get_setting("application/config/version","")
var state:=IDLE
var seat:=0
var listener:=TCPServer.new()
var peer:StreamPeerTCP
var error:=""
var crew:=[{},{}]
var addresses:=[]
var local:=[]
var remote:=[]
var sent:=0
var received:=0
var elapsed:=0.
var deadline:=0

static func lan_address(ip:String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):return false
	var parts=ip.split(".")
	if parts.size()!=4:return false
	var a=int(parts[0])
	var b=int(parts[1])
	return a in [10,127] or (a==192 and b==168) or (a==172 and b in range(16,32)) or (a==169 and b==254)

func start(config:Dictionary,ip:String=""):
	close()
	error=""
	seat=int(not ip.is_empty())
	crew[seat]=config
	sent=0
	received=0
	elapsed=0.
	if seat==0:
		addresses.clear()
		var link_local=[]
		for addr in IP.get_local_addresses():
			if not lan_address(addr) or addr.begins_with("127."):continue
			if addr.begins_with("169.254."):link_local.append(addr)
			else:addresses.append(addr)
		if addresses.is_empty():addresses=link_local
		if listener.listen(PORT,"0.0.0.0")!=OK:
			close("Port %d is busy. Close the other host and retry."%PORT)
			return
		state=LISTENING
	else:
		if not lan_address(ip):
			close("Enter the host’s local IPv4 address.")
			return
		peer=StreamPeerTCP.new()
		if peer.connect_to_host(ip,PORT)!=OK:
			close("Could not reach that address.")
			return
		state=CONNECTING
		deadline=Time.get_ticks_msec()+8000

func close(reason:String=""):
	error=reason
	if peer:peer.disconnect_from_host()
	peer=null
	if listener.is_listening():listener.stop()
	state=IDLE
	local.clear()
	remote.clear()

func hello() -> PackedByteArray:
	var packet=PackedByteArray()
	packet.resize(SIZE)
	var cfg=crew[seat]
	packet.encode_u32(0,MAGIC)
	packet.encode_u32(4,cfg.code)
	packet[8]=cfg.hero
	packet[9]=cfg.tier
	packet[10]=cfg.paint
	packet[11]=seat
	for i in C.RESEARCH.size():packet[12+i]=cfg.tech.get(C.RESEARCH[i].id,0)
	var release=version.to_utf8_buffer()
	if release.size() in range(1,16):
		packet[20]=release.size()
		for i in release.size():packet[21+i]=release[i]
	return packet

func read_hello(data:PackedByteArray) -> bool:
	if data.decode_u32(0)!=MAGIC or data[11]!=1-seat:return false
	if data[20] not in range(1,16) or data.slice(21,21+data[20])!=version.to_utf8_buffer():return false
	var code=data.decode_u32(4)
	if code<100000 or code>999999 or data[8]>=C.HEROES.size() or data[9]>=C.DIFFICULTIES.size() or data[10]>=C.PAINTS.size():return false
	var tech={}
	for i in C.RESEARCH.size():
		if data[12+i]>C.RESEARCH[i].cost.size():return false
		if data[12+i]>0:tech[C.RESEARCH[i].id]=data[12+i]
	crew[1-seat]={"code":code,"hero":data[8],"tier":data[9],"paint":data[10],"tech":tech}
	return true

func poll():
	if state==IDLE:return
	var now=Time.get_ticks_msec()
	if state==LISTENING:
		if not listener.is_connection_available():return
		peer=listener.take_connection()
		if not peer or not lan_address(peer.get_connected_host()):
			if peer:peer.disconnect_from_host()
			peer=null
			return
		listener.stop()
		state=CONNECTING
		deadline=now+8000
	peer.poll()
	if now>deadline:
		close("LAN timeout. Check the address and private network firewall.")
		return
	if peer.get_status()==StreamPeerTCP.STATUS_CONNECTING:return
	if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
		close("LAN connection closed." if state==PLAYING else "Connection failed. Check the host and address.")
		return
	if state==CONNECTING:
		peer.set_no_delay(true)
		if peer.put_data(hello())!=OK:
			close("Could not contact the other player.")
			return
		state=HANDSHAKE
	while peer.get_available_bytes()>=SIZE:
		var result=peer.get_data(SIZE)
		if result[0]!=OK:
			close("LAN read failed.")
			return
		deadline=now+20000
		var data:PackedByteArray=result[1]
		if state==HANDSHAKE:
			if not read_hello(data):
				close("Version mismatch. Both players need v%s."%version)
				return
			state=PLAYING
		else:
			var frame=decode(data)
			if remote.size()>=2*WINDOW or data.decode_u32(0)!=received or not frame.move.is_finite() or not frame.look.is_finite() or frame.move.length_squared()>1.01 or absf(frame.look.length_squared()-1.)>.01:
				close("Invalid LAN input.")
				return
			received+=1
			remote.append(frame)

func send(move:Vector2,look:Vector3,buttons:int,focus:bool,paused:bool,action:int,arg:int,room:int,digest:int):
	var data=PackedByteArray()
	data.resize(SIZE)
	data.encode_u32(0,sent)
	data.encode_float(4,move.x)
	data.encode_float(8,move.y)
	data.encode_float(12,look.x)
	data.encode_float(16,look.y)
	data.encode_float(20,look.z)
	data[24]=buttons
	data[25]=int(focus)+2*int(paused)
	data[26]=action
	data[27]=arg
	data.encode_u32(28,room)
	data.encode_u32(32,digest)
	if peer.put_data(data)!=OK:
		close("LAN write failed.")
		return
	local.append(decode(data))
	sent+=1

static func decode(data:PackedByteArray) -> Dictionary:
	return {"move":Vector2(data.decode_float(4),data.decode_float(8)),
		"look":Vector3(data.decode_float(12),data.decode_float(16),data.decode_float(20)),
		"buttons":data[24]&127,"focus":bool(data[25]&1),"paused":bool(data[25]&2),
		"action":data[26],"arg":data[27],"room":data.decode_u32(28),"digest":data.decode_u32(32)}

func take() -> Array:
	if local.is_empty() or remote.is_empty():return []
	var a=local.pop_front()
	var b=remote.pop_front()
	if a.digest!=b.digest:
		close("LAN simulation lost sync. Check both game versions.")
		return []
	return [a,b] if seat==0 else [b,a]

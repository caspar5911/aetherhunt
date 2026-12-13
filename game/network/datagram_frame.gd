extends RefCounted
## Versioned original JSON text. Bounds/UTF8 are checked before decoding bytes.
const MAGIC:="AHU1"
const MAX_INPUT:=1024
const MAX_SERVER:=32768

static func encode(message:Dictionary,max_json:int)->PackedByteArray:
	if max_json<1 or max_json>MAX_SERVER:return PackedByteArray()
	var text:=JSON.stringify(message)
	var bytes:=text.to_utf8_buffer()
	if bytes.size()>max_json:return PackedByteArray()
	var packet:=MAGIC.to_ascii_buffer()
	packet.append_array(bytes)
	return packet

static func _valid_utf8(bytes:PackedByteArray)->bool:
	var i:=0
	while i<bytes.size():
		var first:=int(bytes[i])
		if first<128:
			if first<32 or first==127:return false
			i+=1;continue
		var width:int
		var scalar:int
		var minimum:int
		if first>=0xc2 and first<=0xdf:width=2;scalar=first&31;minimum=0x80
		elif first>=0xe0 and first<=0xef:width=3;scalar=first&15;minimum=0x800
		elif first>=0xf0 and first<=0xf4:width=4;scalar=first&7;minimum=0x10000
		else:return false
		if i+width>bytes.size():return false
		for offset in range(1,width):
			var byte:=int(bytes[i+offset])
			if byte<0x80 or byte>0xbf:return false
			scalar=(scalar<<6)|(byte&63)
		if scalar<minimum or scalar>0x10ffff or (scalar>=0xd800 and scalar<=0xdfff):return false
		i+=width
	return true

static func decode(packet:PackedByteArray,max_json:int)->Dictionary:
	var invalid:={ok=false,reason="invalid_frame"}
	if max_json<1 or max_json>MAX_SERVER or packet.size()<=4 or packet.size()>max_json+4:return invalid
	if packet.slice(0,4)!=MAGIC.to_ascii_buffer():return invalid
	var bytes:=packet.slice(4)
	# Godot emits real UTF8 for localized text. Validate scalar sequences before
	# its permissive decoder, preserving original bytes and exact decimal text.
	if not _valid_utf8(bytes):return invalid
	var text:=bytes.get_string_from_utf8()
	var parsed:=JSON.new()
	if parsed.parse(text)!=OK or not parsed.data is Dictionary:return invalid
	return {ok=true,text=text,message=parsed.data}

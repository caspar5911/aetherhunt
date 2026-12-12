extends RefCounted
## Opaque, pasteable short-lived invite. Never persisted or logged by the client.
const PREFIX:="aetherhunt://party/"

static func datagram_address(value:String)->Dictionary:
	if not value.begins_with("dtls://") or value.length()>512:return {}
	var authority:=value.trim_prefix("dtls://")
	if authority.count(":")!=1:return {}
	var host:=authority.get_slice(":",0)
	var port:=authority.get_slice(":",1)
	if not preload("res://network/dtls_link.gd").valid_host(host) or not port.is_valid_int() or int(port)<1 or int(port)>65535:return {}
	return {host=host,port=int(port)}

static func _endpoint(value:Variant)->bool:
	if not value is String or value.length()>512:return false
	if value.begins_with("dtls://"):return not datagram_address(value).is_empty()
	var secure:bool=value.begins_with("wss://")
	if not secure and not value.begins_with("ws://"):return false
	for character in value:
		if character.unicode_at(0)<33 or character.unicode_at(0)>126:return false
	var address:String=value.substr(6 if secure else 5)
	var authority:=address.get_slice("/",0)
	if authority.is_empty() or authority.contains("@") or value.contains("#") or authority.count(":")>1:return false
	var host:=authority.get_slice(":",0)
	for character in host:
		if not character.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789.-":return false
	if host.is_empty():return false
	if authority.contains(":"):
		var port:=authority.get_slice(":",1)
		if not port.is_valid_int() or int(port)<1 or int(port)>65535:return false
	return secure or host in ["127.0.0.1","localhost"]

static func _ticket(value:Variant)->bool:
	if not value is String or value.is_empty() or value.length()>160:return false
	for character in value:
		if not character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":return false
	return true

static func create(endpoint:String,ticket:String)->String:
	if not _endpoint(endpoint) or not _ticket(ticket):return ""
	return PREFIX+Marshalls.utf8_to_base64(JSON.stringify({v=1,endpoint=endpoint,ticket=ticket}))

static func parse(value:String)->Dictionary:
	var failed:={ok=false,reason="invalid_invite"}
	if value.length()>2048 or not value.begins_with(PREFIX):return failed
	var encoded:=value.trim_prefix(PREFIX)
	if encoded.is_empty() or encoded.length()%4!=0:return failed
	var padding:=false;var padding_count:=0
	for character in encoded:
		if character=="=":padding=true;padding_count+=1
		elif padding or not character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+/":return failed
	if padding_count>2:return failed
	var bytes:=Marshalls.base64_to_raw(encoded)
	for byte in bytes:
		if byte<32 or byte>126:return failed # Invites contain ASCII JSON; never decode malformed UTF-8.
	var json:=JSON.new()
	if json.parse(bytes.get_string_from_ascii())!=OK:return failed
	var data:Variant=json.data
	if not data is Dictionary or not preload("res://network/protocol.gd").keys_exact(data,["v","endpoint","ticket"]) or data.v!=1 or not _endpoint(data.endpoint) or not _ticket(data.ticket):return failed
	return {ok=true,endpoint=data.endpoint,ticket=data.ticket}

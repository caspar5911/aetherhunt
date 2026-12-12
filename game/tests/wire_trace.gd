extends RefCounted
## Shared serialization for validated packet diagnostics.
static func encode(message:Dictionary)->String:
	return JSON.stringify(message,"",true,true)

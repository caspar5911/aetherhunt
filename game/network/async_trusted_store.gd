extends RefCounted
## The trusted progression service without blocking the authority's tick (dedicated authority only).
## One worker thread owns a synchronous TrustedProgressionStore and serves requests one at a time, in order.
## request() never waits: it returns a finished result waiting for exactly this (holder, method, args) and forgets it,
## or answers trusted_service_pending and queues the request (once). Callers retry the identical request, which they
## already do: the head of a HuntProgression queue, or a join that answered progression_busy. So nothing is sent
## twice unless the service gave no reply, and a single-use ticket is redeemed once.
const Rules := preload("res://simulation/progression_rules.gd")
const DEADLINE_MS := 1500 # (a lost reply costs this plus the 2 s backoff; it never blocks the tick)
const RESULT_TTL_MS := 30000
const PENDING := "trusted_service_pending"
## Join-time requests (ticket redemption, profile load, the begin save) wait this long for a healthy service to
## answer within the same call, so a join needs no extra client round trips. A join makes at most three, so it
## blocks the tick for at most 45 ms; combat saves never wait.
const JOIN_WAIT_MS := 15
var _sync: RefCounted
var _mutex := Mutex.new()
var _semaphore := Semaphore.new()
var _thread: Thread
var _queue: Array = [] # [{key, method, args}], oldest first
var _running := ""
var _results := {} # key -> {result, at}
var _stopping := false
var port: int:
	get: return int(_sync.get("port")) if _sync.get("port")!=null else 0
var token: String:
	get: return String(_sync.get("token")) if _sync.get("token")!=null else ""

func _init(store: RefCounted = null) -> void:
	_sync = store if store != null else preload("res://network/trusted_progression_store.gd").new()
	if _sync.get("deadline_ms") != null: _sync.deadline_ms = DEADLINE_MS

func is_asynchronous() -> bool: return true

func request(method: String, args: Dictionary, holder: String = "") -> Dictionary:
	var key := holder + "|" + method + "|" + JSON.stringify(args, "", true, true)
	_mutex.lock()
	var now := Time.get_ticks_msec()
	for old in _results.keys():
		if now - int(_results[old].at) > RESULT_TTL_MS: _results.erase(old)
	if _results.has(key):
		var done: Dictionary = _results[key].result
		_results.erase(key)
		_mutex.unlock()
		return done
	var known := _running == key or _queue.any(func(job): return job.key == key)
	if not known and not _stopping:
		_queue.append({key = key, method = method, args = args.duplicate(true)})
		if _thread == null:
			_thread = Thread.new()
			_thread.start(_work)
		_semaphore.post()
	_mutex.unlock()
	var at_join: bool = method in ["redeem", "profile"] or (method == "commit" and String(args.get("type", "")) == "begin")
	if at_join:
		var until := Time.get_ticks_msec() + JOIN_WAIT_MS
		while Time.get_ticks_msec() < until:
			OS.delay_usec(250)
			_mutex.lock()
			if _results.has(key):
				var answer: Dictionary = _results[key].result
				_results.erase(key)
				_mutex.unlock()
				return answer
			_mutex.unlock()
	return Rules.fail(PENDING)

func load_owner(owner: String) -> Dictionary:
	var result := request("profile", {"owner": owner})
	if result.ok and result.profile == null: result.profile = Rules.fresh(owner)
	return result

func transact(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
	var result := Rules.apply(p, op, type, payload)
	if not result.ok: return result
	var committed := request("commit", {"owner": p.owner, "op": op, "type": type, "payload": payload, "expected": int(p.revision), "profile": result.profile, "receipt": result.receipt})
	if not committed.ok: return committed
	# A lost acknowledgment may have committed; exact retry returns the original receipt.
	if Rules.canonical(committed.receipt) != Rules.canonical(result.receipt): return Rules.fail("receipt_mismatch")
	return result

## Requests queued or running (for tests and operator logs).
func backlog() -> int:
	_mutex.lock()
	var count := _queue.size() + (1 if _running != "" else 0)
	_mutex.unlock()
	return count

## Finishes the request in flight (up to DEADLINE_MS) and stops the worker. Queued requests are dropped: their
## callers retry them, so nothing is lost but time.
func stop() -> void:
	_mutex.lock()
	_stopping = true
	_queue.clear()
	_mutex.unlock()
	if _thread != null:
		_semaphore.post()
		_thread.wait_to_finish()
		_thread = null

func _work() -> void:
	while true:
		_semaphore.wait()
		_mutex.lock()
		if _stopping:
			_mutex.unlock()
			return
		if _queue.is_empty():
			_mutex.unlock()
			continue
		var job: Dictionary = _queue.pop_front()
		_running = job.key
		_mutex.unlock()
		var result: Dictionary = _sync.request(job.method, job.args)
		_mutex.lock()
		_running = ""
		_results[job.key] = {result = result, at = Time.get_ticks_msec()}
		_mutex.unlock()

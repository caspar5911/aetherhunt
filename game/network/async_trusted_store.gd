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
## A join-time request (ticket redemption, profile load, the begin save) waits up to this long, on the call that first
## queues it, for a healthy service to answer, so a join needs no extra client round trips. All such waits in one
## engine frame share this budget, so a frame is never held longer; re-polls of a pending request and combat saves
## never wait.
const JOIN_WAIT_MS := 15
## Requests queued at once, at most; past it a new request is answered pending without queueing (the caller retries).
const MAX_QUEUE := 64
## A profile answer nobody collects goes stale quickly (the profile may change elsewhere); others are kept for exact
## retries of single-use or once-only operations.
const PROFILE_TTL_MS := 3000
var _queued := {} # keys in _queue
var _wait_frame := -1
var _waited_usec := 0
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
		if now - int(_results[old].at) > int(_results[old].ttl): _results.erase(old)
	if _results.has(key):
		var done: Dictionary = _results[key].result
		_results.erase(key)
		_mutex.unlock()
		return done
	var queued_now := false
	if _running != key and not _queued.has(key) and not _stopping and _queue.size() < MAX_QUEUE:
		_queue.append({key = key, method = method, args = args.duplicate(true)})
		_queued[key] = true
		queued_now = true
		if _thread == null:
			_thread = Thread.new()
			_thread.start(_work)
		_semaphore.post()
	_mutex.unlock()
	var at_join: bool = method in ["redeem", "profile"] or (method == "commit" and String(args.get("type", "")) == "begin")
	if at_join and queued_now:
		var frame := Engine.get_process_frames()
		if frame != _wait_frame:
			_wait_frame = frame
			_waited_usec = 0
		var started := Time.get_ticks_usec()
		var until := started + maxi(0, JOIN_WAIT_MS * 1000 - _waited_usec)
		while Time.get_ticks_usec() < until:
			OS.delay_usec(250)
			_mutex.lock()
			if _results.has(key):
				var answer: Dictionary = _results[key].result
				_results.erase(key)
				_mutex.unlock()
				_waited_usec += Time.get_ticks_usec() - started
				return answer
			_mutex.unlock()
		_waited_usec += Time.get_ticks_usec() - started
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
	_queued.clear()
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
		_queued.erase(job.key)
		_running = job.key
		_mutex.unlock()
		var result: Dictionary = _sync.request(job.method, job.args)
		_mutex.lock()
		_running = ""
		_results[job.key] = {result = result, at = Time.get_ticks_msec(), ttl = PROFILE_TTL_MS if job.method == "profile" else RESULT_TTL_MS}
		_mutex.unlock()

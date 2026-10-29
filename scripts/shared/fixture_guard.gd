class_name FixtureGuard
extends RefCounted
## PM ruling #35: proof fixture flags are client/test only. A live (server) process must refuse to start with any.
const FIXTURE_ONLY := ["fixture-picks", "pick", "pick-tick", "place", "place-near", "set-hp", "tree-hp", "autoplay", "autoplay-obstacles", "cam", "fixture-layout", "match-seed", "shot-range", "autocast", "d-pick", "spell-demo"]

## Returns the fixture flags present in args (empty = clean).
static func found(args: Dictionary) -> Array:
	return FIXTURE_ONLY.filter(func(k): return args.has(k))

## Live servers: true = refuse (logs why).
static func reject_live(args: Dictionary) -> bool:
	var f := found(args)
	if f.is_empty(): return false
	push_error("[server] REJECTED fixture-only flags on a live server: %s" % str(f))
	return true

## QA 939394e: the exported release client must not honour any fixture / proof flag either. Everything below is
## stripped from the args of a non-debug build (OS.is_debug_build() == false) with a logged line; only plain play
## options (players, quit-after-ticks) survive. Debug/editor runs keep them for the proof tools.
const CLIENT_PROOF := ["screenshot", "shot-tick", "shot-select-tick", "shot-global-tick", "shot-range", "quit-after-shot",
	"quit-after-round-end", "log-edge", "log-ring", "log-arrows", "grayscale", "select-seed", "dummy-seed", "no-dummy"]

static func release_strip(args: Dictionary, debug_build: bool) -> Array:
	if debug_build: return []
	var removed := []
	for k in args.keys():
		if FIXTURE_ONLY.has(k) or CLIENT_PROOF.has(k): removed.append(k)
	for k in removed: args.erase(k)
	if not removed.is_empty(): printerr("[release] REFUSED fixture/proof flags in a release build (ignored, no effect): %s" % str(removed))
	return removed

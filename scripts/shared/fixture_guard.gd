class_name FixtureGuard
extends RefCounted
## PM ruling #35: proof fixture flags are client/test only. A live (server) process must refuse to start with any.
const FIXTURE_ONLY := ["fixture-picks", "pick", "pick-tick", "place", "place-near", "set-hp", "tree-hp", "autoplay", "autoplay-obstacles", "cam", "fixture-layout", "match-seed", "shot-range"]

## Returns the fixture flags present in args (empty = clean).
static func found(args: Dictionary) -> Array:
	return FIXTURE_ONLY.filter(func(k): return args.has(k))

## Live servers: true = refuse (logs why).
static func reject_live(args: Dictionary) -> bool:
	var f := found(args)
	if f.is_empty(): return false
	push_error("[server] REJECTED fixture-only flags on a live server: %s" % str(f))
	return true

for c in guest-stub smmu-shim; do
  echo "== $c"
  json="${RUNNER_TEMP:-/tmp}/geiger-$c.json"
  err="${RUNNER_TEMP:-/tmp}/geiger-$c.err"
  rc=0
  cargo geiger --manifest-path "$PWD/crates/$c/Cargo.toml" --output-format Json \
    >"$json" 2>"$err" || rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "cargo geiger exited $rc for $c; validating emitted JSON"
    tail -5 "$err" || true
  fi
  python3 - "$json" <<'PY'
import json
import sys

def walk(o):
    if isinstance(o, dict):
        if "forbids_unsafe" in o:
            yield o["forbids_unsafe"]
        for v in o.values():
            yield from walk(v)
    elif isinstance(o, list):
        for v in o:
            yield from walk(v)

with open(sys.argv[1], encoding="utf-8") as stream:
    vals = list(walk(json.load(stream)))
assert vals and all(v is True for v in vals), vals
PY
done


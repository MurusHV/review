cargo geiger --manifest-path "$PWD/crates/guest-stub/Cargo.toml" --output-format Json \
  | python3 -c 'import json,sys
def walk(o):
    if isinstance(o, dict):
        if "forbids_unsafe" in o:
            yield o["forbids_unsafe"]
        for v in o.values():
            yield from walk(v)
    elif isinstance(o, list):
        for v in o:
            yield from walk(v)
vals = list(walk(json.load(sys.stdin)))
assert vals and all(v is True for v in vals), vals'


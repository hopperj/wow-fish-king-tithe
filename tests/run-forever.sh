#!/bin/sh
# wowlua init reorganizes the source files. Run it on a temporary copy only.
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R GuildTithe "$stage/GuildTithe"
mkdir "$stage/GuildTithe/tests"
cp tests/forever.test.wowlua "$stage/GuildTithe/tests/"
cd "$stage/GuildTithe"
wowlua init --offline --from-toc GuildTithe.toc
python3 - <<'PY'
import json
from pathlib import Path

path = Path("wowlua.json")
config = json.loads(path.read_text())
config["test"] = {"blizzard-ui": True}
path.write_text(json.dumps(config))
PY
wowlua test --offline --flavor camelot

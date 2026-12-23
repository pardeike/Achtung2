#!/usr/bin/env bash
# Runs the tests, builds the project in Source/ and its BridgeTools companion, and
# checks the frozen payload. The default configuration is Release.
# With RIMWORLD_MOD_DIR set, the deploy guard also installs both and writes the ZIP.
# Prints "ok", or the failed step and the log path.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export PYTHONDONTWRITEBYTECODE=1
project="$(ls Source/*.csproj)"
mkdir -p .builds
log="$root/.builds/build.log"
exec 3>&1
exec >"$log" 2>&1
step="arguments"
child=""
finish() {
	local status=$?
	if ((status == 0)); then
		printf 'ok\n' >&3
	else
		printf 'Failed: %s (exit %s). Log: %s\n' "$step" "$status" "$log" >&3
		tail -25 "$log" >&3
	fi
}
cancel() {
	if [[ -n "$child" ]]; then
		kill -TERM "$child" 2>/dev/null || true
		wait "$child" 2>/dev/null || true
	fi
	exit "$1"
}
run() {
	step="$1"
	shift
	"$@" &
	child=$!
	wait "$child"
	child=""
}
trap finish EXIT
trap 'cancel 130' INT
trap 'cancel 143' TERM

args=()
configuration=(-c Release)
companion="artifacts/BridgeTools/Achtung/Achtung.BridgeTools.dll"
for arg in "$@"; do
	case "$(printf '%s' "$arg" | tr '[:upper:]' '[:lower:]')" in
		*rimworld_mod_dir*)
			printf 'Set RIMWORLD_MOD_DIR in the environment, not as an MSBuild argument.\n'
			exit 2
			;;
		*buildbridgetools=false*) companion="" ;;
		-c | -c[:=]* | --configuration* | *configuration=*) configuration=() ;;
	esac
	args+=("$arg")
done
mods="${RIMWORLD_MOD_DIR:-}"

run "frozen payload" shasum -a 256 -c scripts/frozen-payload.sha256
if [[ -n "$mods" ]]; then
	run "deployment preflight" scripts/rimworld-deploy-guard.sh check-stopped "$mods"
fi
run "script tests" python3 -m unittest discover -s Tests -p 'test_*.py'
run "construction order tests" dotnet run --project Tests/ConstructionOrder/ConstructionOrder.Tests.csproj --verbosity quiet
run "build${mods:+ and deploy}" dotnet build Source/Achtung.csproj --nologo -v:q -clp:ErrorsOnly ${configuration[@]+"${configuration[@]}"} ${args[@]+"${args[@]}"}
run "frozen payload after the build" shasum -a 256 -c scripts/frozen-payload.sha256
[[ -z "$companion" ]] || run "companion" test -f "$companion"
if [[ -n "$mods" ]]; then
	step="deployed files and ZIP"
	python3 - "$mods" Achtung "$companion" <<'PY'
from pathlib import Path
from zipfile import ZipFile
import sys

root, mod, companion = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
installed = root / mod
pairs = [(Path(name), installed / name) for name in (f'1.6/Assemblies/{mod}.dll', f'1.7/Assemblies/{mod}.dll')]
if companion:
    # The game reads companions beside the selected Mods path, which can be a symlink.
    pairs.append((Path(companion), root.parent / 'BridgeTools' / mod / Path(companion).name))
for built, deployed in pairs:
    if built.read_bytes() != deployed.read_bytes():
        raise SystemExit(f'Deployed file differs: {deployed}')
files = {str(path.relative_to(installed)): path.read_bytes() for path in installed.rglob('*') if path.is_file()}
with ZipFile(root / f'{mod}.zip') as archive:
    members = {name: archive.read(name) for name in archive.namelist() if not name.endswith('/')}
if files != members:
    raise SystemExit('ZIP does not match deployed files.')
PY
fi

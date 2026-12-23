# Scripts

## build-quiet.sh

Run `env -u RIMWORLD_MOD_DIR ./scripts/build-quiet.sh` for the local Release
build. It runs the tests in `Tests/`, builds Achtung for RimWorld 1.7, and checks
that the published 1.6 DLL in `frozen-payload.sha256` remains unchanged. Set
`RIMWORLD_MOD_DIR="/absolute/path/to/RimWorld/Mods"` to also deploy and create the
ZIP. The command prints `ok`, or the failed step and the log path. Full output goes
to `.builds/build.log`.

The build also builds and deploys the matching RimBridge companion. It uses
the published `RimBridgeServer.Sdk` 2.0.0 package from NuGet.org. No local SDK
package is required.
Pass `-p:BuildBridgeTools=false` to omit the companion when packaging a release.

`RIMWORLD_MOD_DIR` comes only from the environment. The script rejects it as an
MSBuild argument. It refuses to deploy while a RimWorld started from
the target installation is running. A game started from another installation,
such as an APFS clone, does not block. Stop the affected game before deployment
and restart it afterwards.

## rimworld-deploy-guard.sh

Validates the Mods root, rejects the 1.6 app path and the known UserData alias that would separate a
mod from its sibling BridgeTools directory, and serializes the destructive copy
and zip targets across repository clones and worktrees. The process check is
repeated while holding that lock, immediately before the destructive targets.
The guard is called by the project and is not normally invoked by hand.

The paired destinations are:

- `Mods/Achtung`
- the physical Mods root's sibling `BridgeTools/Achtung`

Both paths must come from the same `RIMWORLD_MOD_DIR` value.

## check-settings-layout-release-gate.py

Enforces the conditional localization gate used by the GitHub release workflow.
It compares the intended release with the previous semantic release tag. It
skips when no keyed language wording changed and otherwise requires the current
`TestEvidence/SettingsLayout.json` digest and all 12 live RimWorld language
results to pass before a release tag can be created.

It does not reproduce RimWorld layout calculations. Those are owned by the
companion-only `achtung/audit_settings_layout` Bridge tool; this script handles
only Git history, evidence freshness, and release gating.

Run it without arguments against the working tree. Use
`--print-input-digest` when recording fresh evidence, or `--target-ref REF` for
a committed release target such as GitHub Actions' `GITHUB_SHA`.

# Project workflow

- Run `env -u RIMWORLD_MOD_DIR ./scripts/build-quiet.sh` for the local Release build and all checks. It never deploys.
- Set `RIMWORLD_MOD_DIR` to the RimWorld 1.7 `Mods` directory to also deploy and create the ZIP. A running game from that installation stops the deployment.
- The command prints `ok`, or the failed step and the log path.
- `.steam-mods.json` repeats the mod version, the package versions and the image sizes for `modctl validate` in steam-mods. Update it when they change.
- Read `scripts/README.md` for the published companion SDK and deployment rules.
- Preserve the published `1.6/Assemblies/Achtung.dll`. Build current code into `1.7/`.
- Keep released shared resources unchanged. Put 1.7 resource changes under `1.7/`.
- Deployment preserves existing older-version DLLs and shared resources. A mismatched frozen payload stops deployment.

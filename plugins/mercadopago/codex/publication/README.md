# OpenAI plugin directory candidate

The [Mercado Pago 1.0.2 candidate ZIP](https://github.com/mercadopago/mercadopago-plugins-marketplace/releases/download/codex-v1.0.2-candidate/mercadopago-codex-1.0.2-candidate.zip)
contains the plugin manifest at the root, five skills, local integration
validators, and the OAuth configuration for the Mercado Pago MCP server.
The ZIP is a submission artifact. Review and publication happen in the
OpenAI developer portal.

## Build and verify

Run these commands from the repository root with Python 3 and Git available.

```sh
python3 plugins/mercadopago/codex/publication/build.py
python3 plugins/mercadopago/codex/publication/build.py --check
```

Both commands print the SHA-256 of the ZIP. The check rebuilds it in memory
and compares every byte with the file in this directory. The archive uses
sorted entries, fixed timestamps and permissions, and uncompressed storage so
its checksum is independent of the machine's compression library.

To verify a downloaded release, check out its tag, place the downloaded ZIP
in this directory, and run `build.py --check` before generating a local ZIP.

The repository gate builds the ZIP in memory and runs the Node test suites against a clean extraction
of that build. To run that check on its own, pass `--test` to the build command.

## Updating the candidate

1. Edit shared product guides and validators in the parent Codex plugin.
   `files.txt` lists the paths included in the archive. The build also reads
   the license, notice, and logo from the repository.
2. Edit the directory manifest, OAuth metadata, or directory-specific skills
   in `overrides/`. For shared instructions with directory-specific sections,
   update the unified diff in `directory.patch`. The build applies it to a
   temporary copy of the sources and fails if its context has changed.
3. For a new candidate, align both manifest versions, update the release
   download link above, and run `sh scripts/validate_repository.sh`.
   Submit the source changes through a pull request.
4. From the merged commit, build and check the ZIP using the commands above.
   Create a GitHub prerelease tagged `codex-v<version>-candidate` at that
   commit, attach the generated ZIP, and include its SHA-256 in the release
   notes. Use the attached ZIP for the directory submission.

The directory distribution sends developers to their Mercado Pago Dashboard
for credential and test-account setup. The repository installation has its
own MCP configuration and optional hooks. The local build verifies packaging.
Use the portal with a demo account to test OAuth, tool permissions, and the
review cases before submitting.

[OpenAI plugin submission guide](https://developers.openai.com/plugins/deploy/submission)

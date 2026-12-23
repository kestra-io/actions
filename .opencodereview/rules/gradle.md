# Gradle: build files and dependencies

Build logic runs on every developer machine and in CI, and a dependency runs in the worker JVM: a change here is where a supply-chain attack lands.
- A new dependency with no reason in the pull request, or one the linked issue does not need. Report the coordinates.
- A version range (`+`, `latest`, `[1.0,)`) instead of a pinned version. A new or changed repository or plugin repository, or a repository over plain `http`.
- Changed build logic that downloads or runs something: `exec`, `Exec` tasks, `curl`, `wget`, a script fetched at build time, a plugin applied from a new source, a disabled checksum or signature verification.
- A change of the platform version (for example `kestraVersion`) or of a core dependency that the pull request does not explain. A bump needed for a newer API that the change uses is expected.
- A credential, token or internal URL in `gradle.properties` or a build script.
- A dependency version split between two places (a catalog and a hard-coded string) that now disagree.

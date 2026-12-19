# Building CvGameCore_Expansion2.dll

For the Linux/Wine route and its prerequisites, see
[building-the-dll-linux.md](building-the-dll-linux.md).

Everything below marked "verified" was read out of this repo's own project files.
Anything marked "confirm" depends on your Windows machine, which the Cowork
session cannot see, so check it locally.

## Why this matters

The DLL cannot be compiled from a Cowork session (no MSVC, and the shell runs in
a Linux VM). Every C++ change sits inert until someone builds it here. Worse, a
plain compile error can sit in HEAD unnoticed -- `nVersion` in `CvPlayer::Read`
did exactly that. `tests/lint_cpp.py` is a stand-in; an actual build is the real gate.
GitLab CI builds the DLL when you run the pipeline on `snowve-dev` and it finds the DLL older
than its source (see "CI pipeline" below), so a compile error shows up as a failed pipeline.

## What the project needs (verified)

`CvGameCoreDLL_Expansion2.vcxproj` and friends reference six dependency trees
through `$(SolutionDir)`. They are committed inside `CvGameCoreDLL_Expansion2/`, which is
`$(SolutionDir)` when the `.vcproj` is built on its own (no `.sln`):

    CvWorldBuilderMap\      CvGameCoreDLLUtil\    CvLocalization\
    CvGameDatabase\         FirePlace\            ThirdPartyLibs\Lua51\

Each supplies headers (`\include\`) and a prebuilt Win32 import library
(`\lib\`): `CvWorldBuilderMapWin32.lib`, `CvGameCoreDLLUtilWin32.lib`,
`CvLocalizationWin32.lib`, `CvGameDatabaseWin32.lib`, `FireWorksWin32.lib`,
`FLuaWin32.lib`, `lua51_Win32.lib`, plus `winmm.lib`.

They ship with the **Sid Meier's Civilization V SDK** (Steam -> Library -> Tools ->
"Sid Meier's Civilization V SDK", under `CvGameCoreSource`). The committed copies came from
Lekmod (`EnormousApplePie/Lekmod` at 201df6c5, `LEKMOD_DLL/CvGameCoreDLL_Expansion2/`, where they
sit in the same place and its CI builds against them), because the Steam SDK could not be read
from the session that added them. They are not byte-identical to Vox Populi's copies
(`LoneGazebo/Community-Patch-DLL`): several headers and `CvLocalizationWin32.lib` differ. Both
mods ship DLLs built against their own copy. If a build ever fails inside one of these
headers, diff it against the Steam SDK's `CvGameCoreSource` first.

Other verified settings:

| Setting | Value |
|---|---|
| Configuration to build | `Mod\|Win32` (32-bit; there is no x64 config) |
| Output name | `CvGameCore_Expansion2.dll` |
| Output dir | `$(SolutionDir)\BuildOutput\...\` |
| Exports | `DllGetGameContext` only, via `CvGameCoreDLL.def` |
| Character set | MultiByte |
| Mod-config defines | `FXS_IS_DLL;WIN32;NDEBUG;_WINDOWS;_USRDLL;CVGAMECOREDLL_EXPORTS;FINAL_RELEASE` |

## Which toolset (verified, and this is the decision)

Four project files exist, and they do **not** agree:

| File | PlatformToolset | Needs |
|---|---|---|
| `CvGameCoreDLL_Expansion2.vcproj` | VS2008 native (`Version="9,00"`) | Visual Studio 2008 |
| `CvGameCoreDLL_Expansion2.vcxproj` | **v120** | Visual Studio 2013 |
| `...vs2010.vcxproj` | v90 | VS2010 shell + VS2008 compiler |
| `...vs2012.vcxproj` | v90 | VS2012 shell + VS2008 compiler |
| `...vs2013.vcxproj` | v90 | VS2013 shell + VS2008 compiler |

`v90` is the VC++ 2008 compiler. The `vs20xx` variants only change which IDE
hosts the build -- they still compile with VC9, which must be installed. The
plain `.vcxproj` is the retargeted one: v120, i.e. it builds with VS2013's own
compiler and needs no VS2008 at all. (Its `OutDir` still says `VS2008_`; that is
a copy-paste leftover, harmless.)

Use the native `.vcproj` with VC9 (VS2008 SP1, Express is enough). That is what the
shipped DLL is (PE linker 9.0, imports MSVCR90/MSVCP90, embedded VC90 CRT manifest), what
the CI builds, and what Lekmod builds: its `vs2012` project is also `v90`, so "compiles in
2012" there means the 2012 IDE driving the 2008 compiler. The v120 `.vcxproj` here has never
been shown to produce a working DLL.

## Steps

Usually unnecessary now: the CI pipeline below builds and commits the DLL. By hand:

1. Install Visual C++ 2008 with SP1 (Express is enough: the CI installs the Express SP1 ISO
   from the Internet Archive, see `VS2008_ISO_URL` in `ci/dll-build.yml`).
2. Build the `.vcproj` on its own, so `$(SolutionDir)` is `CvGameCoreDLL_Expansion2\` and the
   committed SDK folders resolve: open it in VS2008, or from a VS2008 command prompt run
   `vcbuild /rebuild CvGameCoreDLL_Expansion2.vcproj "Mod|Win32"` (the CI's command). A
   machine that kept its own SDK copies inside `CvGameCoreDLL_Expansion2\` must move them
   aside before pulling, or git refuses to overwrite the untracked files.
3. The output is in `CvGameCoreDLL_Expansion2\BuildOutput\VS2008_ModWin32\`.
4. Copy `BuildOutput\...\CvGameCore_Expansion2.dll` over the copy in this repo's
   root, replacing it. Keep the old one until the new build is known good.
5. Launch and check a variant actually behaves (Secret Societies is pure Lua and
   proves nothing here -- use e.g. Expansionism, whose Settler/Worker costs are
   easy to eyeball).

## Released DLLs: upload the PDB to Sentry

Skip this and native crashes are unreadable. Verified on the first three real crashes: Microsoft's
symbol server resolved the system frames (`CD3DHal::SetViewportI`, `BaseThreadInitThunk`) while every
frame that might name this DLL came back `<unknown>` -- and with no FPO/unwind data the crashed thread
walked to *zero* frames, so Sentry displayed an unrelated thread instead. The issue titles were named
after whatever thread it could walk, not the actual fault.

    sentry-cli debug-files upload --org snowve --project snowve CvGameCore_Expansion2.pdb

- CI does this for every release: the `upload-pdb` job runs on pushes to `snowve` and uploads the
  DLL released there and its PDB (see "CI pipeline"). DLLs built on `snowve-dev` are not uploaded, so a
  crash from a dev build comes back `<unknown>` unless you upload that build's PDB by hand.

- `sentry-cli` is a single binary from its GitHub releases -- no build step. It needs an auth token
  (`sentry-cli login`, or `SENTRY_AUTH_TOKEN`); that token is a *write* credential, unlike the DSN in
  `CvSentry.cpp`, so keep it out of the repo.
- Upload the PDB produced by **that same build**. Sentry matches on debug ID, so a PDB from a different
  build silently fails to match and you get `<unknown>` again with no error to explain it.
- The repo-root `CvGameCore_Expansion2.pdb` is the one that pairs with the shipped
  `CvGameCore_Expansion2.dll`; keep them replaced together (step 5 above).
- The Sentry release is `SNOWVE_VERSION` in `Override/GlobalDefines.xml`: bump it per release, no rebuild
  needed. Rebuilds are told apart with no manual step by the `dll_build` tag (the DLL's link time).
  `CIV5_XP2_DLL_VERSION` is only the fallback for events sent before the database loads.
- You cannot symbolicate `CivilizationV.exe` frames: those are Firaxis's and no PDB exists. Expect the
  stack to run `<unknown>` through EXE frames even once this DLL resolves.

See `docs/sentry-monitoring.md` for what the DLL actually reports and why.

## CI pipeline (`.gitlab-ci.yml`, `ci/dll-build.yml`)

The DLL build is manual: a push only runs the `checks` job (when it touches C++, Lua, XML, `tests/` or the CI
config). Build > Pipelines > Run pipeline on `snowve-dev`
in the GitLab UI checks whether any commit has changed `CvGameCoreDLL_Expansion2/` since the DLL
was last rebuilt, and if so rebuilds the DLL and PDB on GitLab's hosted runners. If they differ
from the ones on the branch, it commits both back to `snowve-dev` as `recompile dll`, authored as
whoever ran the pipeline, with the pipeline and source commit in the body. Its symbols go to
Sentry only once it ships, from a push to `snowve` (upload-pdb below). Set `FORCE_DLL_BUILD` to `1` in the Run pipeline form to rebuild even when the
DLL is current. There is no runner to host.

It can also be started through the API, e.g. `glab ci run -b snowve-dev` (add
`--variables FORCE_DLL_BUILD:1` to force a rebuild): the rules accept pipeline source `web` or `api`.
The token needs permission to create pipelines (`api` scope).

The check is on the branch, not on what one push touched, so one run picks up every DLL change
pushed since the last build (including after a failed build), and a DLL hand-built and
committed with its source (or after it) counts as current.

- **dll-stale** (hosted Linux, `alpine`, seconds; every run on `snowve-dev`). Runs
  `scripts/dll-stale.sh`, which finds the last commit that changed `CvGameCore_Expansion2.dll`,
  compares `CvGameCoreDLL_Expansion2/` there and at the pushed commit, and lists the commits
  that changed it since. It writes the child pipeline for dll-build: `ci/dll-build.yml` when the
  DLL is stale (or `FORCE_DLL_BUILD` is set), a one-job "up to date" pipeline when
  not. The full history is about 2 GB of old DLLs and PDBs, so it clones with
  `--filter=blob:none` (commits and trees, about 1 MB). Run the script locally to ask the same
  question: `sh scripts/dll-stale.sh` (exit 0 stale, 1 up to date).
- **dll-build** (trigger job). Starts that child pipeline once checks passes, and takes its
  result (`strategy: depend`), so a failed Windows build turns the pipeline red. build-dll and
  commit-dll below make up the child pipeline (`ci/dll-build.yml`).

- **checks** (hosted Linux, `python:3.12-slim`, about a minute). Runs the repo's checkers over the
  whole tree: `lint_cpp.py` and its self-test, `check_skipped_hooks.py` and its self-test,
  `luacheck_blocks.py` on every `.lua`, and `verify_xml.py`. The job passes only if all of them do,
  and its log ends with a PASS/FAIL line per checker. It runs on every manual run, on any branch
  that has `.gitlab-ci.yml`. dll-build waits for it (`needs`), so a failed check stops the
  pipeline before the Windows build.
- **build-dll** (hosted Windows VM, `saas-windows-medium-amd64`, 2 vCPU, fresh each run, job runs
  as admin). Downloads the Visual Studio 2008 Express SP1 ISO from the Internet Archive
  (`VS2008_ISO_URL`), cached between runs, refuses it unless size and SHA-1 match the archive.org
  listing, extracts it with 7-Zip, fails if any `setup.exe`/`.msi` under `VCExpress` has an
  Authenticode `HashMismatch`, enables .NET Framework 3.5 with DISM and installs Visual C++ 2008
  Express with `setup.exe /q` (both as SYSTEM through a one-off scheduled task), then runs
  `vcbuild /rebuild CvGameCoreDLL_Expansion2.vcproj "Mod|Win32"` with `CL=/MP` (both vCPUs). This
  is Lekmod's GitHub CI (`EnormousApplePie/Lekmod`, `.github/workflows/ci.yaml`) ported to GitLab.
  Keeps `dll-out/` and `BuildLog.htm` as artifacts for 30 days, also on failure.
  A clean build ends `0 error(s), 0 warning(s)`. The linker runs with `/IGNORE:4099` (the vcproj's
  `AdditionalOptions`): Firaxis' prebuilt SDK libs (`FireWorksWin32.lib`, `FLuaWin32.lib`,
  `CvWorldBuilderMapWin32.lib`, `CvGameCoreDLLUtilWin32.lib`) name PDBs that were never shipped,
  which gave 27 LNK4099 lines per build and hid everything else. Their frames just have no
  symbols, as before. Any other warning in the log is new and worth fixing.
- **commit-dll** (hosted Linux, `alpine`). Builds the commit in a scratch index on top of the
  current branch tip (plumbing only: the checkout's line endings are never involved) and pushes
  with `-o ci.skip`. That commit only changes the two root binaries, so it never matches the job
  rules anyway. If `snowve-dev` already has newer DLL source than the pipeline built, it commits
  nothing: the newer push has its own pipeline. Rejected pushes retry 3 times on the new tip; a
  `resource_group` keeps two pipelines from committing at once. Tested against a scratch repo
  (new build, identical build, superseded build, branch moved before push).
- **fetch-pdb**, then **upload-pdb** (hosted Linux, `alpine` and `getsentry/sentry-cli`; in
  `.gitlab-ci.yml`, not the child pipeline). Run only on `snowve`: on every push there (a release
  made by `scripts/create-release.sh`) and on a pipeline run by hand there. The release commit has
  no PDB, so fetch-pdb takes the DLL and PDB from the `snowve-dev` commit its `Source:` line names,
  which has to be pushed too, and fails if that commit's DLL is not the released one. upload-pdb
  runs `sentry-cli debug-files upload --wait` on them (see "Released DLLs" above); Sentry skips
  files it already has, so a release that did not change the DLL uploads nothing new. Both only exist
  when `SENTRY_AUTH_TOKEN` is set, and are `allow_failure`, so a failed upload marks the pipeline
  "passed with warnings". To redo one, run the pipeline on `snowve` by hand. DLLs built on
  `snowve-dev` are not uploaded: only shipped ones need symbols.
- The linker stamps a timestamp into every build, so a rebuild always differs and always
  commits. Pull before committing a hand-built DLL, or better, stop committing them by hand on
  `snowve-dev`: two DLL commits from different builds conflict on the binaries.

**Cost.** Hosted runners draw on the namespace's monthly compute minutes; on GitLab Free that
is 400 a month, and a Windows minute costs the same as a Linux one. Expect a build to take
roughly 25-40 minutes (about 5 to provision the VM, a few to install VC++ 2008, the rest
compiling), so about 10-15 DLL builds a month before minutes have to be bought. Those
timings are an estimate until the first runs; check the job durations. Hosted Windows
runners are a GitLab Beta: jobs can sit in pending for a while and the fleet is
occasionally down for maintenance.

### Setup (once)

1. Push `snowve-dev` (with `.gitlab-ci.yml`) to GitLab. Hosted runners are on by default
   (Settings > CI/CD > Runners > "Instance runners"); GitLab may ask you to verify your account
   before a Free namespace can use them.
2. Settings > CI/CD > Variables. Mark the tokens Masked; tick Protected only if the branch that uses
   the token is protected (`snowve-dev` for `DLL_PUSH_TOKEN`, `snowve` for `SENTRY_AUTH_TOKEN`),
   since protected variables are not passed to jobs on unprotected branches (commit-dll then
   fails, or upload-pdb vanishes).
   - `DLL_PUSH_TOKEN`: Settings > Access tokens > Add new token, scope `write_repository`, a role
     that may push to `snowve-dev` (Settings > Repository > Protected branches). The job token
     cannot push. Note its expiry date: commit-dll fails with a 403 once it lapses.
   - `SENTRY_AUTH_TOKEN`: an organization token from
     https://snowve.sentry.io/settings/auth-tokens/ (org `snowve`, project `snowve`).
3. Build > Pipelines > Run pipeline, branch `snowve-dev`. Expect build-dll, then commit-dll
   printing `Pushed <sha> to snowve-dev.`, then pull. After the next push to `snowve`, check that
   upload-pdb ran and that Sentry > Settings > Projects > snowve > Debug Files lists the PDB.

When it fails:
- build-dll "ISO size/SHA-1 do not match": archive.org served something else (an error page,
  a truncated file) or the archived file changed. Do not just update the hash; find out why.
- build-dll "Visual C++ 2008 Express did not install": the job prints VS setup's own logs
  (`%TEMP%\dd_*.txt`; `dd_error_*` names the failing component). The first run on GitLab's image
  failed with setup exit 1603 and no other output; GitLab's Windows Server 2022 image lacks the
  .NET Framework 3.5 feature that GitHub's (where Lekmod's CI installs the same ISO) has, so the
  job now enables it with DISM first.
- build-dll "could not enable .NET Framework 3.5": the job prints the tail of Windows' own
  `dism.log`. Run straight from the job script, DISM failed with exit 5, "Access is denied" (job
  17618383898), although GitLab says the job runs elevated; the job prints its integrity level
  (`whoami /groups`, High = elevated) next to that. Since then DISM and `setup.exe` run as SYSTEM
  through a scheduled task (`Invoke-AsSystem` in the script). Error 0x800f0954 or a source error
  instead means Windows Update was unreachable from the VM.
- A job that says "passed" without `dll-out/` holding both files is a script bug: GitLab feeds
  the PowerShell script on stdin, where `throw` only ends one statement and the job carries on
  to report success. Every failure in build-dll uses `Write-Host "ERROR: ..."; exit 1` for that
  reason; keep it that way.
- build-dll compile or link errors: open `BuildLog.htm` from the job's artifacts. Express ships
  the Windows SDK 6.0A headers and libraries, which have `winhttp.h` and `DbgHelp.h`.
- commit-dll 403 or "not allowed to push": the token's role cannot push to the protected branch,
  or the token has expired.

A self-hosted runner is still possible (it costs no compute minutes): register a Windows
runner with the shell executor and the `saas-windows-medium-amd64` tag replaced by its own tag
in `build-dll`. On a machine that already has VC++ 2008 (`vcbuild.exe` at the default path)
the job skips the ISO download and install.

## Before the first build

Run `python3 tests/lint_cpp.py CvGameCoreDLL_Expansion2/<changed files>` first;
it catches this class of thing without a compiler.

## Known unknowns (confirm locally)

- Whether the SDK's prebuilt `.lib` files link cleanly against a v120 build. If
  you hit LNK2038 / CRT mismatch errors, that is the ABI problem -- fall back to
  the v90 route with VS2008 installed.
- Whether your SDK copy has all six dependency folders; some installs are partial.
- Whether the game requires the DLL to also sit next to `zlib1.dll` (present in
  this repo root, so probably yes -- do not remove it).

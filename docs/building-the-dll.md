# Building CvGameCore_Expansion2.dll

Everything below marked "verified" was read out of this repo's own project files.
Anything marked "confirm" depends on your Windows machine, which the Cowork
session cannot see, so check it locally.

## Why this matters

The DLL cannot be compiled from a Cowork session (no MSVC, and the shell runs in
a Linux VM). Every C++ change sits inert until someone builds it here. Worse, a
plain compile error can sit in HEAD unnoticed -- `nVersion` in `CvPlayer::Read`
did exactly that. `tests/lint_cpp.py` is a stand-in; an actual build is the real gate.

## What the project needs (verified)

`CvGameCoreDLL_Expansion2.vcxproj` and friends reference six dependency trees
through `$(SolutionDir)`, and **none of them are in this repo**:

    CvWorldBuilderMap\      CvGameCoreDLLUtil\    CvLocalization\
    CvGameDatabase\         FirePlace\            ThirdPartyLibs\Lua51\

Each supplies headers (`\include\`) and a prebuilt Win32 import library
(`\lib\`): `CvWorldBuilderMapWin32.lib`, `CvGameCoreDLLUtilWin32.lib`,
`CvLocalizationWin32.lib`, `CvGameDatabaseWin32.lib`, `FireWorksWin32.lib`,
`FLuaWin32.lib`, `lua51_Win32.lib`, plus `winmm.lib`.

They ship with the **Sid Meier's Civilization V SDK**: Steam -> Library -> filter
to Tools -> "Sid Meier's Civilization V SDK" -> install. It lays down a
`CvGameCoreSource` tree containing those six folders and a solution.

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

Prefer the plain `.vcxproj` + VS2013 unless you have a reason not to. Civ5
shipped built with VC9, so v90 is the most conservative choice for ABI
compatibility, but the v120 variant exists in this repo because someone already
made it work.

## Steps

1. Install the Civilization V SDK from Steam Tools (above). Note where it puts
   `CvGameCoreSource` -- **confirm** the path.
2. Install Visual Studio matching your chosen toolset (VS2013 for the plain
   `.vcxproj`; otherwise VS2008 SP1, optionally hosted in a newer IDE).
3. Put this repo's `CvGameCoreDLL_Expansion2` folder **as a sibling of the six
   dependency folders**, so `$(SolutionDir)` resolves. Either:
   - copy/symlink it into the SDK tree, or
   - create a `.sln` in the SDK root that references
     `<snowve>\CvGameCoreDLL_Expansion2\CvGameCoreDLL_Expansion2.vcxproj`.
   There is no `.sln` in this repo, so one has to come from the SDK or be made.
   A directory symlink avoids keeping two copies of the source:
   `mklink /D "<SDK>\CvGameCoreDLL_Expansion2" "<snowve>\CvGameCoreDLL_Expansion2"`
4. Build configuration `Mod`, platform `Win32`.
5. Copy `BuildOutput\...\CvGameCore_Expansion2.dll` over the copy in this repo's
   root, replacing it. Keep the old one until the new build is known good.
6. Launch and check a variant actually behaves (Secret Societies is pure Lua and
   proves nothing here -- use e.g. Expansionism, whose Settler/Worker costs are
   easy to eyeball).

## After every build: upload the PDB to Sentry

Skip this and native crashes are unreadable. Verified on the first three real crashes: Microsoft's
symbol server resolved the system frames (`CD3DHal::SetViewportI`, `BaseThreadInitThunk`) while every
frame that might name this DLL came back `<unknown>` -- and with no FPO/unwind data the crashed thread
walked to *zero* frames, so Sentry displayed an unrelated thread instead. The issue titles were named
after whatever thread it could walk, not the actual fault.

    sentry-cli debug-files upload --org snowve --project snowve CvGameCore_Expansion2.pdb

- `sentry-cli` is a single binary from its GitHub releases -- no build step. It needs an auth token
  (`sentry-cli login`, or `SENTRY_AUTH_TOKEN`); that token is a *write* credential, unlike the DSN in
  `CvSentry.cpp`, so keep it out of the repo.
- Upload the PDB produced by **that same build**. Sentry matches on debug ID, so a PDB from a different
  build silently fails to match and you get `<unknown>` again with no error to explain it.
- The repo-root `CvGameCore_Expansion2.pdb` is the one that pairs with the shipped
  `CvGameCore_Expansion2.dll`; keep them replaced together (step 5 above).
- The Sentry release is `SNOWVE_VERSION` in `Override/CIV5Units.xml`: bump it per release, no rebuild
  needed. Rebuilds are told apart with no manual step by the `dll_build` tag (the DLL's link time).
  `CIV5_XP2_DLL_VERSION` is only the fallback for events sent before the database loads.
- You cannot symbolicate `CivilizationV.exe` frames: those are Firaxis's and no PDB exists. Expect the
  stack to run `<unknown>` through EXE frames even once this DLL resolves.

See `docs/sentry-monitoring.md` for what the DLL actually reports and why.

## CI pipeline (`.gitlab-ci.yml`)

A push to `snowve-dev` that changes anything under `CvGameCoreDLL_Expansion2/` rebuilds the DLL
and PDB, and if they differ from the ones on the branch, commits both back to `snowve-dev` as
`recompile dll` (authored as whoever pushed, body naming the pipeline and the source commit),
then uploads the symbols to Sentry. "Run pipeline" on `snowve-dev` in the GitLab UI forces a
rebuild without a source change.

- **build-dll** copies the SDK trees into `CvGameCoreDLL_Expansion2\` (the layout the last local
  `BuildLog.htm` shows, since `vcbuild` on a bare `.vcproj` makes `$(SolutionDir)` the project
  folder), runs `vcbuild /rebuild CvGameCoreDLL_Expansion2.vcproj "Mod|Win32"`, and keeps
  `dll-out/` plus `BuildLog.htm` as job artifacts for 30 days (also on failure).
- **commit-dll** builds the commit in a scratch index on top of the current branch tip, so it
  never rewrites line endings or touches the checkout, and pushes it with `-o ci.skip`. That
  commit only changes the two root binaries, so it never matches the job rules anyway. If
  `snowve-dev` already has newer DLL source than the pipeline built, it commits nothing: the
  newer push has its own pipeline. Rejected pushes retry 3 times on the new tip; a
  `resource_group` keeps two pipelines from committing at once.
- **upload-pdb** runs `sentry-cli debug-files upload --wait dll-out` (PDB and DLL; see "After every
  build" above for why). It only exists when `SENTRY_AUTH_TOKEN` is set, and is
  `allow_failure`, so a failed upload marks the pipeline "passed with warnings" without
  undoing the commit. To redo one by hand, download `dll-out/` from that pipeline's build-dll
  job and run the same command.
- The linker stamps a timestamp into every build, so a rebuild always differs and always
  commits. Pull before committing a hand-built DLL, or better, stop committing them by hand
  on `snowve-dev`: two DLL commits from different builds conflict on the binaries.

### Runner setup (once)

GitLab's hosted Windows runners have no VC++ 2008 compiler and no Civ V SDK, so the jobs run on
a self-hosted runner: a Windows PC that can already build the DLL. Jobs wait as "pending"
while that PC is off and start when it comes back.

**Which PC.** The one with Visual Studio 2008 installed: in practice whoever builds the DLL
by hand today (the hand-built `dll recompilation` commits on `snowve-dev` came from Ashwin's
PC). Having the SDK is not enough. Checked 2026-10-29 on Graeme's PC: SDK at the default path,
Git, Visual Studio 2022 and VS2010 leftovers, but no `Microsoft Visual Studio 9.0` folder, so no
`vcbuild.exe`, and the runner was not set up there. Visual Studio 2022 (or 2013) cannot stand
in without a project and toolset change: the SDK's prebuilt Firaxis `.lib` files and the
shipped DLL are VC9 (linker 9.0, MSVCR90), and mixing CRTs is the LNK2038 / runtime-crash risk
described under "Known unknowns" below. VS2008 is no longer downloadable from Microsoft, so
a PC without it needs an existing installer or ISO.

1. **Check the PC** before installing anything. In PowerShell:

       Test-Path 'C:\Program Files (x86)\Microsoft Visual Studio 9.0\VC\vcpackages\vcbuild.exe'
       $sdk = "C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization V SDK\CvGameCoreSource"
       'CvWorldBuilderMap','CvGameCoreDLLUtil','CvLocalization','CvGameDatabase','FirePlace','ThirdPartyLibs' | % { "$_ " + (Test-Path "$sdk\$_") }
       git --version

   Every check should say `True`, and Git should print a version. If VS2008 or the SDK live elsewhere,
   for example on another drive or copied inside a local `CvGameCoreDLL_Expansion2` folder,
   note the paths for `VCBUILD` / `CIV5_SDK_DIR` in step 5. A `False` for `vcbuild.exe` means
   this is the wrong PC for the runner.
2. **Create the runner in GitLab.** Project > Settings > CI/CD > Runners > New project runner:
   platform Windows, tag `civ5-dll` (the only tag the jobs ask for), "Run untagged jobs" off so
   the PC takes nothing else. Tick "Protected" only if `snowve-dev` is a protected branch (it
   then runs jobs from protected branches only; on an unprotected branch the jobs would stay
   pending). A full VC9 rebuild is single-threaded: if build-dll hits the 1 hour default job
   timeout, raise "Maximum job timeout" there. Create it and copy the `glrt-...`
   token from the next page. Create the runner while signed in on the PC that will host it and
   paste the token straight into the register command; a token pasted anywhere else (a chat, a
   ticket) lets whoever reads it register their own machine and receive this project's CI
   variables, so delete that runner and make a new one.
3. **Install and register** in an administrator PowerShell:

       New-Item -ItemType Directory -Force C:\GitLab-Runner | Out-Null
       Invoke-WebRequest https://s3.dualstack.us-east-1.amazonaws.com/gitlab-runner-downloads/latest/binaries/gitlab-runner-windows-amd64.exe -OutFile C:\GitLab-Runner\gitlab-runner.exe
       cd C:\GitLab-Runner
       .\gitlab-runner.exe register --non-interactive --url https://gitlab.com --token glrt-PASTE-TOKEN --executor shell --shell powershell --description civ5-dll
       .\gitlab-runner.exe install
       .\gitlab-runner.exe start

   `--shell powershell` is Windows PowerShell 5.1, which every Windows has; new registrations
   otherwise default to `pwsh` (PowerShell 7), which jobs fail on if it is not installed. The
   job scripts work in both. Use your GitLab's URL if it is not gitlab.com. `install` runs the
   service as the Local System account, which sees only the system PATH and the system Git
   config; if VS2008 or the SDK sit under your user profile, install as your user instead:
   `.\gitlab-runner.exe install --user ".\YOURNAME" --password "..."`. GitLab recommends
   making `C:\GitLab-Runner` writable by administrators only, since the service runs
   whatever is in it. The runner should show as online (green) on the Runners page.
4. **Install sentry-cli** where the pipeline looks for it (`SENTRY_CLI`):

       Invoke-WebRequest https://github.com/getsentry/sentry-cli/releases/latest/download/sentry-cli-Windows-x86_64.exe -OutFile C:\GitLab-Runner\sentry-cli.exe
       C:\GitLab-Runner\sentry-cli.exe --version

5. **Add the CI/CD variables.** Settings > CI/CD > Variables. Mark the tokens Masked; tick
   Protected only if `snowve-dev` is a protected branch, since protected variables are not
   passed to jobs on unprotected branches (commit-dll then fails, and upload-pdb vanishes).
   - `DLL_PUSH_TOKEN`: Settings > Access tokens > Add new token, scope `write_repository`, a role
     that may push to `snowve-dev` (Settings > Repository > Protected branches). The job token
     cannot push. Note its expiry date: commit-dll fails with a 403 once it lapses.
   - `SENTRY_AUTH_TOKEN`: an organization token from
     https://snowve.sentry.io/settings/auth-tokens/ (org `snowve`, project `snowve`).
   - Only if the PC differs from the defaults in `.gitlab-ci.yml`: `CIV5_SDK_DIR` (e.g. a machine
     that keeps the six folders inside its own `CvGameCoreDLL_Expansion2` folder), `VCBUILD`,
     `SENTRY_CLI`.
6. **Test it.** With `.gitlab-ci.yml` pushed to GitLab: Build > Pipelines > Run pipeline, branch
   `snowve-dev`. Expect build-dll, then commit-dll printing `Pushed <sha> to snowve-dev.`, then
   upload-pdb. Pull, and check Sentry > Settings > Projects > snowve > Debug Files lists the
   new PDB.

When it fails:
- Job stuck in pending: the PC is off, the service is stopped (`.\gitlab-runner.exe status`),
  or the runner lacks the `civ5-dll` tag.
- `pwsh` not found: set `shell = "powershell"` in `C:\GitLab-Runner\config.toml`, then
  `.\gitlab-runner.exe restart`.
- build-dll `Cannot open include file`: the SDK folders were not found where `$(SolutionDir)`
  points. Open `BuildLog.htm` from the job's artifacts and compare its `/I` paths with
  `CIV5_SDK_DIR`.
- commit-dll 403 or "not allowed to push": the token's role cannot push to the protected
  branch, or it has expired.
- Runner service logs are in the Windows Event Log under the source `gitlab-runner`.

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

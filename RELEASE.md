# Release cbcloudscraper

Releases use [commandbox-release](https://github.com/homestar9/commandbox-release). Its README
explains the `box release` commands. The settings are in `release.json`.

This page covers only what is special about this module: the helper program.

## The helper is not built for you

The module needs a small Windows program, called the helper, in `bin\win64`. The helper is not
in Git. A release does not build it. A release ships whatever is in `bin\win64` on your computer.

So before a release:

1. Check whether the helper needs a rebuild:

   ```powershell
   powershell -ExecutionPolicy Bypass -File build\check-updates.ps1
   ```

   Also rebuild when `bin\win64` is missing, or when a file in `engine/` or
   `build/cbcloudscraper.spec` changed.

2. Build it:

   ```powershell
   powershell -ExecutionPolicy Bypass -File build\build-binary.ps1
   ```

   The build may change `engine\requirements.lock.txt`. Commit that file.

3. Test it. The smoke test fetches one page. The contract tests fetch two real sites that block
   cfhttp, and need a running test server:

   ```powershell
   powershell -ExecutionPolicy Bypass -File build\smoke-test.ps1
   box run-script start:2023
   box run-script test:contract
   ```

Keep only the `win64` folder in `bin`. Everything in `bin` goes into the package.

## The helper check

Before a release publishes, it runs `box run-script package:check`. The check stops the release
when the helper is not built, when the package is missing a helper file, or when `bin` holds
anything other than `win64`.

A practice run (`--dryRun`) skips this check. Run `box run-script package:check` yourself after
a practice run.

## Three things not to do

- **Do not remove `!/bin/win64/_internal/base_library.zip` from the `box.json` ignore list.**
  Another pattern, `**/*.zip`, leaves out every zip file. The helper cannot start without this
  one, and this pattern keeps it.
- **Do not run `box publish` from the repository root.** The `.gitignore` there leaves out
  `bin`, so ForgeBox would get a package with no helper. Use `box release publish`.
- **Do not delete `cbcloudscraper-win64.zip` from old GitHub Releases.** Versions up to `1.2.0`
  download the helper from there.

## After publishing

Install the new version in an empty folder:

```bash
box install cbcloudscraper@2.0.0
```

Check that `modules\cbcloudscraper\bin\win64\cbcloudscraper.exe` exists, and that the folder has
the same number of files as `bin\win64` here.

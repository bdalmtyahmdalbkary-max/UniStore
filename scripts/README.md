# `scripts/` – setup, run and validation helpers

Every script is POSIX-friendly Bash, exits non-zero on failure, and derives paths from
its own location so it works from any working directory.

| Script | What it does |
|--------|--------------|
| `setup-environment.sh` | Reports PHP / Composer / MySQL / Flutter / Dart / JDK / Android SDK versions and checks the PHP extensions Laravel needs. With `--install` it installs what is missing (apt or brew). |
| `setup-backend.sh` | Creates `backend/.env` from `.env.example`, generates `APP_KEY`, runs `composer install`, `php artisan optimize:clear` and `migrate --seed` (add `--fresh` to rebuild). |
| `setup-mobile.sh` | `flutter pub get`, then regenerates the launcher icon and native splash, then prints the analyzer baseline. `--no-icons` skips regeneration. |
| `run-backend.sh` | Serves the API on `0.0.0.0:${PORT:-8000}` so an emulator (`10.0.2.2`) or a phone can reach it. |
| `run-mobile.sh` | Runs the Flutter app on a device with `--dart-define=API_BASE_URL=…` (defaults to the emulator host). |
| `run-tests.sh` | Runs `php artisan test`, `flutter analyze` and `flutter test`, reports each real exit status, and exits non-zero if any suite fails. |
| `validate-project.sh` | Read-only pre-submission checks: required files exist and are non-empty, no `TODO`/`FIXME`/placeholder markers in shipped sources, every imported Dart package is declared in `pubspec.yaml`. |

## Typical first run

```bash
./scripts/setup-environment.sh          # see what is missing
./scripts/setup-backend.sh --fresh      # database + seed data
./scripts/setup-mobile.sh               # packages + icon + splash
./scripts/run-backend.sh                # terminal 1
./scripts/run-mobile.sh                 # terminal 2
```

## Testing

```bash
./scripts/run-tests.sh                                            # SQLite in-memory
DB_CONNECTION=mysql DB_DATABASE=unistore_test ./scripts/run-tests.sh   # real MySQL
```

## Notes

* `setup-environment.sh --install` needs permission to install system packages. Without
  that permission the script only reports, and you install the tools manually.
* Nothing here writes secrets: `backend/.env` is copied from `.env.example` and must be
  edited with your own database credentials. `.env` is git-ignored and excluded from the
  delivered archive.
* On Windows, run the scripts from Git Bash or WSL; `scripts/setup-environment.ps1`
  provides the equivalent version check for PowerShell.

# apple_setup

Sets up an Anyhoo template app for TestFlight / the App Store. It reads bundle
ids, team, display names, app groups and associated domains from the app's Xcode
project, so one script serves every app built on the template. Standard library
plus the system `openssl` only.

Run it from the app repo (or pass `--root`):

```bash
python3 ~/git/flutter_platform_kit/tools/apple_setup/setup_apple_app.py guide
```

| Command | What it does |
|---|---|
| `guide` | Prints every step, with links and the exact values to enter. |
| `status` | Read-only checklist: certificate, App IDs, capabilities, profiles, App Store Connect record. |
| `register` | Creates missing App IDs and enables their capabilities. |
| `profiles` | Creates App Store profiles, installs them, writes `ios/export_options/export_options_<flavor>_appstore.plist`. |

Options: `--flavors prod,staging` (default `prod`), `--root DIR`.

Credentials are an App Store Connect API key (role App Manager or higher):
`ASC_KEY_ID`, `ASC_ISSUER_ID`, and the `.p8` in `~/.private_keys/` (or
`ASC_KEY_PATH`). Without them the script still prints the manual checklist.

Some steps are portal-only: App Groups, and the App Store Connect app record.
After that, ship with `anyhoo_deploy release -t testflight` (see
`tools/anyhoo_deploy`).

If a build fails with "Provisioning profile … doesn't support the … App Group",
the profile was created before the group was assigned to the App ID. Assign the
group, delete the profile in the portal, and rerun `profiles`.

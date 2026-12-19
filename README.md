# TV Home: a custom launcher for a Samsung Q60A

A small home screen for a 2021 Samsung QLED (QN60Q60AAFXZA, Tizen 6.0). It replaces the cluttered Smart Hub with:

- full-screen landscape photos that slowly zoom and crossfade
- a large clock with the date
- a dock of small logo tiles for the apps actually used here

![Preview](docs/preview.jpg)
*(Mac preview. The TV shows the real app logos in the tiles.)*

## What it does

| Feature | How |
|---|---|
| Dock order: YouTube, Sling, Xbox, Prime Video, Peacock, IBO Player, Disney+, Hulu, Max, Apple TV, Twitch | `APPS` in `launcher/index.html` |
| Opens an app with **OK** | `tizen.application.launch` |
| **Back** from an app returns to the launcher | Polls the TV's local API (`127.0.0.1:8001`) for the opened app's `visible` flag and relaunches the launcher when it closes |
| Xbox tile | Shows HDMI 1 inside the launcher (`tizen.tvwindow`). **Back** returns to the tiles |
| Xbox turned off returns to the launcher | Watches `VIDEOSOURCE`. When HDMI 1 disconnects, the launcher comes back |
| Ambient mode | After 60 s without input the dock fades away and only the photo and clock remain |
| Opens at power-on | TV setting **Autorun Last App** (see below) |

## Repo layout

```
launcher/            the Tizen web app (config.xml, index.html, icon, img/ backgrounds)
scripts/deploy.sh    build, sign, install and open on the TV
scripts/remote.py    send remote-control keys from the Mac (for testing)
scripts/log-collector.py   receives the launcher's debug log on port 8765
tv.env.example       template for tv.env: your TV's address, DUID and certificate profile (tv.env is git-ignored)
.github/workflows/cert-reminder.yml   opens an issue 45 days before the certificate expires
```

## First-time setup

0. **Local settings:** copy `tv.env.example` to `tv.env` and fill in your TV's IP, its DUID (step 3), this computer's IP and your certificate profile name. `tv.env` is git-ignored, so your device details never get committed.

1. **Tizen CLI:** install from `download.tizen.org/sdk/Installer/tizen-studio_6.1/` (`web-cli_Tizen_Studio_6.1_macos-64.bin`) into `~/tizen-studio`. Then run:
   ```sh
   ~/tizen-studio/package-manager/package-manager-cli.bin install --accept-license cert-add-on Certificate-Manager TV-SAMSUNG-Extension-Tools
   ```
2. **Developer Mode on the TV:** open Apps, press `1 2 3 4 5`, turn Developer mode **On**, set Host PC IP to this computer's address (`MAC_IP`), then restart the TV (hold power).
3. **Samsung certificate:** open `~/tizen-studio/tools/certificate-manager/Certificate-manager.app` and create a profile. Choose **Samsung → TV**, then:
   - **Author certificate:** new or existing.
   - **Distributor certificate:** new, privilege **Public**, with the TV's **real DUID** (`TV_DUID` in `tv.env`).
   - Get the DUID with `~/tizen-studio/tools/sdb connect <TV_IP>:26101`, then `~/tizen-studio/tools/sdb shell 0 getduid`. The `uuid:…` shown by the `:8001` API is **not** the DUID. Using it fails with *"Invalid format of certificate in signature"*.
4. **Deploy:** run `./scripts/deploy.sh`. It reads `tv.env`. With `MAC_IP` set, the launcher sends debug events to `python3 scripts/log-collector.py log.jsonl`.

## TV settings that go with it

- **Settings → General → Smart Features:**
  - **Autorun Last App: On**, so the TV reopens the launcher at power-on.
  - **Autorun Smart Hub: Off**.
  - **Autorun Samsung TV Plus: Off**, if your menu has it.
- **Disable Samsung TV Plus:** on Home, highlight it, press Down, then choose Remove / Disable.
- **Xbox auto-switch:** turn on **Anynet+ (HDMI-CEC)** on the TV, and **HDMI-CEC** on the Xbox (TV & display options → Device control).

## Renewing the certificate

**Both certificates expire 2027-12-19.** After that the TV won't run the launcher. The workflow in `.github/workflows/cert-reminder.yml` opens an issue here 45 days before.

1. **Developer Mode:** on the TV, open Apps, press `1 2 3 4 5`, and check that Developer mode is **On** with the Mac's current IP. Restart the TV if you changed anything.
2. **New profile:** open Certificate Manager and create a new profile, for example `home2028`. Choose **Samsung → TV**, then:
   - **Author:** create a **new** author certificate. The old one is expired.
   - **Distributor:** create a new one, privilege **Public**, and **add individual DUID**: the `TV_DUID` value from `tv.env`.
   - Sign in with the Samsung account when asked.
3. **Quit Certificate Manager.** It runs its own `sdb` and blocks the connection.
4. **Remove the old launcher.** A new author certificate can't upgrade an app signed with the old one:
   ```sh
   ~/tizen-studio/tools/sdb devices   # the last column is the TV's target name, e.g. QN60Q60AAFXZA
   ~/tizen-studio/tools/ide/bin/tizen uninstall -p HmBase0001 -t <target name>
   ```
5. **Deploy:** set `PROFILE=home2028` in `tv.env`, then run `./scripts/deploy.sh`.
6. **Update the reminder:** set `EXPIRES` in `.github/workflows/cert-reminder.yml` to the new expiry date. Check it with:
   ```sh
   openssl pkcs12 -in ~/SamsungCertificate/home2028/distributor.p12 -nokeys -legacy | openssl x509 -noout -enddate
   ```

## Things learned about this TV (Tizen 6.0, 2021)

- **Installed apps:** `sdb shell 0 vd_applist` lists them with use counts. Remote uninstall (`0 vd_appuninstall`) is **blocked** on this firmware, so remove apps on the TV (Apps → gear → Delete).
- **Home button:** it opens an overlay bar over the current app and doesn't hide the launcher. Apps can't change what Home does.
- **Current input:** the TV doesn't expose it. `tvwindow.getSource` reports the app's own window, and there's no UPnP source query. So the launcher can't take the screen back from Samsung Home without also stealing HDMI.
- **Remote buttons:** the Netflix, Prime Video and TV Plus buttons can't be registered by apps (`tvinputdevice.getSupportedKeys`).
- **Taking over Home (AeroTizen's "Native Home"):** it changes `db/appfw/home_appid`, but per its compatibility table it fails on 2021 / Tizen 6.0 TVs.
- **Close an app from the Mac:** `curl -X DELETE http://TV_IP:8001/api/v2/applications/<storeId>`.
- **Open an app from the Mac:** `curl -X POST http://TV_IP:8001/api/v2/applications/<storeId-or-HmBase0001.HomeBase>`.
- **Wake-on-LAN:** it didn't wake this TV.
- **Install connection drops:** when `tizen install` says *"Can not get the target option"*, run `sdb kill-server`, then connect again.

## Photos

The background photos are from [Unsplash](https://unsplash.com), via Picsum, by Tim de Groot, Alexey Topolyanskiy, Andrew Ridley, Philippe Wuyts, Christian Joudrey, Steve Carter, Stefan Kunze and Kevin Young.

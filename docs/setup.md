# Setup, build, and sideload

How to prepare the toolchain, build MountainHUD, and install it on a watch.

## Prerequisites

1. Garmin vívoactive 3 or vívoactive 3 Music, updated to its latest available firmware; pair with Garmin Connect on iPhone/Android.
2. USB data-capable Garmin charging cable.
3. Install [Garmin Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/). Sign in if required; download an SDK and the relevant device profile(s). Select the installed SDK as active.
4. Install VS Code and [Garmin's Monkey C extension](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c). Follow SDK Manager / extension instructions for any Java prerequisites.
5. In VS Code, open this MountainHUD folder (the one containing monkey.jungle). Command Palette > **Monkey C: Generate a Developer Key**. Keep the generated key outside the project, back it up and set the extension's Developer Key Path if necessary. Sign future builds with the same key.

## Build and simulate

Open a .mc file, choose Run > Run Without Debugging (Cmd+F5 on Mac, Ctrl+F5 elsewhere), and choose the target watch. Use simulated GPS locations or a recorded FIT route in the simulator's simulation menus. If the extension asks for SDK/device downloads, install them in SDK Manager and retry.

Use **Monkey C: Build for Device** for a physical watch. Choose your exact watch model and an output directory; the extension produces a signed .prg.

CLI alternative (macOS/Linux, after installing SDK and device profiles):

```bash
export PATH="/absolute/path/to/connectiq-sdk/bin:$PATH"
export GARMIN_KEY="/absolute/path/outside/repo/developer_key.der"
./build.sh vivoactive3
# For the Music model:
./build.sh vivoactive3m
```

Use the actual SDK path configured in SDK Manager. On Windows, the VS Code procedure is easiest, or use the SDK's monkeyc command directly with the same options from build.sh.

## Sideload to the device

1. Connect the watch to your computer; stop any active workouts.
2. Open the mounted Garmin device in Finder / File Explorer. If the device is using MTP and Finder cannot browse it, use a compatible MTP file-transfer utility or Windows. You may need to quit Garmin Express if it holds the connection.
3. Copy the built PRG into the watch's `GARMIN/APPS/` directory. Do not copy source files or the developer key.
4. Safely eject/disconnect. Press the watch's physical key and find MountainHUD in the application list. Select it and allow GPS to acquire outdoors.
5. To update, exit the app, reconnect USB and replace the previous PRG with an updated build for the same device/application ID. Do not leave multiple builds with the same app ID.
6. To uninstall, exit the app and remove the corresponding sideloaded PRG from the device (or use the device/app management interface if it lists the app).

[Back to README](../README.md)

# Setup files

Cleaned copies of the scripts that run Home Assistant and a local AI on a rooted Pixel 5. Read them before you run them: they run as root.

**These cleaned copies were tested on a PC with stand-ins, not yet on a phone.**

| File | What it does |
|---|---|
| `config.sh` | Your settings: time zone, DNS, model, charge limit |
| `enter.sh` | Runs a command inside one of the Linux folders |
| `services.sh` | Starts, stops and checks Home Assistant and the AI |
| `linux-services.rc` | Starts everything when the phone boots |
| `custom_components/small_assist` | Optional: gives the AI fewer tools, so it has less to read |

## Folders on the phone

Prepare these first (steps 3 and 4 of the [main guide](../README.md)):

```
/data/linux/ha/       unpacked Home Assistant image
/data/linux/llama/    unpacked llama.cpp server image, with /app/llama-server
/data/linux/models/   the .gguf model file
```

## Install

Edit `config.sh`, then from this folder on your computer:

```bash
adb root
adb push config.sh enter.sh services.sh /data/linux/
adb shell chmod 755 /data/linux/enter.sh /data/linux/services.sh
adb shell /data/linux/services.sh start
adb shell /data/linux/services.sh status
```

The first start can take a few minutes. Logs are in `/data/linux/log/`.

## Start at boot

Do this only when `services.sh start` works. It changes the system partition, and a system update can remove it.

```bash
adb root
adb remount        # may ask for a restart; then run both commands again
adb push linux-services.rc /system/etc/init/
adb shell chmod 644 /system/etc/init/linux-services.rc
adb reboot
```

To undo it, delete `/system/etc/init/linux-services.rc` the same way. The file uses the `su` security label, which exists on LineageOS builds with rooted debugging. Other systems may need a different one.

## Optional: small_assist

1. Copy `custom_components/small_assist` to `/data/linux/ha/config/custom_components/`.
2. Add this line to `configuration.yaml`:

   ```yaml
   small_assist:
   ```
3. Restart Home Assistant. In the AI options, choose **Device control (small)**.

The AI can then switch devices, set lights and volume, and add list items. Edit `KEEP` in `__init__.py` to change that.

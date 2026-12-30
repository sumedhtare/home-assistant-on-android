# Home Assistant and a local AI on a rooted Android phone

One spare phone with 8 GB RAM runs Home Assistant and a small AI model. Commands for your home stay in your home.

Built on a **Google Pixel 5 (8 GB) with LineageOS**. Other phones need different steps for unlocking and charge limits.

> This guide is written from my build notes. Step 3 is an outline, not a full copy-and-paste install. If something does not work, please open an issue.

**[Watch the video on YouTube](https://youtu.be/GqDIA-rh0rI)**

## Read this first

- **Unlocking the bootloader erases the phone.** Use a spare phone. Banking and payment apps may stop working.
- Home Assistant does not officially support phones. Do not rely on this for door locks, alarms or heating.
- A rooted phone is easier to attack. Turn rooted debugging off when you are not using it, and do not open ports to the internet.
- Add-ons (Supervisor) are not available.

## What you need

- A 64-bit Android phone with 8 GB RAM and a bootloader you can unlock
- A computer with `adb` and `fastboot`
- About 10 GB of free space on the phone

## 1. Unlock and root

Follow the [LineageOS guide](https://wiki.lineageos.org/devices/) for your exact phone. Then turn on **Developer options > Rooted debugging** and check it:

```bash
adb root
adb shell id      # should show uid=0(root)
```

## 2. Give the phone a static IP address

Home Assistant needs an address that never changes. Otherwise your apps, ESPHome devices and dashboards lose it when the router hands out a new one. The best way is to **reserve the address on your Wi-Fi router**.

### A. Turn off the random MAC address on the phone

The router recognises the phone by its MAC address, but Android normally uses a random one. Do this first, or the reservation may stop working.

1. Connect the phone to your home Wi-Fi.
2. Open **Settings > Network & internet > Internet** and tap the gear next to your Wi-Fi name.
3. Tap **Privacy** and choose **Use device MAC**. Some phones call it *Phone MAC* or *MAC address type*.
4. Turn Wi-Fi off and on again.
5. On the same page, write down the **MAC address** (like `AA:BB:CC:11:22:33`), the **IP address** and the **Gateway**. The gateway is your router's address.

### B. Reserve the address on the router

1. In a browser, open the gateway address. It is often `192.168.0.1` or `192.168.1.1`.
2. Log in. The password is often on a sticker under the router.
3. Find the reservation page. The name depends on the brand:

   | Look for | Usually under |
   |---|---|
   | Address Reservation | DHCP Server, or Advanced > Network |
   | Static IP / DHCP Reservation | LAN, Network or System settings |
   | IP & MAC Binding | Security or LAN |
   | Manually assigned IP | LAN > DHCP Server |

4. Add a new entry:
   - **MAC address:** the one you wrote down
   - **IP address:** for example `192.168.1.50`. The first three numbers must match your router's address, and no other device may use it.
5. Save. Some routers need a restart.

### C. Check it

1. Turn the phone's Wi-Fi off and on, then look at its IP address. It should be the one you reserved.
2. From a computer on the same Wi-Fi:

   ```bash
   ping 192.168.1.50
   ```
3. Restart the router and the phone, then check once more.

Once Home Assistant is running, its address is `http://192.168.1.50:8123`. Use this address in the Home Assistant app too.

### If your router cannot reserve addresses

Set it on the phone: Wi-Fi network > **Edit** (pencil) > **Advanced options** > **IP settings: Static**.

| Field | Example |
|---|---|
| IP address | `192.168.1.50`, outside the router's DHCP range |
| Gateway | your router's address, such as `192.168.1.1` |
| Network prefix length | `24` |
| DNS 1 | your router's address |

### Problems

| Problem | Try this |
|---|---|
| The address still changes | Check that the phone uses the device MAC, and that the MAC on the router matches |
| Connected, but no internet | The gateway or DNS is wrong |
| Works sometimes | Two devices share the address; pick another one |
| Ping fails, but the phone has the right address | Turn off *AP isolation*, and do not use the guest Wi-Fi |

**Do not forward port 8123 on the router.** That puts Home Assistant on the open internet. A static address inside your home does not need it.

## 3. Install Home Assistant

The phone's kernel cannot run Docker, so the official Home Assistant image is unpacked into a folder and started with `chroot`:

1. Make a small Debian (arm64) system in `/data/linux/debian`.
2. In it, use `skopeo` to download `ghcr.io/home-assistant/home-assistant:stable` and `umoci` to unpack it to `/data/linux/ha`.
3. Start it from a root shell inside that folder:

```bash
python3 -m homeassistant --config /config
```

Open `http://<your static IP>:8123` and create your account.

The [scripts](scripts/) folder has ready-made files for starting it: `enter.sh` opens the Linux folder and `services.sh` runs Home Assistant and the AI.

If `umoci` fails on the image, copy it once with `skopeo copy --dest-decompress` to a `dir:` folder, then back to `oci:`.

## 4. Add the AI

Model: [Qwen3.5-2B, Q4_0](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF), 1.2 GB. It runs with `llama-server` from [llama.cpp](https://github.com/ggml-org/llama.cpp):

```bash
llama-server -m Qwen3.5-2B-Q4_0.gguf --host 127.0.0.1 --port 8080 -c 8192 -t 2 -tb 8 -b 128 -ub 128 --jinja
```

`127.0.0.1` keeps the AI private to the phone. `-t 2 -tb 8` was fastest on the Pixel 5.

## 5. Connect them

1. In Home Assistant: **Settings > Devices & services > Add integration > llama.cpp**.
2. URL: `http://localhost:8080/v1`
3. In the AI tools option, turn on **Device control**.
4. On the exposed entities page, share only the devices you need. Every extra device makes answers slower.
5. In **Settings > Voice assistants**, choose this agent and keep **Prefer handling commands locally** on. Simple commands then skip the AI.

## 6. Keep it running

- Start both programs when the phone boots with [`services.sh`](scripts/services.sh) and [`linux-services.rc`](scripts/linux-services.rc). The [install steps](scripts/README.md) are in the scripts folder. A system update can remove the boot file.
- Limit charging, because a phone at 100 % all day can swell its battery. `services.sh` does this on the Pixel 5. By hand, as root, after every restart:

```bash
echo 60 > /sys/devices/platform/soc/soc:google,charger/charge_stop_level
echo 50 > /sys/devices/platform/soc/soc:google,charger/charge_start_level
```

- Keep the phone cool and out of a closed box. If the battery swells, stop using it.

## Measured on the Pixel 5, December 2026

| | Result |
|---|---|
| Simple command, without AI | under 1 s |
| Normal question | 3 to 6 s |
| First question after a restart | about 40 s |
| 4B model | 178 MB of memory left, too big |

These come from a tuned setup that gives the AI less text to read. The optional [small_assist](scripts/README.md#optional-small_assist) component is one part of it. A plain setup can be slower. The AI also makes mistakes, such as calling a light "off" when it cannot reach it.

# omarchy-miru

Native Omarchy bar widget and control panel for [**Miru (見る)**](https://github.com/Blizl/miru) — local RGB face unlock for laptops and desktops **without IR cameras or sensors**, featuring 4-model ViT-Base presentation-attack detection (PAD) with measured limitations and an optional eyes-open attention check.

![Miru Omarchy bar widget preview](preview.png)

## Why Miru? (and Security Limitations)

- **Built for devices without IR cameras or sensors:** Works on standard RGB webcams (laptops, Framework, USB webcams like Logitech C922) without needing a Windows Hello IR emitter.
- **RGB presentation-attack detection (with measured limits):** Miru's 4-model ViT-Base + MobileViTv2 PAD ensemble mitigates printed photo, screen replay, and 3D mask attacks locally on CPU, **but does not guarantee prevention**. In Miru's [pinned ISO/IEC 30107-3 evaluation (`98e0746`)](https://github.com/Blizl/miru/blob/98e0746873dbc6854c9a282ac3ebc6a35f544849/README.md#2-anti-spoofing--presentation-attack-detection-isoiec-30107-3), measured spoof acceptance rates (APCER) remain nonzero — `5.2%` print, `8.9%` screen, `0.4%` mask (CelebA-Spoof) and `17.0%` laptop video replay (LCC-FASD). Treat RGB face unlock as convenience authentication rather than a substitute for a strong password in high-threat environments.
- **Optional eyes-open attention check:** Reduces the risk of accidental unlocks while asleep or looking away (toggleable anytime from the bar panel), without guaranteeing prevention against motivated spoofing.

## Features

- Minimal open-eye (`󰛐`) / slashed-eye (`󰛑`) bar icon; right-click toggles **Active** / **Paused** instantly with zero sudo prompt.
- Minimalist control card (`Miru 見る` + clickable status pill) showing your enrolled **Profile**, plain-English **Last check** verdict (`Verified`, `Blocked spoof attempt`, `No face matched`, etc.) with a live **Camera wake / Verify** timing split, and an unprivileged **Require attention** (`Eyes open & facing screen`) toggle.
- 1-click **Test unlock** (`miru verify`) and **Enroll / Re-enroll** (`miru-enroll`) split action bar.
- Built-in **Wire lock screen** banner when PAM isn't wired yet (runs `pkexec /usr/bin/miru setup-pam` only on explicit click, announced via `omarchy-shell omarchy.polkit expect`).
- Zero manual passphrase arming — `mirud` is ready immediately after boot and pauses on demand.

## External Dependencies

- **Omarchy Quattro** (`omarchy-shell` / Quickshell)
- [**Miru `v0.1.3`**](https://github.com/Blizl/miru/releases/tag/v0.1.3) installed on the host (`/usr/bin/miru`, `/usr/bin/mirud`, `/usr/bin/miru-enroll`).

### Installing Miru `v0.1.3` (Verified Package — Recommended for Omarchy / Arch)

Download the versioned `v0.1.3` package directly, verify its SHA-256 digest before invoking `pacman`, fetch & verify the pinned 7-model ONNX pack, and enable `mirud.service` (each step is gated with `&&`, so any failed download or checksum stops before installing or starting anything, and no remote installer script is executed):

```bash
# x86_64
curl -fsSLO https://github.com/Blizl/miru/releases/download/v0.1.3/miru-bin-0.1.3-1-x86_64.pkg.tar.zst && \
  echo "b125dd501ec112464b2cf5497a5076117b432d0c25436c6f31b3f4ecf849c063  miru-bin-0.1.3-1-x86_64.pkg.tar.zst" | sha256sum -c - && \
  sudo pacman -U ./miru-bin-0.1.3-1-x86_64.pkg.tar.zst && \
  sudo /usr/share/miru/fetch-models.sh --dir /var/lib/miru/models && \
  sudo systemctl enable --now mirud.service && \
  miru-enroll --user "$USER"
```

```bash
# Experimental aarch64 (e.g., Snapdragon tablets/laptops)
curl -fsSLO https://github.com/Blizl/miru/releases/download/v0.1.3/miru-bin-0.1.3-1-aarch64.pkg.tar.zst && \
  echo "1a44686a09174ab0d64048bd12b77ed5a99f231cad396225d339b578211d92c8  miru-bin-0.1.3-1-aarch64.pkg.tar.zst" | sha256sum -c - && \
  sudo pacman -U ./miru-bin-0.1.3-1-aarch64.pkg.tar.zst && \
  sudo /usr/share/miru/fetch-models.sh --dir /var/lib/miru/models && \
  sudo systemctl enable --now mirud.service && \
  miru-enroll --user "$USER"
```

- **Lock-screen PAM wiring** is opt-in: either run `sudo miru setup-pam` or click **Wire lock screen** inside this plugin.
- **Full verified install & source-build guide (pinned commit):** [`Blizl/miru` README (`98e0746`)](https://github.com/Blizl/miru/blob/98e0746873dbc6854c9a282ac3ebc6a35f544849/README.md#installing--building) · [`v0.1.3` `SHA256SUMS.txt`](https://github.com/Blizl/miru/releases/download/v0.1.3/SHA256SUMS.txt).

## Installation

Install directly from the Omarchy Plugin Marketplace or clone into `~/.config/omarchy/plugins/`:

```bash
git clone https://github.com/Blizl/omarchy-miru ~/.config/omarchy/plugins/io.github.blizl.miru
omarchy plugin validate ~/.config/omarchy/plugins/io.github.blizl.miru
omarchy bar put io.github.blizl.miru --section right
```

## Permissions & Privacy

- Normal operation (`miru status --json`, `miru verify`, `miru pause`, `miru resume`, `miru attention on|off`, and `miru-enroll`) runs unprivileged as your own user over `auth.sock` and never modifies system or user configuration automatically.
- Clicking **Wire lock screen** (shown only if PAM is not yet configured) explicitly invokes `pkexec /usr/bin/miru setup-pam` with a Polkit prompt.
- All face recognition and anti-spoofing run 100% locally in `mirud`; this plugin makes zero network requests.

## Removal

Remove the widget from the bar and delete the plugin directory:

```bash
omarchy bar remove io.github.blizl.miru
rm -rf ~/.config/omarchy/plugins/io.github.blizl.miru
```

If you also want to remove Miru from your lock screen PAM stack:

```bash
sudo miru unwire-pam
```

## License

MIT License — see [LICENSE](LICENSE).

# omarchy-miru

**Offline face unlock for Linux — right from your Omarchy bar.**

Native Omarchy bar widget and control panel for [**Miru (見る)**](https://github.com/Blizl/miru). Works out of the box on **any standard RGB webcam** (no IR camera required) and adds **Experimental IR** support that layers a dedicated AI anti-spoof model on top of 850nm NIR hardware physics — plus an optional eyes-open attention check, right-click pause, and 1-click test/enroll. *(See measured anti-spoofing limits below.)*

![Miru Omarchy bar widget preview](preview.png)

## Why Miru? (and Security Limitations)

- **Works on standard RGB webcams *and* Experimental IR cameras (`v0.3.0+`):** Defaults to `modality = "auto"` — works out of the box on laptops and desktops without IR hardware (Framework, standard USB webcams like Logitech C922), and automatically uses a supported IR sensor (`GREY`, `Y16`, or `libcamera` monochrome IR) with safe fallback to RGB if no IR sensor is present or the IR emitter is off. Toggle Experimental IR on or off anytime from the bar panel with zero `sudo`.
- **Experimental IR — IR physics + IR PAD model (likely more resistant to spoofing than IR-only tools like Howdy / Gaze):** Most Linux IR unlockers such as Howdy or Gaze rely purely on IR camera physics (backlit OLED/LCD screens emit little 850nm NIR and appear dark) without running a presentation-attack detection model against IR-reflective printed photos or 3D masks. Miru layers a dedicated local IR PAD model (`convnext_tiny_ir_liveness.onnx`, ~14 ms CPU) on top of 850nm NIR physics — giving both hardware screen-blackout physics (`0.00%` acceptance on pitch-black NIR screen simulation) and software print/mask detection (`0.42%` 3D mask, `3.45%` printed photo on held-out monochrome spoof stress tests; `0.00%` false rejections across 800 real 850nm NIR frames in `CBSR-NIR-Face`). **Experimental caveat:** public non-gated physical 850nm spoof datasets do not exist yet (print/mask metrics come from monochrome stress tests rather than physical 850nm spoof captures), so IR support remains labeled **Experimental** while real-world IR hardware testing continues and does not guarantee prevention.
- **RGB presentation-attack detection (with measured limits):** On standard RGB webcams without IR hardware, Miru's 4-model PAD ensemble (`MiniFASNetV2`, `MiniFASNetV1SE`, `ConvNeXt-Tiny INT8`, `DINOv2-Small INT8`, ~43 ms CPU) mitigates printed photo, screen replay, and 3D mask attacks locally on CPU, **but does not guarantee prevention**. In Miru's [pinned ISO/IEC 30107-3 evaluation (`1412180`)](https://github.com/Blizl/miru/blob/14121805d077683b0a604ed43bdae62625e8cf04/README.md#2-anti-spoofing--presentation-attack-detection-isoiec-30107-3-v013-vs-v020), measured spoof acceptance rates (APCER) remain nonzero — `0.42%` mask, `0.43%` print, `4.56%` screen photo (CelebA-Spoof) and `0.00%` eval spoof, `5.54%` laptop video replay (LCC-FASD), with `3.95%`–`4.88%` single-frame false rejection (BPCER). Treat face unlock (RGB or Experimental IR) as convenience authentication rather than a substitute for a strong password in high-threat environments.
- **Optional eyes-open attention check:** Reduces the risk of accidental unlocks while asleep or looking away (toggleable anytime from the bar panel), without guaranteeing prevention against motivated spoofing.

## Features

- Minimal open-eye (`󰛐`) / slashed-eye (`󰛑`) bar icon; right-click toggles **Active** / **Paused** instantly with zero sudo prompt.
- Minimalist control card (`Miru 見る` + clickable status pill) showing your enrolled **Profile**, active **Camera** mode badge (`RGB` or `IR (Experimental)`), plain-English **Last check** verdict (`Verified`, `Blocked spoof attempt`, `No face matched`, `IR light is off`, `Re-enroll needed`, etc.) with a live **Camera wake / Verify** timing split.
- Unprivileged **Require attention** (`Eyes open & facing screen`) and **IR camera (Experimental)** toggles, plus inline hints when the IR emitter is off or re-enrollment is needed after switching camera modality.
- 1-click **Test unlock** (`miru verify`) and **Enroll / Re-enroll** (`miru-enroll`) split action bar.
- Built-in **Wire lock screen** banner when PAM isn't wired yet (runs `pkexec /usr/bin/miru setup-pam` only on explicit click, announced via `omarchy-shell omarchy.polkit expect`).
- Zero manual passphrase arming — `mirud` is ready immediately after boot and pauses on demand.

## External Dependencies

- **Omarchy Quattro** (`omarchy-shell` / Quickshell)
- [**Miru `v0.3.0`**](https://github.com/Blizl/miru/releases/tag/v0.3.0) installed on the host (`/usr/bin/miru`, `/usr/bin/mirud`, `/usr/bin/miru-enroll`).

### Installing Miru `v0.3.0` (Verified Package — Recommended for Omarchy / Arch)

Download the versioned `v0.3.0` package directly, verify its SHA-256 digest before invoking `pacman`, fetch & verify the pinned 8-model ONNX pack (including the Experimental IR PAD model), and enable `mirud.service` (each step is gated with `&&`, so any failed download or checksum stops before installing or starting anything, and no remote installer script is executed):

```bash
# x86_64
curl -fsSLO https://github.com/Blizl/miru/releases/download/v0.3.0/miru-bin-0.3.0-1-x86_64.pkg.tar.zst && \
  echo "cbf202aa0233116bb9c0f9200e33ef3143b8af888909a49509b8095153a28dc6  miru-bin-0.3.0-1-x86_64.pkg.tar.zst" | sha256sum -c - && \
  sudo pacman -U ./miru-bin-0.3.0-1-x86_64.pkg.tar.zst && \
  sudo /usr/share/miru/fetch-models.sh --dir /var/lib/miru/models && \
  sudo systemctl enable --now mirud.service && \
  miru-enroll --user "$USER"
```

```bash
# Experimental aarch64 (e.g., Snapdragon tablets/laptops)
curl -fsSLO https://github.com/Blizl/miru/releases/download/v0.3.0/miru-bin-0.3.0-1-aarch64.pkg.tar.zst && \
  echo "fea397078ce258eef0eb3787d14aba47de8b082153fbc439b38fcb741ccca3b3  miru-bin-0.3.0-1-aarch64.pkg.tar.zst" | sha256sum -c - && \
  sudo pacman -U ./miru-bin-0.3.0-1-aarch64.pkg.tar.zst && \
  sudo /usr/share/miru/fetch-models.sh --dir /var/lib/miru/models && \
  sudo systemctl enable --now mirud.service && \
  miru-enroll --user "$USER"
```

- **Lock-screen PAM wiring** is opt-in: either run `sudo miru setup-pam` or click **Wire lock screen** inside this plugin.
- **Full verified install, IR benchmarks & source-build guide (pinned commit):** [`Blizl/miru` README (`1412180`)](https://github.com/Blizl/miru/blob/14121805d077683b0a604ed43bdae62625e8cf04/README.md#installing--building) · [`benchmarks/HISTORY.md` (`1412180`)](https://github.com/Blizl/miru/blob/14121805d077683b0a604ed43bdae62625e8cf04/benchmarks/HISTORY.md#6-experimental-ir--850nm-nir-pad--identity-benchmarks) · [`v0.3.0` `SHA256SUMS.txt`](https://github.com/Blizl/miru/releases/download/v0.3.0/SHA256SUMS.txt).

## Installation

Install directly from the Omarchy Plugin Marketplace or clone into `~/.config/omarchy/plugins/`:

```bash
git clone https://github.com/Blizl/omarchy-miru ~/.config/omarchy/plugins/io.github.blizl.miru
omarchy plugin validate ~/.config/omarchy/plugins/io.github.blizl.miru
omarchy bar put io.github.blizl.miru --section right
```

## Permissions & Privacy

- Normal operation (`miru status --json`, `miru verify`, `miru pause`, `miru resume`, `miru attention on|off`, `miru ir on|off`, and `miru-enroll`) runs unprivileged as your own user over `auth.sock` and never modifies system or user configuration automatically.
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

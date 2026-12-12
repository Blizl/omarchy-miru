# omarchy-miru

Native Omarchy bar widget and control panel for [**Miru (見る)**](https://github.com/Blizl/miru) — Class-2 RGB face unlock for Linux with a 4-model ViT-Base anti-spoofing ensemble.

![Miru Omarchy bar widget preview](preview.png)

## Features

- Minimal open-eye (`󰛐`) / slashed-eye (`󰛑`) bar icon; right-click toggles **Active** / **Paused** instantly with zero sudo prompt.
- Minimalist control card (`Miru 見る` + clickable status pill) showing enrolled profile, anti-spoof status, plain-English last check result (`Verified`, `Blocked spoof attempt`, `No face matched`, etc.), and an unprivileged **Require attention** (`Eyes open & facing screen`) toggle.
- 1-click **Test unlock** (`miru verify`) and **Enroll / Re-enroll** (`miru-enroll`) split action bar.
- Built-in **Wire lock screen** banner when PAM isn't wired yet (runs `pkexec /usr/bin/miru setup-pam` only on explicit click, announced via `omarchy-shell omarchy.polkit expect`).
- Zero manual passphrase arming — `mirud` is ready immediately after boot and pauses on demand.

## External Dependencies

- **Omarchy Quattro** (`omarchy-shell` / Quickshell)
- [**Miru `v0.1.3`**](https://github.com/Blizl/miru/releases/tag/v0.1.3) installed on the host (`/usr/bin/miru`, `/usr/bin/mirud`, `/usr/bin/miru-enroll`).

### Installing Miru `v0.1.3` (Verified Package — Recommended for Omarchy / Arch)

Download the versioned `v0.1.3` package directly, verify its SHA-256 digest before invoking `pacman`, fetch & verify the pinned 7-model ONNX pack, and enable `mirud.service` (no remote installer script is executed):

```bash
# x86_64
curl -fsSLO https://github.com/Blizl/miru/releases/download/v0.1.3/miru-bin-0.1.3-1-x86_64.pkg.tar.zst
echo "b125dd501ec112464b2cf5497a5076117b432d0c25436c6f31b3f4ecf849c063  miru-bin-0.1.3-1-x86_64.pkg.tar.zst" | sha256sum -c -
sudo pacman -U ./miru-bin-0.1.3-1-x86_64.pkg.tar.zst

# Fetch & SHA-256-verify the 7 ONNX models, start mirud, and enroll your face
sudo /usr/share/miru/fetch-models.sh --dir /var/lib/miru/models
sudo systemctl enable --now mirud.service
miru-enroll --user "$USER"
```

- **Experimental `aarch64` (e.g., Snapdragon tablets/laptops):** use [`miru-bin-0.1.3-1-aarch64.pkg.tar.zst`](https://github.com/Blizl/miru/releases/download/v0.1.3/miru-bin-0.1.3-1-aarch64.pkg.tar.zst) and verify SHA-256 `1a44686a09174ab0d64048bd12b77ed5a99f231cad396225d339b578211d92c8` before running `sudo pacman -U`.
- **Lock-screen PAM wiring** is opt-in: either run `sudo miru setup-pam` or click **Wire lock screen** inside this plugin.
- **Full verified install & source-build guide (pinned commit):** [`Blizl/miru` README (`cdc324f`)](https://github.com/Blizl/miru/blob/cdc324f64db052e2369ba584a6a52ace52753c7e/README.md#installing--building) · [`v0.1.3` `SHA256SUMS.txt`](https://github.com/Blizl/miru/releases/download/v0.1.3/SHA256SUMS.txt).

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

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
- [**Miru**](https://github.com/Blizl/miru) installed on the host (`/usr/bin/miru`, `/usr/bin/mirud`, `/usr/bin/miru-enroll`). Follow the [Miru install guide](https://github.com/Blizl/miru#install) to install the daemon and ONNX models first.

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

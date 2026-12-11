# omarchy-miru

Native Omarchy bar widget and control panel for [**Miru**](https://github.com/Blizl/miru) (Class-2 RGB face unlock for Linux).

## Features

- Minimal open-eye (`󰛐`) / slashed-eye (`󰛑`) bar icon for **Miru (見る)**; right-click toggles Active/Paused instantly.
- Minimalist control card (`Miru 見る` + live `Active` status badge) showing enrolled profile, anti-spoof status, and plain-English last check result (`Verified`, `Blocked spoof attempt`, etc.).
- Zero manual passphrase arming—`mirud` is ready immediately after boot.
- Split action bar for 1-click **Test unlock** (`miru verify`) and **Enroll / Re-enroll** (`miru-enroll`).

## Install

Requires `miru` (`mirud`, `miru`, `miru-enroll`) installed on the system.

```bash
git clone https://github.com/Blizl/omarchy-miru ~/.config/omarchy/plugins/io.github.blizl.miru
omarchy plugin validate ~/.config/omarchy/plugins/io.github.blizl.miru
omarchy bar put io.github.blizl.miru --section right
```

## License

MIT License — see [LICENSE](LICENSE).

# ferrolys

![vibe coded](https://img.shields.io/badge/vibe%20coded-purple)

a fast, honest, privacy-first minecraft launcher. rust + slint, material design 3, ru/en. linux only for now.

> early development: it installs minecraft files, but can't launch the game yet.

## build

requires rust stable (see `rust-toolchain.toml`) and the usual linux windowing libraries:
pkg-config, libxkbcommon-dev, libxcb-render0-dev, libxcb-shape0-dev, libxcb-xfixes0-dev, libwayland-dev, libfontconfig-dev.

```bash
cargo run --release
```

## status

- [x] install engine: piston-meta, version json, concurrent downloads, assets / libraries / natives
- [ ] v0.1.0: game launch, java, ely.by and offline accounts, loaders
- [ ] v0.2.0: modrinth + horizon

## license

apache-2.0, see [LICENSE](LICENSE) and [NOTICE](NOTICE).
not affiliated with mojang or microsoft. minecraft is a trademark of mojang studios.

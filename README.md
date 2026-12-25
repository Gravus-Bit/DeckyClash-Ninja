<div align="center">
   <img src="./assets/logo.svg" width="400" height="200" alt="Decky Clash">
   <div>
      <img src="https://img.shields.io/github/check-runs/Gravus-Bit/DeckyClash-Ninja/main" alt="Actions">
      <img src="https://img.shields.io/github/v/release/Gravus-Bit/DeckyClash-Ninja" alt="Release">
      <img src="https://img.shields.io/github/downloads/Gravus-Bit/DeckyClash-Ninja/total" alt="Downloads">
      <img src="https://img.shields.io/badge/license-BSD 3--Clause-blue" alt="License">
   </div>
   <p>
      <i>Light-weight Clash/Mihomo proxy client for Steam OS</i>
      <br>
      <i>为 Steam OS 设计的轻量的 Clash/Mihomo 代理客户端</i>
   </p>
   <p>
      <b>EN</b> | <b><a href="./README_CN.md">中文</a></b>
   <p>
</div>

> [!NOTE]
> This is a community fork of [chenx-dust/DeckyClash](https://github.com/chenx-dust/DeckyClash) with the bundled core replaced by [mihomo-ninja](https://github.com/kachetong1314/mihomo-ninja), a Mihomo kernel with added Ninja protocol support.

> [!CAUTION]
> 如果您是中华人民共和国公民或者长期居住在中华人民共和国境内，请在使用前仔细阅读并理解 [免责声明](./README_CN.md#免责声明) 中的内容。下载、安装或使用本项目即表示您同意免责声明中的条款，并承担由此产生的全部责任。

## Features

- ✅ **Full featured:** [Mihomo Ninja](https://github.com/kachetong1314/mihomo-ninja) core included, with added Ninja protocol support on top of Mihomo
- 🚀 **Blazing fast:** optimized frontend and backend
- 📦 **Easy to use:** out of the box, with subscriptions importer and installation guide, etc.
- 🔒 **Focus on security:** random controller password, controllable outside access, etc.
- ⚙️ **Friendly to maintain:** written by Python and Node.js
- 💡 **Keep update:** built-in upgrade tool to keep 3rd-party resources update
- 🌍 **I18n ready:** currently with Chinese (Simplified) and English support

## Screenshots

![Screenshots](./assets/screenshots.png)

## License

This project is licensed by **BSD 3-Clause License**. See more details in [LICENSE](./LICENSE).

## Install

### Prerequisite

Install [Decky Loader](https://github.com/SteamDeckHomebrew/decky-loader)

```sh
curl -L https://github.com/SteamDeckHomebrew/decky-installer/releases/latest/download/install_release.sh | sh
```

### Online Install Script (Recommended)

```sh
curl -fsSL --retry 5 --retry-delay 2 https://raw.githubusercontent.com/Gravus-Bit/DeckyClash-Ninja/main/install.sh | bash
```

The command uses `-f` so `curl` fails on an HTTP error instead of passing an error page to `bash`, and `--retry` automatically retries transient GitHub 5xx responses.

The installation script will download the latest release from Github, as well as necessary third-party resources such as the latest Mihomo Ninja core, recommended Dashboards, and the Geo files required by the core.

The script includes functions to download nightly versions and update third-party resources, which can be viewed through the `-h` parameter:

```sh
curl -fsSL --retry 5 --retry-delay 2 https://raw.githubusercontent.com/Gravus-Bit/DeckyClash-Ninja/main/install.sh | bash -s -- -h
```

### Offline Installer

> [!NOTE]
> This offline installer includes all necessary third-party resources. However, it may not be up-to-date as the online installer.

1. Go to [Latest Release](https://github.com/Gravus-Bit/DeckyClash-Ninja/releases/latest) and download the installer matching the target architecture: `Installer-DeckyClash-linux-amd64.sh` or `Installer-DeckyClash-linux-arm64.sh`. The legacy `Installer-DeckyClash.sh` is the amd64 build.

2. Use any method to send the installer to your target device, e.g. USB, SCP, etc.

3. Grant executable permission to the installer.

   ```sh
   chmod +x Installer-DeckyClash-linux-arm64.sh
   ```

4. Run the installer and follow the instructions.

   ```sh
   ./Installer-DeckyClash-linux-arm64.sh
   ```

## Upgrade

Plugin will automatically check for updates every time you enter the Steam interface. If there is a new version, a toast will be shown. The plugin is updated from this repository, and the core follows the latest [kachetong1314/mihomo-ninja](https://github.com/kachetong1314/mihomo-ninja) release.

### Upgrading from the original Decky Clash

To switch from the upstream [chenx-dust/DeckyClash](https://github.com/chenx-dust/DeckyClash) to this fork for the first time, run the online install script again in a terminal. It uses the same `DeckyClash` plugin directory as the original, replacing the plugin and the `mihomo` core while keeping subscriptions, settings, and other data by default:

```sh
curl -fsSL --retry 5 --retry-delay 2 https://raw.githubusercontent.com/Gravus-Bit/DeckyClash-Ninja/main/install.sh | bash
```

For an unattended upgrade, add `--yes`:

```sh
curl -fsSL --retry 5 --retry-delay 2 https://raw.githubusercontent.com/Gravus-Bit/DeckyClash-Ninja/main/install.sh | bash -s -- --yes
```

> [!NOTE]
> After upgrading, the plugin is displayed as **Decky Clash Ninja**. The original plugin's built-in update check still points to the upstream repository, so the first switch requires running the install script manually. After that, built-in updates will come from this repository.
>
> Do not add `--clean` for a normal upgrade, as it deletes plugin data, settings, and logs. If you previously set a custom User-Agent, clear it in the plugin settings so the Ninja request headers can be used.

### Built-in upgrade

1. Enter the Quick Access Menu and select **Decky Clash Ninja**.
2. Find the **Version** column and click the **Manage Upgrades** button.
3. The program will automatically check for updates, and the **Latest Version** row will display.
4. If **Latest Version** and **Installed Version** are different, an upgrade button will be shown, click to start.

### Full upgrade

(Same as the [installation](#install) step)

### Upgrade Third-Party Resources

Use built-in upgrade or execute the following command:

```sh
curl -fsSL --retry 5 --retry-delay 2 https://raw.githubusercontent.com/Gravus-Bit/DeckyClash-Ninja/main/install.sh | bash -s -- --without-plugin --without-restart --yes
```

## Uninstall

> [!CAUTION]
> The script uninstalls Decky Clash, which will delete all files, including settings, subscriptions, downloaded Dashboards, etc. Please use with caution.

```sh
curl -fsSL --retry 5 --retry-delay 2 https://raw.githubusercontent.com/Gravus-Bit/DeckyClash-Ninja/main/install.sh | bash -s -- --clean-uninstall
```

After removing the files, the script restarts Decky Loader so the loaded plugin is removed from the menu. If the old entry is still visible after a few seconds, reopen the quick access menu or run `sudo systemctl restart plugin_loader.service` manually.

## Frequently Asked Questions

See [FAQ.md](./docs/FAQ.md#frequently-asked-questions) for details.

## Development Guide

See [DEV_GUIDE.md](./docs/DEV_GUIDE.md) for details.

## Acknowledge

- [kachetong1314/mihomo-ninja](https://github.com/kachetong1314/mihomo-ninja): the Mihomo kernel with added Ninja protocol support, used by Decky Clash Ninja.
- [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo): the upstream Mihomo kernel.
- [chenx-dust/DeckyClash](https://github.com/chenx-dust/DeckyClash): the upstream Decky Clash plugin this fork is based on.
- [ruamel-yaml](https://sourceforge.net/projects/ruamel-yaml/): Decky Clash uses ruamel-yaml as its YAML processor.
- [YukiCoco/ToMoon](https://github.com/YukiCoco/ToMoon): Decky Clash is inspired by To Moon.

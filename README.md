# Antigravity 2.0 中文补丁（稳定增强版）

[English version](#english-version)

这是一个面向 macOS 的 Antigravity 2.0 中文补丁。它通过 `LaunchAgent` 监控官方应用更新，在 `app.asar` 被覆盖后自动重新注入本地中文词典。

本维护分支在原有汉化能力上补充了安装检查、固定版本依赖、并发保护、原文件备份、失败回滚和安装后校验。汉化运行时只使用仓库内的静态词典，不会把界面文本发送到在线翻译服务。

> 本项目基于 [owenchu1991/antigravity-zh-cn](https://github.com/owenchu1991/antigravity-zh-cn) 继续维护，保留原提交历史、版权声明和 MIT 许可证。

## 主要改进

- 动态界面兜底：使用 `MutationObserver` 处理 React 后续渲染的文本和输入框占位符。
- 安全替换：打包完成并校验后才替换 `app.asar`，失败时自动恢复备份。
- 温和退出：先请求 Antigravity 正常退出，不再直接强制杀进程。
- 离线重打补丁：安装时一次性准备固定版本的 ASAR 工具，后续自动修补无需再次下载。
- 精确版本识别：使用载荷 SHA-256 标记判断补丁版本，更新词条后可从原始备份安全重建。
- 防止重复运行：使用进程锁和独立临时目录，避免多个修补任务互相覆盖。
- 即时卸载：存在备份时，卸载脚本会直接恢复安装补丁前的 `app.asar`。

## 使用要求

- macOS
- Antigravity 安装在 `/Applications/Antigravity.app`
- Node.js 10.12 或更高版本，以及 npm
- 首次安装时可访问 npm；后续自动修补可离线运行

项目使用兼容 Node.js 10.12+ 的 `@electron/asar@3.4.1`。Electron 官方最新版 ASAR 目前要求 Node.js 22.12+，因此这里固定在兼容版本，避免旧版 macOS 开发环境无法安装。

## 安装

在仓库任意位置运行安装脚本即可，脚本不依赖当前工作目录：

```bash
./install.sh
```

安装完成后会立即执行一次检查，并每 5 分钟兜底检查一次。官方升级覆盖 `app.asar` 后，目录监控也会立即触发修补。

## 日志与排查

日志文件位于：

```text
~/.antigravity_chinese_patch/autopatch.log
~/.antigravity_chinese_patch/autopatch.error.log
```

手动触发一次修补：

```bash
launchctl kickstart -k "gui/$(id -u)/com.antigravity.autopatch"
```

更新本仓库代码后，重新运行 `./install.sh` 即可更新本地补丁文件和后台任务。新版载荷会使用保存的未汉化备份重新生成，不会在旧补丁上重复追加。

## 卸载

```bash
./uninstall.sh
```

如果新版脚本已经成功执行过一次修补，卸载时会恢复最近一次保存的未汉化 `app.asar`。旧版本没有生成备份时，界面会在 Antigravity 下次官方更新后恢复。

## 项目结构

```text
src/patch_payload.js       唯一的汉化载荷源码
scripts/auto_patch.sh      后台修补与回滚逻辑
install.sh                 依赖检查和 LaunchAgent 安装
uninstall.sh               后台任务卸载和原文件恢复
```

## 效果截图

<img width="2018" height="1338" alt="Antigravity 中文界面" src="https://github.com/user-attachments/assets/e3adce73-a8cd-40e4-bcd2-3f654acbcb52" />
<img width="1316" height="526" alt="Antigravity 中文设置" src="https://github.com/user-attachments/assets/4e611486-acab-47d6-89ad-3ec0f8c75e31" />

---

<h2 id="english-version">English Version</h2>

This is a persistent Chinese localization patch for Antigravity 2.0 on macOS. A user `LaunchAgent` monitors official updates and reapplies the local translation payload when `app.asar` is replaced.

This maintained variant adds prerequisite checks, a pinned ASAR tool, concurrency protection, backups, rollback, and post-install verification. Runtime translation uses only the static dictionary in this repository; UI text is not sent to an online translation service.

### Requirements

- macOS
- Antigravity at `/Applications/Antigravity.app`
- Node.js 10.12 or later and npm
- Network access during the first installation only

### Install

```bash
./install.sh
```

### Logs

```text
~/.antigravity_chinese_patch/autopatch.log
~/.antigravity_chinese_patch/autopatch.error.log
```

### Uninstall

```bash
./uninstall.sh
```

When a backup is available, uninstalling restores the most recent unpatched `app.asar` immediately.

## License and attribution

Based on [owenchu1991/antigravity-zh-cn](https://github.com/owenchu1991/antigravity-zh-cn). The original copyright notice and commit history are retained. Distributed under the [MIT License](LICENSE).

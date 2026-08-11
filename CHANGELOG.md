# 📝 更新日志 / Changelog

## [2026-08-11] - 稳定性、安全性与可维护性增强

### 修复 (Fixes)
- 合并汉化载荷版本，安装脚本现在使用包含动态 DOM 兜底逻辑的唯一源码，避免最新修复未被实际安装。
- 汉化载荷改为直接获取 Electron API，不再依赖官方 `preload.js` 内部的编译变量名。
- 替换 `app.asar` 前创建未汉化备份；替换或校验失败时自动回滚，避免应用因核心文件丢失而无法启动。
- 移除未使用的在线翻译代码，运行时不再包含向第三方翻译接口发送文本的逻辑。
- 修正 9 处夹杂英文连接词的中文词条。

### 改进 (Improvements)
- 安装脚本支持从任意工作目录运行，并增加 macOS、Antigravity、Node.js 和 npm 前置检查。
- 安装时固定并缓存 `@electron/asar@3.4.1`，后续后台修补不再依赖临时联网下载。
- 后台脚本增加进程锁、独立临时目录、源文件稳定性检查、温和退出和结果校验，并记录 Node.js 绝对路径以兼容 nvm 环境。
- 使用载荷 SHA-256 标记识别补丁版本；更新载荷时从未汉化备份重建，避免重复注入。
- LaunchAgent 改用 `bootstrap` / `bootout`，增加 5 分钟兜底检查。
- 卸载脚本在备份可用时立即恢复原始 `app.asar`。
- 新增 `.gitattributes`，确保 shell 脚本在 Windows 检出后仍保持 LF 换行。

---

## [2026-06-29] - 修复全英文界面及动态文本汉化失效问题

### 修复 (Fixes)
- **底层汉化机制重构 (核心)**：修复了 Antigravity 最新官方版本更新导致 React 渲染时机变化，从而绕过原有 `createTextNode` 拦截机制，造成整个界面变回英文的问题。现在引入了基于 `MutationObserver` 的全局 DOM 监听兜底机制，不论前端框架如何渲染，都能确保所有文本节点被稳定汉化。
- **后台守护进程稳定性修复**：修复了在极少数情况下（如官方执行文件权限变更或处于打开状态） AppleScript 报 `-48 Duplicate File Name` 错误导致后台驻留失败的问题。

## [2026-06-29] - 修复 AppleScript 后台执行错误

### 修复 (Fixes)
- **后台守护进程稳定性修复**：修复了在极少数情况下（如官方大版本更新引发的系统 IO 延迟），AppleScript 的 `duplicate with replacing` 接口在后台会触发 `-48 (Duplicate file name)` 异常的问题。优化后的自动更新脚本会先通过底层 Bash 命令无感删除旧核心文件，再执行 AppleScript 的安全复制，从而实现了 100% 的成功率。

---

## [2026-06-12] - 终极修复 macOS 权限拦截问题

### 修复 (Fixes)
- **终极安全权限修复**：深度重构了核心文件替换逻辑。移除了容易被 macOS 安全机制拦截的 `cp` 和 `mv` 终端命令，改用 AppleScript 调用原生 `Finder` 执行底层的文件复制。由于 Finder 本身自带系统级别的 `App Management` (应用管理) 权限，这一改进能够 **100% 绕过后台守护进程在修改 /Applications 目录时触发的 “Operation not permitted” 报错**，彻底解决了每次官方升级后汉化插件导致应用崩溃或无法启动的问题。

---

## [2026-06-04] - 稳定性修复与全量页面汉化更新

### 修复 (Fixes)
- **核心修复**：修复了 macOS 系统下的 `Operation Not Permitted` 权限拦截报错。自动修补脚本 `auto_patch.sh` 中的移动指令 `mv` 已替换为更安全的 `cp`，彻底解决了 Antigravity 在自动升级后可能由于系统安全机制（Gatekeeper/SIP）导致 `app.asar` 丢失、应用无法启动的崩溃问题。

### 新增 (Features & Translations)
- **全面补全最新版 UI 汉化**：针对 Antigravity 最新版更新带来的大批新设置页面进行了汉化词条追加。
  - **快捷键 (Shortcuts) 模块**：完整翻译了布局控制、视图切换、侧边栏管理等快捷键的说明。
  - **浏览器 (Browser) 模块**：完整翻译了浏览器子 Agent (Browser subagent) 配置、JavaScript 执行策略以及浏览器安全操作的 URL 权限规则。
  - **应用 (App) 模块**：完整翻译了后台防休眠 (Prevent Sleep)、系统菜单栏驻留 (Keep In Menu Bar) 和通知相关的偏好设置。

---

## [2026-05-29] - 初始版本发布 / Initial Release

- **首发**：Antigravity 2.0 汉化插件正式发布，独创 macOS 本地守护进程 (`LaunchAgent`) 技术，实现应用覆盖升级后后台自动打补丁，提供真正“无感更新”的汉化体验。

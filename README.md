# 轻触（TapHTTP）

一款为 **原生鸿蒙（HarmonyOS NEXT / API 13+）** 打造的极简 HTTP 快捷请求工具。

> **关于本项目**
> 本软件为个人自用开发。由于原生鸿蒙生态中暂时缺少能够一键模拟发起自定义网络请求的同类原生工具，因此参考并致敬了优秀的开源 Android 项目 [Waboodoo/HTTP-Shortcuts](https://github.com/Waboodoo/HTTP-Shortcuts) 的核心设计思路，使用 **纯 ArkTS + ArkUI Stage 模型** 从零原生编写，并在界面、桌面卡片与交互体验上深度贴合原生鸿蒙设计规范。

## 核心特性

- **原生鸿蒙风格界面**：大圆角分组卡片、深浅色自适应、克制低噪渐变色板、极简两级编辑表单。
- **完整 HTTP 请求能力**：基于 `@kit.RemoteCommunicationKit` (RCP)，支持 `GET / POST / PUT / PATCH / DELETE / HEAD / OPTIONS`、Headers、Query 参数、JSON / Form / Raw 请求体、Basic / Bearer 身份认证、超时与重定向控制。
- **原生鸿蒙 1×2 桌面按钮卡片**：支持在桌面一键后台静默发送 HTTP 请求，具备即刻按压动效、触感震动与图标位状态回显（转圈 → 绿 ✓ / 红 × → 自动复原），零多余文字干扰。
- **丰富图标生态**：
  - 内置 260 个精选高频矢量图标；
  - 接入 **Iconify 在线图标库（20 万+ 免费矢量图标）**，支持中英文搜索（如搜「电梯」「空调」「窗帘」等）并一键下载 SVG 离线保存；
  - 支持从手机相册或本地文件自定义上传图标，且与桌面卡片实时同步。
- **效率工具**：分组管理（支持长按重命名/删除、支持不分组）、执行历史与 JSON 格式化查看、cURL 双向导入导出、兼容 Android 原版 `HTTP-Shortcuts` JSON 配置导入、接入小艺 `Intents Kit` 意图框架。

## 下载与安装（自签）

- 可直接前往本仓库的 **[Releases](../../releases)** 页面下载最新编译好的未签名包 `TapHTTP-Harmony-unsigned.hap`，使用自签工具（如 HoKit 等）签名后安装到 HarmonyOS NEXT 设备。
- 本仓库已配置 GitHub Actions（`.github/workflows/build-hap.yml`），推送代码或发布 `v*` 标签时会在云端自动编译输出未签名 `.hap`，无需本地安装 DevEco Studio。

## 本地编译（可选）

使用 **DevEco Studio 5.0.1+（HarmonyOS SDK API 13+）** 打开本项目根目录，配置自动签名后运行 `entry` 模块即可。

## 致谢

- 灵感与功能参考：[Waboodoo/HTTP-Shortcuts](https://github.com/Waboodoo/HTTP-Shortcuts)
- 开源矢量图标：[Lucide Icons](https://lucide.dev/) & [Iconify](https://iconify.design/)

<div align="center">
  <img src="assets/logo.png" alt="logo" width="128" height="128" />
  <h1>上海火车站自动续电</h1>
  <p>按摩椅充电延时任务自动续期工具 · Flutter 全平台客户端</p>

  <a href="https://github.com/maplerehub/shhcz_xd/releases"><img alt="release" src="https://img.shields.io/github/v/release/maplerehub/shhcz_xd?style=flat-square" /></a>
  <a href="https://github.com/maplerehub/shhcz_xd/actions/workflows/release.yml"><img alt="release workflow" src="https://img.shields.io/github/actions/workflow/status/maplerehub/shhcz_xd/release.yml?label=release&style=flat-square" /></a>
  <a href="LICENSE"><img alt="license" src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" /></a>
  <img alt="platforms" src="https://img.shields.io/badge/platform-Android%20%7C%20Windows%20%7C%20Linux%20%7C%20macOS%20%7C%20iOS%20%7C%20Web-green?style=flat-square" />
</div>

---

## 功能

- **状态总览**：令牌有效性/剩余时间实时倒计时、当前充电会话（设备、位置、到期时间、剩余分钟）、当前延时任务、自动续电运行状态，支持下拉刷新
- **续电**：选择座椅、一键拉取延时任务、自定义 delayTime 分钟数、"延长一次"手动延时、自动续电循环（定次/无限 + 间隔秒数）、实时滚动日志（成功 ✓ / 失败 ✗ + HTTP 状态码）
- **座椅库**：添加（手动粘贴 dac 或二维码链接自动解析）、移动端扫码添加、设为当前、删除；内置默认座椅"上海火车站 ARM8"
- **统计分析**：总调用/成功/失败次数、累计延长分钟数、今日次数、最近 500 条持久化历史记录
- **设置**：令牌管理（直接粘贴 JWT / 微信 code 在线兑换）、UI 风格（Material 3 / MIUI X 双主题）、主题模式、动态取色 + 种子色、Windows 窗口材质（亚克力/云母/Tabbed）、全局背景图（透明度/高斯模糊/缩放/平铺/对齐/遮罩）、续电默认参数
- 全部状态本地持久化（shared_preferences），无需本地后端，直连云端 API

## 界面结构

| 页面 | 说明 |
| --- | --- |
| 状态 | 令牌卡片 / 充电会话卡片 / 任务卡片 / 引擎状态卡片 |
| 续电 | 座椅选择、任务拉取、单次延长、自动循环控制、运行日志 |
| 座椅 | 座椅列表管理、手动添加、扫码添加（移动端） |
| 分析 | 统计卡片、历史记录、清空 |
| 设置 | 令牌 / 外观 / 窗口材质（Windows）/ 背景图 / 默认参数 / 关于 |

手机端使用底部 NavigationBar，桌面/宽屏自动切换为 NavigationRail。

## API 原理简述

应用直连 `https://cloud.veryxiang.com`（微信小程序同源接口），无本地后端：

1. **换 token**：`POST /v2/customer-manager/wechat/login-session`，微信 OAuth `code` + 座椅 `dac` → JWT（有效期 2 小时，本地 base64url 解 payload 取 `exp` 判过期）
2. **拉任务**：`GET /v2/adv-task-manager/customer/task-pull?bonusTypeCode=CHARGE` → `taskId`
3. **延时**：`PUT /v2/adv-task-manager/customer/task-finish-delay/{taskId}`，body 带 `delayTime` 分钟数，每次成功充电结束时间相应延后
4. **会话**：`GET /v2/charge/charge-sessions/active`（404 = 无会话）
5. **探活**：`GET /v2/adv-task-manager/customer/vipuser`（401/403 = token 过期）

座椅二维码形如 `https://cloud.veryxiang.com/webapp/m3/index.html?state=SHANGHAIRAILWAY-ARM8-...`，query 参数 `state` 即座椅 `dac`。

## 下载与安装

到 [Releases](https://github.com/maplerehub/shhcz_xd/releases) 页面下载对应平台产物：

| 平台 | 文件 | 安装说明 |
| --- | --- | --- |
| Windows x64 | `shhcz_xd-windows-x64.zip` | 解压后运行 `shhcz_xd.exe` |
| Android 64 位 | `shhcz_xd-android-arm64-v8a-64bit.apk` | 大多数现代手机，直接安装 |
| Android 32 位 | `shhcz_xd-android-armeabi-v7a-32bit.apk` | 老旧设备 |
| Android x86_64 | `shhcz_xd-android-x86_64.apk` | 模拟器/x86 设备 |
| Android 全架构 | `shhcz_xd-android-universal.apk` | 不确定架构时选它（体积更大） |
| Android（商店用） | `shhcz_xd-android.aab` | Play / 各商店上传格式 |
| Linux x64 | `shhcz_xd-linux-x64.tar.gz` | 解压后运行 `shhcz_xd` |
| macOS | `shhcz_xd-macos.zip` | 未签名，需在"系统设置 → 隐私与安全性"中放行 |
| iOS | `shhcz_xd-ios-no-codesign.zip` | 未签名，需自行重签名（如 AltStore/Sideloadly）安装 |
| Web | `shhcz_xd-web.zip` | 解压部署到任意静态服务器 |

## 使用步骤

1. **准备令牌**（二选一）：
   - 打开「设置 → 令牌」直接粘贴完整 JWT；或
   - 粘贴微信 OAuth `code`（抓包微信小程序登录请求获得），点"兑换令牌"，自动调 login-session 换取 JWT（使用当前座椅的 dac）
2. **添加座椅**（可选）：「座椅」页手动粘贴二维码链接（自动解析 dac），或移动端点扫码图标对准座椅二维码
3. **续电**：「续电」页先"拉取任务"，再点"延长一次"；或设置次数/间隔后点"开始"进入自动循环
4. 在「状态」页观察充电会话到期时间是否相应延后，「分析」页查看累计统计

## 从源码构建

环境：Flutter 3.41.x（stable），Android 构建需 JDK 17。

```bash
flutter pub get

# 各平台
flutter run -d windows                    # Windows 调试
flutter build windows --release           # Windows
flutter build apk --release --split-per-abi   # Android 分架构 APK
flutter build appbundle --release         # Android AAB
flutter build linux --release             # Linux
flutter build macos --release             # macOS
flutter build ios --release --no-codesign # iOS（不签名）
flutter build web --release               # Web

# 检查
flutter analyze
flutter test
```

> Android 发布构建默认启用 R8 压缩与资源裁剪；本地无 `android/key.properties` 时自动回退 debug 签名，不会构建失败。

## GitHub Actions 自动发版

- `release-please.yml`：推送到 `main` 后基于 [conventional commits](https://www.conventionalcommits.org/) 自动维护 Release PR（汇总变更、生成 CHANGELOG、bump `pubspec.yaml` 版本）；合并后产出 GitHub Release 并调用发布工作流
- `release.yml`：矩阵并行构建 Windows/Android/Linux/macOS/iOS/Web 全平台产物并上传到 Release；也可手动 dispatch（可选指定 tag）

### Android 签名 Secrets 配置

在仓库 **Settings → Secrets and variables → Actions** 添加以下 4 个 secret，发布构建即自动使用正式签名；不配置则回退 debug 签名：

| Secret | 内容 | 获取方式 |
| --- | --- | --- |
| `KEYSTORE_BASE64` | keystore 文件的 Base64 | `base64 -w0 upload-keystore.jks`（Windows PowerShell：`[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))`） |
| `KEYSTORE_PASSWORD` | keystore 密码 | 创建 keystore 时设置 |
| `KEY_ALIAS` | 密钥别名 | `keytool -list -keystore upload-keystore.jks` 查看 |
| `KEY_PASSWORD` | 密钥密码 | 创建 key 时设置 |

生成新 keystore：

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## 已知问题说明

- **Windows 控制台 `Failed to update ui::AXTree` 报错**：Flutter 框架已知 bug（[flutter/flutter#182444](https://github.com/flutter/flutter/issues/182444)，Windows 上 `ListView + Tooltip` 悬停触发无障碍语义树更新异常），仅影响辅助功能语义、不影响功能。本应用已在 Windows 端将 Tooltip 改为 manual 触发以规避（tooltip 文本仍保留在语义树中）。

## 免责声明

本项目仅供学习与技术研究自用，与云端服务提供方无任何关联。请勿用于任何商业用途或违反服务条款的行为；使用本工具产生的一切后果由使用者自行承担。

## License

MIT

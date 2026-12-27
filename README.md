# 🍅 番茄钟 (Pomodoro) — iOS App

用 SwiftUI 写的原生 iOS 番茄钟，支持 iOS 17 及以上版本，适配 iPhone 和 iPad。

## 功能

- **三种模式**：专注 / 短休息 / 长休息，每完成 N 个番茄后自动进入长休息
- **计时准确**：按“结束时间点”计算剩余时间，切到后台、锁屏或 App 被系统杀掉后都不会跑偏，重新打开会接着算
- **本地通知**：计时结束时推送提醒，App 在后台也能收到
- **当前任务**：可以写下这一轮要做的事，会跟着专注记录一起保存
- **统计**：今日番茄数、专注分钟数、连续天数、累计时长、近 7 天柱状图（Swift Charts）、每日目标进度、历史记录（左滑删除）
- **设置**：各模式时长、长休息间隔、每日目标、自动开始下一阶段、触感反馈、计时时屏幕常亮
- **体验**：背景颜色随模式变化、圆环进度动画、切换模式时二次确认

## 在 Windows 上获取 `.ipa` 安装包并装到 iPhone（无需 Mac）

本项目已内置 GitHub Actions 云端打包配置（`.github/workflows/build-ipa.yml`）：

1. 在 GitHub 新建一个仓库（公开仓库可完全免费使用云端 macOS 编译），把整个项目（**包含 `.github` 文件夹**）上传到 `main` 分支。
2. 打开仓库顶部的 **Actions** 标签页，等待 `Build iOS IPA` 运行完成（约 1~2 分钟）。
3. 在仓库右侧 **Releases**（或该次 Action 底部的 **Artifacts**）下载编译好的 **`Pomodoro.ipa`**。
4. 在 Windows 电脑上下载安装 [Sideloadly](https://sideloadly.io/)（需同时安装非微软商店版 iTunes 和 iCloud）：
   - 用数据线连接 iPhone 到电脑，在手机上点击“信任此电脑”
   - 把 `Pomodoro.ipa` 拖进 Sideloadly，输入你的 Apple ID（免费账号即可），点击 **Start** 安装
   - 首次安装后在 iPhone 打开 **设置 → 通用 → VPN 与设备管理**，信任你的开发者证书；若为 iOS 16+，还需在 **设置 → 隐私与安全性 → 开发者模式** 中开启开发者模式。

## 在 Mac 上用 Xcode 运行

> 需要一台装了 **Xcode 16 或更新版本** 的 Mac。

1. 把整个 `Pomodoro` 文件夹拷到 Mac 上
2. 双击打开 `Pomodoro.xcodeproj`
3. 选中 `Pomodoro` target → **Signing & Capabilities** → 在 Team 里选你的 Apple ID（免费账号也可以）
   - 如果提示 Bundle ID 冲突，就把 `com.example.pomodoro` 改成你自己的，比如 `com.yourname.pomodoro`
4. 选一个模拟器或连接的 iPhone，按 `⌘R` 运行
5. 第一次启动时允许通知

如果工程打不开（Xcode 版本太旧），可以用备用方案：`brew install xcodegen`，然后在本目录运行 `xcodegen`，重新生成工程。

## 项目结构

```
Pomodoro/
├── Pomodoro.xcodeproj
├── project.yml                  # XcodeGen 备用配置
└── Pomodoro/
    ├── App/PomodoroApp.swift    # 入口，注入依赖
    ├── Models/
    │   ├── TimerMode.swift      # 模式定义（名称、颜色、图标）
    │   ├── TimerSettings.swift  # 用户设置（UserDefaults 持久化）
    │   └── FocusSession.swift   # 专注记录
    ├── Services/
    │   ├── SessionStore.swift   # 记录的存储和统计（JSON 文件）
    │   └── NotificationManager.swift
    ├── ViewModels/
    │   └── PomodoroTimer.swift  # 计时核心逻辑和状态恢复
    ├── Views/
    │   ├── ContentView.swift    # TabView
    │   ├── TimerView.swift      # 计时主界面
    │   ├── ProgressRing.swift   # 圆环进度
    │   ├── StatsView.swift      # 统计
    │   └── SettingsView.swift   # 设置
    └── Assets.xcassets          # App 图标和主题色
```

## 调试小技巧

在“设置”里把专注时长调到 **1 分钟**，就能很快看到完整流程：计时结束 → 通知 → 统计更新 → 自动切换到休息。

## 后续可以扩展

- 灵动岛 / 锁屏实时活动（需要加 Widget Extension，用 ActivityKit）
- 桌面小组件（WidgetKit）
- 白噪音背景音
- iCloud 同步（SwiftData + CloudKit）

# Grow 息屿 · iOS 源码与无签名 `.ipa` 打包指南

本工程使用 **SwiftUI + WKWebView + HealthKit** 封装了 `grow_health_prototype.html`，可在真机上授权读取 **Apple Watch Series 10** 的步数、活动热量、心率、HRV、血氧、呼吸频率、体重与夜间手腕温度。

## 方式一：没有 Mac，使用 GitHub Actions 云端自动打包 `.ipa`（免费）
1. 在 GitHub 新建一个仓库（可设为 Private 私有）。
2. 将本压缩包解压后的全部文件（包含隐藏目录 `.github/workflows/build-ipa.yml`）上传到仓库根目录 `main` 分支。
3. 打开仓库的 **Actions** 标签页，等待 `Build Unsigned iOS IPA` 运行完成（约 2–3 分钟）。
4. 在底部 **Artifacts** 下载 `GrowHealthApp-unsigned-ipa`，解压即可得到 `GrowHealthApp-unsigned.ipa`。
5. 使用你手机上的签名工具（如巨魔 TrollStore、AltStore、Sideloadly 等）直接签名安装。

## 方式二：在 Mac 上用 Xcode 本地编译
1. 安装 XcodeGen：`brew install xcodegen`
2. 在本目录执行 `xcodegen generate` 生成 `GrowHealthApp.xcodeproj`。
3. 用 Xcode 打开工程，在 **Signing & Capabilities** 中填入你的 Apple ID 团队并确认已开启 **HealthKit**，连接 iPhone 即可真机运行。

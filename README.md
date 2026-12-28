# FaceID Sound 1.0

原生 SwiftUI iOS App，支持在本 App 内执行 Face ID 验证，并在验证成功后播放用户导入的自定义音频。

## 功能
- LocalAuthentication Face ID 验证
- 验证成功后播放自定义提示音
- 导入音频、试听、停止、音量调节
- 音频保存在 App Documents，设置保存在 UserDefaults

## 重要限制
普通第三方 iOS App / 自签 IPA 不能监听微信、支付宝、银行 App 等其他 App 的 Face ID 成功回调。本项目不是全局 Face ID 监听器。

## 云端编译
仓库包含 GitHub Actions 工作流 `.github/workflows/build-unsigned-ipa.yml`。提交到 main 后会自动使用 GitHub macOS runner 编译未签名 IPA，并在 Actions Artifacts 中保留 7 天。也可以在 Actions 页面手动运行 **Build unsigned IPA**。

在 iPhone 上打开仓库的 Actions 页面，等待 **Build unsigned IPA** 完成，进入运行记录下载 **FaceIDSound-unsigned-IPA**，解压得到 IPA，再导入全能签，使用你自己的证书签名安装。

不要上传 p12、私钥、证书密码或 Apple ID 密码。签名应在自己的设备上完成。

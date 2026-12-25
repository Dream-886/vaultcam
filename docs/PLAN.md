# 私密相册 + 伪装相机（iOS，自签名，不上架）

## 目标
iOS 原生 App，外壳伪装成普通工具 App；内部独立加密相册 + 普通/加密/黑屏/伪装场景相机。
纯本地存储、不上传服务器、不写系统相册（除用户主动导出）。

## 关键决策
- 平台：iOS 17+，Swift + SwiftUI + AVFoundation + CryptoKit + Keychain + LocalAuthentication
- 分发：Codemagic macOS 构建未签名 IPA，用户本地签名安装；不上 App Store
- 参考开源（只借鉴/用 MIT/BSD 组件，不搬 GPL 代码）：
  - 加密相册结构参考：stingle/stingle-photos-ios（GPL，仅参考结构）、Arctosoft/Valv、hardcore-sushi/DroidFS
  - 可用组件：Yummypets/YPImagePicker（MIT）、ytakzk/Fusuma（MIT）、HaishinKit/HaishinKit.swift（BSD-3）
- iOS 系统限制：相机绿点/橙点不可隐藏；切后台/锁屏相机停止；伪装仅前台界面层伪装

## 解锁方式（全部实现）
1. Face ID / Touch ID（LocalAuthentication）
2. 6 位数字 PIN（可改）
3. 图案解锁（3x3 九宫格）
4. 假密码（诱饵相册：进空相册）
5. 自动锁定（切后台 N 秒后锁定）

## 伪装场景（多做几个）
- 计算器（真实可用的计算器，隐藏手势触发拍摄）
- 锁屏（假时间日期）
- 网页浏览器（假浏览器）
- 图片浏览（伪装成看相册）
- 视频播放（伪装播放器）
- 拼图
- 收款码
- 备忘录/文档
- 钱包/银行卡（可选）

## 相机模式
普通拍照、普通录像、加密拍照、加密录像、自拍普通录像、自拍加密录像、自拍连拍、照片连拍、120/240fps 慢动作、黑屏拍照/录像、伪装场景拍照/录像

## 设置
16:9 照片开关、默认普通/加密录像、强制横屏录制、分辨率 288P/480P/720P/720Px/2K/4K、帧率 30/60/120/240fps、隐藏手势、解锁方式、清除缓存

## 相册
加密照片、加密视频、普通视频、相机、回收站、最近导入、收藏；AES-256-GCM 分块加密、加密缩略图、随机 UUID 文件名、导出临时解密后清理

## 工程结构
```
vaultcam/
  project.yml            # XcodeGen 生成 .xcodeproj
  codemagic.yaml         # 未签名 IPA 构建
  Sources/
    App/VaultCamApp.swift
    Core/               # Keychain / VaultCrypto / VaultStore / AppLockManager
    Camera/             # CameraController 拍照录像/慢动作/加密分段
    Features/Unlock/    # FaceID/TouchID/PIN/图案/诱饵
    Features/Home/      # 伪装工具壳首页
    Features/Gallery/   # 加密相册/回收站/收藏/播放器
    Features/CameraUI/  # 相机界面/模式选择/设置
    Features/Disguise/  # 各伪装场景
    Resources/          # Assets.xcassets / Info.plist
  docs/
  designs/
```

# iOS App（SwiftUI，纯本地）

Apex 排位地图轮换的 iOS 客户端。**不连后端、不需要 API key**：轮换是「有序序列 + 固定时长 + 一个锚点时间」，全部在本地推算。最低支持 **iOS 15**。

设计参考 Kelivo 的 SurfaceLadder（低对比分层 + hairline + 克制的字号阶梯），地图大图作为内容主体。

## 结构

```
ios/
  project.yml                 XcodeGen 工程定义（没有二进制 .xcodeproj）
  Shared/                     主 App 与小组件共用
    Model.swift               地图、配置、轮换计算、格式化
    Theme.swift               明暗色板、字号阶梯、卡片修饰
    SharedConfig.swift        主 App 本地配置、备份与图片缓存
    AppGroups.swift           主 App 与扩展的共享组选择
    WidgetStorage.swift       小组件排程与读取回执
  ApexRotation/               主 App
    ApexRotationApp.swift
    ConfigStore.swift         配置与主题状态
    MainView.swift            主界面
    CalibrationView.swift     校准与设置
  ApexRotationWidgets/        小组件（7 个）
    ApexWidgets.swift         WidgetBundle、时间线与组件配置
    ApexWidgetViews.swift     组件视图与同步提示
  ApexRotationTests/
```

地图素材不复制，直接引用仓库里的 `public/image/*.webp` 和 `*.png`。

## 主界面

- 顶部居中：Apex 图标 + `APEX LEGENDS` 字样
- 左上：校准；右上：明暗切换（带过渡动画，选择持久化）
- 当前地图大图 + 名称 + 剩余时间 + 进度
- 下一张卡片
- 「之后」2–4 行（按屏幕高度自动决定行数）

**主界面固定一屏、不滚动**：hero 吃掉剩余空间，排程行数按屏幕高度在 2/3/4 之间切换，只有校准页可以滚动。

## 小组件（7 个）

| kind | 尺寸 | 内容 |
|---|---|---|
| `small_current` | 小 | 地图大图 + 名称 + 倒计时 |
| `small_countdown` | 小 | 地图大图 + 超大倒计时 |
| `small_next` | 小 | 下一张地图 + 切换时间 |
| `medium_split` | 中 | 左图 + 右侧实色面板（下一张） |
| `medium_dual` | 中 | 整图左右分栏 |
| `large_list` | 大 | 上图 + 下方 3 行排程 |
| `large_overlay` | 大 | 整图 + 底部叠层 |

组件按当前时间和未来 24 小时内的换图时刻生成时间线，最多 60 条。倒计时由系统更新。实际刷新时机由 WidgetKit 调度。

## 数据共享（重要）

主 App 将配置保存在自己的 Application Support 目录，保留 0.1.1 的校准记录。首次启动时，如果没有本地配置，还会尝试从原始共享组迁移 0.1.0 的配置。

主 App 和小组件分别读取两个包的签名权限清单。无法读取时从内嵌描述文件获取候选组。优先选择双方都获授权的 `group.com.apexmap.rotation`，其次按标识符升序尝试其他共同组，并用系统 API 检查可访问性。若两个包都没有可读的权限元数据，只尝试工程默认组。

共享组内的 `com.apexmap.rotation/` 子目录只存放轮换所需的地图标识、时长、锚点、校准标志和版本回执。同组的其他应用也可能访问这些数据。主 App 不从第三方共享组导入配置。

### 重签安装后确认同步

1. 覆盖安装前可在校准页点「复制配置 JSON」并另存备份。签名时保留扩展，主 App 和扩展需要至少一个相同且可访问的 App Group。
2. 首次打开主 App，确认校准有效，再添加桌面小组件。更改地图或顺序后需要再次应用校准。
3. 在「校准 → 小组件同步」查看选中的组和状态。「已写入」表示主 App 写入成功。「小组件已读取当前配置」表示桌面时间线已确认读取该版本，预览不会产生回执。
4. 若一直等待，点「重新同步」并返回桌面。若提示共享组不可用，需检查两边的实际签名权限。没有可用共享组时，主 App 仍能独立使用。

## 在 Windows 上

只能改代码，无法编译。验证靠 CI：

- 修改 iOS 相关文件并推送到 `main` 或更新 PR，或手动运行 [ios.yml](../.github/workflows/ios.yml)
- 先跑模拟器构建 + 单元测试（抓编译错误和算法回归）
- 再产出**无签名 IPA** 作为 artifact

## 在 Mac 上

```bash
brew install xcodegen
cd ios
xcodegen generate
open ApexRotation.xcodeproj
```

## 安装到 iPhone（Windows）

1. 装 iTunes（Apple 官网下载版，不要 Microsoft Store 版）
2. 装 [Sideloadly](https://sideloadly.io/)，USB 连接 iPhone
3. 选择 CI 下载的 `ApexRotation-<版本>-unsigned.ipa`，填 Apple ID，保留小组件扩展并签名安装
4. iPhone「设置 → 通用 → VPN 与设备管理」信任开发者
5. 打开 App，首次进入弹出校准页

免费 Apple ID 的签名 **7 天过期**，到期后重新装一次。

## 已知限制

- **没有通知系统**：不请求通知权限，也没有换图提醒。
- 组件倒计时在 iOS 16+ 用 `Text(timerInterval:)`；iOS 15 用 `Text(结束时间, style: .timer)`。两者都由系统托管走秒，不需要组件刷新；区别是 15 的格式由系统决定（可能没有前导 0）。
- 轮换时长默认 **4 小时 30 分**，在校准页用滚轮按「小时 + 分钟」调整。
- 赛季换图、官方临时改排程后需要重新校准一次。

## 数据来源

Apex Legends Status（网页版使用）。iOS 版不请求该接口，地图名称与素材来自本仓库 `public/image/`。

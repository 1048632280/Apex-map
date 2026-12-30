# Apex Map

Apex Map 是一个支持 iOS 15 及以上版本的 SwiftUI 应用。轮换和倒计时都在设备上计算，无需网络和 API 密钥。

## 校准与查看

1. 首次启动时打开「赛季地图与顺序」，选中本赛季的地图并调整顺序。
2. 点击时间或时长即可展开滚轮，再次点击收起。默认每张地图 4 小时 30 分，时长最小步长 5 分钟。
3. 选择当前地图，设置游戏中的本轮结束时间，点「应用校准」。结束时间可以跨午夜。
4. 首页左上角打开设置，右上角切换深浅主题。首次启动跟随系统，手动选择后会记住主题。
5. 首页展示当前地图、倒计时、起止时间和接下来三场轮换。官方调整排程后需要重新校准。

## 桌面小组件

| 尺寸 | 样式 |
| --- | --- |
| 小号 | 当前地图、极简倒计时 |
| 中号 | 分栏轮换、双地图 |
| 大号 | 轮换时间线、沉浸排程 |

在校准页的「桌面小组件」中可以预览六种样式。预览页左上角独立切换明暗，首页的主题保持不变。未校准时预览会标明「示例」，桌面只显示已保存的真实数据或相应的错误状态。

签名安装时保留 WidgetKit 扩展，并为主应用和扩展授予至少一个相同且可访问的 App Group。两个进程按相同顺序选择可用的共同组，优先使用 `group.com.apexmap.rotation`。主应用将配置保存在 Application Support，并向共享组的 `com.apexmap.rotation/rotation.json` 写入副本。同组应用可以访问这个文件。

扩展只打包六张 480 × 270 缩略图。时间线包含当前时间和未来 12 小时内的换图时刻，至少包含下一次换图，最多 12 条。倒计时与桌面刷新由系统调度。

## 项目结构

- `ApexRotation/` 包含首页、校准、赛季编辑器、组件预览与配置状态。
- `Shared/` 包含地图和轮换模型、主题、配置读写、共享组选择和组件视图。
- `ApexRotationWidgets/` 注册六种小组件并为 WidgetKit 生成时间线。
- `ApexRotationTests/` 验证时间计算、配置读写、预览与桌面的数据来源和 SwiftUI 渲染。
- `../public/image/` 提供主图、缩略图与标题图标。

## 构建

在 macOS 上安装 Xcode 和 XcodeGen，然后从仓库根目录执行以下命令。

```bash
brew install xcodegen
cd ios
xcodegen generate
open ApexRotation.xcodeproj
```

[GitHub Actions](../.github/workflows/ios.yml) 执行模拟器构建和测试，输出 `ApexMap-<版本>-unsigned.ipa` 与 SwiftUI 渲染图。安装到设备前需要签名。

# MoomMover

一个极简 macOS 菜单栏工具：在多屏环境下，通过方向快捷键把当前聚焦窗口移动到指定方向的屏幕，也可以用格子布局快速调整当前窗口大小。

## 快捷键

默认快捷键：

```text
Command + Option + Shift + Left
Command + Option + Shift + Right
Command + Option + Shift + Up
Command + Option + Shift + Down
```

## 构建

```bash
./Scripts/build_app.sh
```

构建产物：

```text
.build/release/MoomMover.app
```

构建脚本直接使用 `xcrun clang` 编译 Objective-C 入口，不依赖 Xcode 工程或 SwiftPM manifest。构建结束后会清理 bundle xattr 并做本地 ad-hoc signing，方便 macOS 记录 Accessibility 授权。

## 使用

1. 双击 `.build/release/MoomMover.app` 启动。
2. 第一次启动时，在 `System Settings > Privacy & Security > Accessibility` 中允许 `MoomMover`。
3. 聚焦任意普通应用窗口。
4. 按对应方向快捷键，窗口会移动到该方向最近的屏幕。

菜单栏中的 `MoomMover` 菜单也提供按方向手动移动、统一设置面板和打开 Accessibility 设置的入口。

## 格子布局

1. 点击菜单栏 `MoomMover` 图标。
2. 选择 `Grid Layout...`。
3. 在 `6 x 4 Grid` 中拖拽选择目标区域，松开鼠标后当前目标窗口会调整到该区域。

格子布局作用在窗口当前所在屏幕，不要求多屏；窗口边缘默认保留 12 px 间距。

## 自定义快捷键

1. 点击菜单栏 `MoomMover` 图标。
2. 选择 `Settings...`。
3. 在设置面板中为 `Left` / `Right` / `Up` / `Down` 分别录制、禁用或恢复默认快捷键。

每个方向可以独立启用或禁用。快捷键会保存到 `NSUserDefaults`，重新启动后继续生效。录制时至少需要一个修饰键，避免和普通输入冲突。

## 实现原则

核心不是模仿 Moom 的完整窗口管理，而是解决原始需求：

- 监听一组可选的方向快捷键。
- 找到当前 focused window。
- 判断窗口当前所在屏幕。
- 按左/右/上/下选择对应方向最近的屏幕。
- 把窗口映射到目标屏幕，并尽量保持相对位置和尺寸。
- 在当前屏幕上按格子选择区域，直接写入窗口的 position 和 size。

窗口移动依赖 macOS Accessibility API；系统窗口、部分全屏窗口、特殊 Electron/游戏窗口可能拒绝移动。

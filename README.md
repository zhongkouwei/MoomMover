# MoomMover

一个极简 macOS 菜单栏工具：在双屏环境下，通过全局快捷键把当前聚焦窗口移动到下一个屏幕。

## 快捷键

默认快捷键：

```text
Control + Option + Command + M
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
4. 按 `Control + Option + Command + M`，窗口会移动到另一个屏幕。

菜单栏中的 `MoomMover` 菜单也提供手动触发、自定义快捷键、重置快捷键和打开 Accessibility 设置的入口。

## 自定义快捷键

1. 点击菜单栏 `MoomMover` 图标。
2. 选择 `Customize Shortcut...`。
3. 在弹出的面板中直接按新的组合键。

快捷键会保存到 `NSUserDefaults`，重新启动后继续生效。录制时至少需要一个修饰键，避免和普通输入冲突。

## 实现原则

核心不是模仿 Moom 的完整窗口管理，而是解决原始需求：

- 监听一个不易冲突的全局快捷键。
- 找到当前 focused window。
- 判断窗口当前所在屏幕。
- 把窗口映射到下一个屏幕，并尽量保持相对位置和尺寸。

窗口移动依赖 macOS Accessibility API；系统窗口、部分全屏窗口、特殊 Electron/游戏窗口可能拒绝移动。

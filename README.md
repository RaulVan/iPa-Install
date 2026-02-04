# IPA Install

macOS 右键一键安装 IPA 到 iPhone/iPad，支持多设备选择。

## 功能特性

- 右键菜单快速操作，无需命令行
- 支持多设备检测和选择
- 支持批量安装到多个设备（按住 Command 多选）
- 自动检测设备名称、型号和 iOS 版本
- 安装进度通知
- 详细日志记录

## 系统要求

- macOS 10.15 或更高版本
- Homebrew（安装脚本会自动安装）
- USB 连接的 iOS 设备

## 安装

```bash
# 克隆或下载本项目
cd iPAInstall

# 运行安装脚本
./install.sh
```

安装脚本会自动：
1. 检查并安装 Homebrew（如未安装）
2. 安装 libimobiledevice 和 ideviceinstaller
3. 创建右键菜单服务「安装 IPA 到 iOS 设备」

## 使用方法

1. 通过 USB 连接 iPhone/iPad 到 Mac
2. 在设备上点击「信任此电脑」（首次连接时）
3. 确保设备已解锁
4. 在 Finder 中找到 `.ipa` 文件
5. 右键点击 → 「快速操作」→ 「安装 IPA 到 iOS 设备」
6. 选择目标设备（支持多选）
7. 等待安装完成

## 截图

右键菜单位置：

```
[右键] → 快速操作 → 安装 IPA 到 iOS 设备
```

## 卸载

```bash
./uninstall.sh
```

## 故障排除

### 右键菜单中没有「安装 IPA 到 iOS 设备」选项

1. 注销 macOS 账户后重新登录
2. 或者运行：`killall Finder`

### 未检测到设备

确保：
- 设备通过 USB 线连接（不支持 WiFi）
- 已在设备上点击「信任此电脑」
- 设备已解锁
- USB 线支持数据传输（非纯充电线）

### 安装失败

常见原因：
- IPA 签名无效或已过期
- 设备未注册到开发者账号
- 存储空间不足

### 查看日志

```bash
cat ~/Library/Logs/iPAInstall.log
```

## 技术实现

- 使用 [libimobiledevice](https://libimobiledevice.org/) 与 iOS 设备通信
- 使用 macOS Automator Quick Action 实现右键菜单集成
- 使用 AppleScript 实现设备选择 UI

## 依赖

- libimobiledevice
- ideviceinstaller
- Homebrew

## 许可证

MIT License

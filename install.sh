#!/bin/bash
# IPA Install 安装脚本
# 自动安装依赖并配置 macOS 右键菜单服务

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="安装 IPA 到 iOS 设备"
SERVICES_DIR="$HOME/Library/Services"
WORKFLOW_PATH="$SERVICES_DIR/$SERVICE_NAME.workflow"

echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║       IPA Install 安装程序             ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"
echo ""

# 检查并安装 Homebrew
install_homebrew() {
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}[*] 正在安装 Homebrew...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        
        # 添加 Homebrew 到 PATH (Apple Silicon)
        if [ -f "/opt/homebrew/bin/brew" ]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi
    else
        echo -e "${GREEN}[✓] Homebrew 已安装${NC}"
    fi
}

# 安装 libimobiledevice
install_dependencies() {
    echo -e "${YELLOW}[*] 检查 libimobiledevice...${NC}"
    
    if ! command -v idevice_id &> /dev/null || ! command -v ideviceinstaller &> /dev/null; then
        echo -e "${YELLOW}[*] 正在安装 libimobiledevice 和 ideviceinstaller...${NC}"
        brew install libimobiledevice ideviceinstaller
    fi
    
    echo -e "${GREEN}[✓] libimobiledevice 已安装${NC}"
}

# 创建 Quick Action
create_quick_action() {
    echo -e "${YELLOW}[*] 创建右键菜单服务...${NC}"
    
    # 确保 Services 目录存在
    mkdir -p "$SERVICES_DIR"
    
    # 删除旧的工作流（如果存在）
    if [ -d "$WORKFLOW_PATH" ]; then
        rm -rf "$WORKFLOW_PATH"
    fi
    
    # 创建工作流目录结构
    mkdir -p "$WORKFLOW_PATH/Contents"
    
    # 获取脚本路径
    local script_path="$SCRIPT_DIR/ipa-install.sh"
    
    # 获取 brew 路径
    local brew_prefix
    if [ -f "/opt/homebrew/bin/brew" ]; then
        brew_prefix="/opt/homebrew"
    else
        brew_prefix="/usr/local"
    fi
    
    # 创建 document.wflow
    cat > "$WORKFLOW_PATH/Contents/document.wflow" << WFLOW
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>AMApplicationBuild</key>
	<string>521.1</string>
	<key>AMApplicationVersion</key>
	<string>2.10</string>
	<key>AMDocumentVersion</key>
	<string>2</string>
	<key>actions</key>
	<array>
		<dict>
			<key>action</key>
			<dict>
				<key>AMAccepts</key>
				<dict>
					<key>Container</key>
					<string>List</string>
					<key>Optional</key>
					<true/>
					<key>Types</key>
					<array>
						<string>com.apple.cocoa.path</string>
					</array>
				</dict>
				<key>AMActionVersion</key>
				<string>2.0.3</string>
				<key>AMApplication</key>
				<array>
					<string>Automator</string>
				</array>
				<key>AMCategory</key>
				<string>AMCategoryUtilities</string>
				<key>AMIconName</key>
				<string>Automator</string>
				<key>AMName</key>
				<string>Run Shell Script</string>
				<key>AMRequiredResources</key>
				<array/>
				<key>AMTaggingProperties</key>
				<dict/>
				<key>AMTaggingSwitch</key>
				<string>no</string>
				<key>ActionBundlePath</key>
				<string>/System/Library/Automator/Run Shell Script.action</string>
				<key>ActionName</key>
				<string>Run Shell Script</string>
				<key>ActionParameters</key>
				<dict>
					<key>COMMAND_STRING</key>
					<string>export PATH="$brew_prefix/bin:\$PATH"

for f in "\$@"; do
    "$script_path" "\$f"
done</string>
					<key>CheckedForUserDefaultShell</key>
					<true/>
					<key>inputMethod</key>
					<integer>1</integer>
					<key>shell</key>
					<string>/bin/bash</string>
					<key>source</key>
					<string></string>
				</dict>
				<key>BundleIdentifier</key>
				<string>com.apple.Automator.RunShellScript</string>
				<key>CFBundleVersion</key>
				<string>2.0.3</string>
				<key>CanShowSelectedItemsWhenRun</key>
				<false/>
				<key>CanShowWhenRun</key>
				<true/>
				<key>Category</key>
				<array>
					<string>AMCategoryUtilities</string>
				</array>
				<key>Class Name</key>
				<string>RunShellScriptAction</string>
				<key>InputUUID</key>
				<string>$(uuidgen)</string>
				<key>Keywords</key>
				<array>
					<string>Shell</string>
					<string>Script</string>
					<string>Command</string>
					<string>Run</string>
					<string>Unix</string>
				</array>
				<key>OutputUUID</key>
				<string>$(uuidgen)</string>
				<key>UUID</key>
				<string>$(uuidgen)</string>
				<key>UnlocalizedApplications</key>
				<array>
					<string>Automator</string>
				</array>
				<key>arguments</key>
				<dict>
					<key>0</key>
					<dict>
						<key>default value</key>
						<integer>0</integer>
						<key>name</key>
						<string>inputMethod</string>
						<key>required</key>
						<string>0</string>
						<key>type</key>
						<string>0</string>
						<key>uuid</key>
						<string>0</string>
					</dict>
					<key>1</key>
					<dict>
						<key>default value</key>
						<string></string>
						<key>name</key>
						<string>source</string>
						<key>required</key>
						<string>0</string>
						<key>type</key>
						<string>0</string>
						<key>uuid</key>
						<string>1</string>
					</dict>
					<key>2</key>
					<dict>
						<key>default value</key>
						<false/>
						<key>name</key>
						<string>CheckedForUserDefaultShell</string>
						<key>required</key>
						<string>0</string>
						<key>type</key>
						<string>0</string>
						<key>uuid</key>
						<string>2</string>
					</dict>
					<key>3</key>
					<dict>
						<key>default value</key>
						<string></string>
						<key>name</key>
						<string>COMMAND_STRING</string>
						<key>required</key>
						<string>0</string>
						<key>type</key>
						<string>0</string>
						<key>uuid</key>
						<string>3</string>
					</dict>
					<key>4</key>
					<dict>
						<key>default value</key>
						<string>/bin/sh</string>
						<key>name</key>
						<string>shell</string>
						<key>required</key>
						<string>0</string>
						<key>type</key>
						<string>0</string>
						<key>uuid</key>
						<string>4</string>
					</dict>
				</dict>
				<key>isViewVisible</key>
				<integer>1</integer>
				<key>location</key>
				<string>449.500000:305.000000</string>
				<key>nibPath</key>
				<string>/System/Library/Automator/Run Shell Script.action/Contents/Resources/Base.lproj/main.nib</string>
			</dict>
			<key>isViewVisible</key>
			<integer>1</integer>
		</dict>
	</array>
	<key>connectors</key>
	<dict/>
	<key>workflowMetaData</key>
	<dict>
		<key>serviceInputTypeIdentifier</key>
		<string>com.apple.Automator.fileSystemObject</string>
		<key>serviceOutputTypeIdentifier</key>
		<string>com.apple.Automator.nothing</string>
		<key>serviceProcessesInput</key>
		<integer>0</integer>
		<key>workflowTypeIdentifier</key>
		<string>com.apple.Automator.servicesMenu</string>
	</dict>
</dict>
</plist>
WFLOW

    # 创建 Info.plist，指定只对 .ipa 文件显示
    cat > "$WORKFLOW_PATH/Contents/Info.plist" << 'INFOPLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSServices</key>
    <array>
        <dict>
            <key>NSMenuItem</key>
            <dict>
                <key>default</key>
                <string>安装 IPA 到 iOS 设备</string>
            </dict>
            <key>NSMessage</key>
            <string>runWorkflowAsService</string>
            <key>NSRequiredContext</key>
            <dict>
                <key>NSTextContent</key>
                <string>FilePath</string>
            </dict>
            <key>NSSendFileTypes</key>
            <array>
                <string>com.apple.itunes.ipa</string>
                <string>public.data</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
INFOPLIST

    echo -e "${GREEN}[✓] 右键菜单服务已创建${NC}"
}

# 刷新服务
refresh_services() {
    echo -e "${YELLOW}[*] 刷新服务缓存...${NC}"
    /System/Library/CoreServices/pbs -flush 2>/dev/null || true
    killall Finder 2>/dev/null || true
    echo -e "${GREEN}[✓] 服务缓存已刷新${NC}"
}

# 设置脚本可执行权限
setup_permissions() {
    echo -e "${YELLOW}[*] 设置权限...${NC}"
    chmod +x "$SCRIPT_DIR/ipa-install.sh"
    echo -e "${GREEN}[✓] 权限已设置${NC}"
}

# 显示使用说明
show_usage() {
    echo ""
    echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║          安装完成！                    ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BLUE}使用方法:${NC}"
    echo "  1. 在 Finder 中找到 .ipa 文件"
    echo "  2. 右键点击该文件"
    echo "  3. 选择「快速操作」→「安装 IPA 到 iOS 设备」"
    echo "  4. 在弹出的对话框中选择目标设备"
    echo ""
    echo -e "${YELLOW}注意事项:${NC}"
    echo "  • 确保 iOS 设备已通过 USB 连接到 Mac"
    echo "  • 首次连接设备时，需要在设备上点击「信任此电脑」"
    echo "  • 设备需要保持解锁状态"
    echo "  • 如果右键菜单中没有出现该选项，请注销后重新登录"
    echo ""
    echo -e "${BLUE}日志位置:${NC} ~/Library/Logs/iPAInstall.log"
    echo ""
}

# 主函数
main() {
    install_homebrew
    install_dependencies
    setup_permissions
    create_quick_action
    refresh_services
    show_usage
}

main "$@"

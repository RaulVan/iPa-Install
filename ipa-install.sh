#!/bin/bash
# IPA Install Script for macOS
# 支持多设备选择的 IPA 一键安装工具
# 依赖: libimobiledevice (通过 Homebrew 安装)

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$HOME/Library/Logs/iPAInstall.log"

# 日志函数
log() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $1" >> "$LOG_FILE"
}

# 显示通知
notify() {
    local title="$1"
    local message="$2"
    local sound="${3:-default}"
    osascript -e "display notification \"$message\" with title \"$title\" sound name \"$sound\""
}

# 显示错误对话框
show_error() {
    local message="$1"
    log "ERROR: $message"
    # 截断过长消息，移除特殊字符
    local safe_msg=$(echo "$message" | head -c 500 | tr '\n' ' ' | sed 's/"/\\"/g')
    osascript -e "display dialog \"$safe_msg\" with title \"IPA 安装错误\" buttons {\"确定\"} default button 1 with icon stop" 2>/dev/null || true
    exit 1
}

# 显示信息对话框
show_info() {
    local message="$1"
    # 使用 heredoc 避免转义问题
    osascript << EOF
display dialog "$message" with title "IPA 安装" buttons {"确定"} default button 1 with icon note
EOF
}

# 检查依赖
check_dependencies() {
    log "Checking dependencies..."
    
    # 检查 Homebrew
    if ! command -v brew &> /dev/null; then
        show_error "未检测到 Homebrew，请先安装 Homebrew:\n/bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    fi
    
    # 检查 libimobiledevice
    if ! command -v idevice_id &> /dev/null || ! command -v ideviceinstaller &> /dev/null; then
        local install_choice
        install_choice=$(osascript -e 'display dialog "未检测到 libimobiledevice 工具，是否自动安装？" with title "IPA 安装" buttons {"取消", "安装"} default button 2 with icon caution' -e 'button returned of result' 2>/dev/null || echo "取消")
        
        if [ "$install_choice" = "安装" ]; then
            log "Installing libimobiledevice..."
            # 使用 Terminal 安装，让用户看到进度
            osascript <<EOF
tell application "Terminal"
    activate
    do script "brew install libimobiledevice ideviceinstaller && echo '' && echo '安装完成！请重新运行 IPA 安装。' && read -p '按回车键关闭...'"
end tell
EOF
            exit 0
        else
            exit 1
        fi
    fi
    
    log "Dependencies check passed"
}

# 获取已连接的设备列表
get_connected_devices() {
    local devices=()
    local udids
    
    # 获取所有连接设备的 UDID
    udids=$(idevice_id -l 2>/dev/null || true)
    
    if [ -z "$udids" ]; then
        return 1
    fi
    
    while IFS= read -r udid; do
        if [ -n "$udid" ]; then
            devices+=("$udid")
        fi
    done <<< "$udids"
    
    echo "${devices[@]}"
}

# 获取设备信息
get_device_info() {
    local udid="$1"
    local name product_type ios_version
    
    name=$(ideviceinfo -u "$udid" -k DeviceName 2>/dev/null || echo "Unknown")
    product_type=$(ideviceinfo -u "$udid" -k ProductType 2>/dev/null || echo "Unknown")
    ios_version=$(ideviceinfo -u "$udid" -k ProductVersion 2>/dev/null || echo "Unknown")
    
    # 将产品类型转换为友好名称
    local friendly_name
    case "$product_type" in
        iPhone*) friendly_name="iPhone" ;;
        iPad*) friendly_name="iPad" ;;
        iPod*) friendly_name="iPod" ;;
        *) friendly_name="$product_type" ;;
    esac
    
    echo "$name ($friendly_name, iOS $ios_version)"
}

# 显示设备选择对话框（支持多选）
show_device_selector() {
    local -a udids=($@)
    local device_list=""
    local device_names=()
    
    # 构建设备列表
    for udid in "${udids[@]}"; do
        local info=$(get_device_info "$udid")
        device_names+=("$info")
        if [ -n "$device_list" ]; then
            device_list="$device_list, \"$info\""
        else
            device_list="\"$info\""
        fi
    done
    
    log "Showing device selector for ${#udids[@]} devices"
    
    # 如果只有一个设备，询问是否直接安装
    if [ ${#udids[@]} -eq 1 ]; then
        local choice
        choice=$(osascript -e "display dialog \"检测到设备: ${device_names[0]}\n\n是否安装 IPA 到此设备？\" with title \"IPA 安装\" buttons {\"取消\", \"安装\"} default button 2 with icon note" -e 'button returned of result' 2>/dev/null || echo "取消")
        
        if [ "$choice" = "安装" ]; then
            echo "${udids[0]}"
        fi
        return
    fi
    
    # 多设备选择
    local selected
    local tmp_script=$(mktemp)
    cat > "$tmp_script" << APPLESCRIPT
set deviceList to {$device_list}
set selectedDevices to choose from list deviceList with title "IPA 安装" with prompt "选择要安装的设备（按住 Command 可多选）:" with multiple selections allowed
if selectedDevices is false then
    return ""
else
    set AppleScript's text item delimiters to "|"
    return selectedDevices as text
end if
APPLESCRIPT
    selected=$(osascript "$tmp_script")
    rm -f "$tmp_script"
    
    if [ -z "$selected" ]; then
        return
    fi
    
    # 将选择的设备名称转换回 UDID
    local selected_udids=()
    IFS='|' read -ra selected_names <<< "$selected"
    
    for selected_name in "${selected_names[@]}"; do
        for i in "${!device_names[@]}"; do
            if [ "${device_names[$i]}" = "$selected_name" ]; then
                selected_udids+=("${udids[$i]}")
                break
            fi
        done
    done
    
    echo "${selected_udids[@]}"
}

# 安装 IPA 到指定设备
install_ipa() {
    local ipa_path="$1"
    local udid="$2"
    local device_name
    
    device_name=$(get_device_info "$udid")
    log "Installing $ipa_path to $device_name ($udid)"
    
    # 显示进度通知
    notify "IPA 安装" "正在安装到 $device_name..." "Submarine"
    
    # 执行安装
    local output
    local exit_code
    
    output=$(ideviceinstaller -u "$udid" install "$ipa_path" 2>&1) && exit_code=0 || exit_code=$?
    
    log "Installation output: $output"
    log "Exit code: $exit_code"
    
    if [ $exit_code -eq 0 ]; then
        return 0
    else
        echo "$output"
        return 1
    fi
}

# 主函数
main() {
    local ipa_path="$1"
    
    log "=========================================="
    log "IPA Install started"
    log "IPA path: $ipa_path"
    
    # 验证参数
    if [ -z "$ipa_path" ]; then
        show_error "请提供 IPA 文件路径"
    fi
    
    # 检查文件是否存在
    if [ ! -f "$ipa_path" ]; then
        show_error "文件不存在: $ipa_path"
    fi
    
    # 检查文件扩展名
    if [[ ! "$ipa_path" =~ \.ipa$ ]]; then
        show_error "文件不是 IPA 格式: $ipa_path"
    fi
    
    # 检查依赖
    check_dependencies
    
    # 获取连接的设备
    local devices
    devices=$(get_connected_devices)
    
    if [ -z "$devices" ]; then
        show_error "未检测到已连接的 iOS 设备\n\n请确保:\n1. 设备已通过 USB 连接\n2. 已在设备上信任此电脑\n3. 设备已解锁"
    fi
    
    log "Found devices: $devices"
    
    # 显示设备选择器
    local selected_devices
    selected_devices=$(show_device_selector $devices)
    
    if [ -z "$selected_devices" ]; then
        log "User cancelled device selection"
        exit 0
    fi
    
    log "Selected devices: $selected_devices"
    
    # 安装到选定的设备
    local success_count=0
    local fail_count=0
    local failed_devices=""
    local ipa_name=$(basename "$ipa_path")
    
    for udid in $selected_devices; do
        local device_name=$(get_device_info "$udid")
        local result
        
        if result=$(install_ipa "$ipa_path" "$udid"); then
            ((success_count++))
            log "Successfully installed to $device_name"
        else
            ((fail_count++))
            # 只取错误消息的第一行
            local short_error=$(echo "$result" | head -1)
            failed_devices="$failed_devices
- $device_name: $short_error"
            log "Failed to install to $device_name: $result"
        fi
    done
    
    # 显示结果
    if [ $fail_count -eq 0 ]; then
        notify "IPA 安装成功" "$ipa_name 已安装到 $success_count 个设备" "Glass"
        show_info "安装成功！

$ipa_name 已成功安装到 $success_count 个设备"
    elif [ $success_count -eq 0 ]; then
        show_error "安装失败

所有设备安装均失败:$failed_devices"
    else
        show_info "部分安装成功

成功: $success_count 个设备
失败: $fail_count 个设备

失败详情:$failed_devices"
    fi
    
    log "Installation completed. Success: $success_count, Failed: $fail_count"
}

# 运行主函数
main "$@"

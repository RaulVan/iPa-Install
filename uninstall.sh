#!/bin/bash
# IPA Install 卸载脚本

set -e

SERVICE_NAME="安装 IPA 到 iOS 设备"
SERVICES_DIR="$HOME/Library/Services"
WORKFLOW_PATH="$SERVICES_DIR/$SERVICE_NAME.workflow"

echo "正在卸载 IPA Install..."

# 删除服务
if [ -d "$WORKFLOW_PATH" ]; then
    rm -rf "$WORKFLOW_PATH"
    echo "[✓] 已删除右键菜单服务"
else
    echo "[!] 右键菜单服务不存在"
fi

# 刷新服务
/System/Library/CoreServices/pbs -flush 2>/dev/null || true

echo ""
echo "卸载完成！"
echo ""
echo "注意: libimobiledevice 工具未被卸载。"
echo "如需卸载，请运行: brew uninstall libimobiledevice ideviceinstaller"

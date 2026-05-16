#!/bin/bash
#
# Firefox Uninstall Script / Firefox 卸载脚本
# Clean up all files and symlinks installed by install_firefox.sh
# 清理 install_firefox.sh 安装的所有文件和链接
#

set -euo pipefail

INSTALL_DIR="/opt/firefox"
BIN_LINK="/usr/local/bin/firefox"
DESKTOP_FILE="/usr/local/share/applications/firefox.desktop"
ICON_FILE="/usr/local/share/icons/hicolor/256x256/apps/firefox.png"

# ==================== 多语言 ====================

case "${LANG:-}" in
    zh_CN*|zh_CN.*|zh-CN*|zh_SG*|zh_*)
        MSG_LANG="zh"
        ;;
    *)
        MSG_LANG="en"
        ;;
esac

_T() {
    if [[ "$MSG_LANG" == "zh" ]]; then
        echo -n "$2"
    else
        echo -n "$1"
    fi
}

# ==================== 工具函数 ====================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info()    { echo -e "${GREEN}[INFO]${NC} $*"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $*"; }
log_step()    { echo -e "${CYAN}==>${NC} $*"; }

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        log_error "$(_T \
            'Please run this script as root (sudo ./uninstall_firefox.sh)' \
            '请使用 root 权限运行此脚本 (sudo ./uninstall_firefox.sh)')"
        exit 1
    fi
}

# ==================== 主函数 ====================
main() {
    echo ""
    echo -e "${RED}╔═══════════════════════════════════════╗${NC}"
    echo -e "${RED}║ $(_T 'Firefox Uninstall Script        ' 'Firefox 卸载脚本                  ')║${NC}"
    echo -e "${RED}╚═══════════════════════════════════════╝${NC}"
    echo ""

    check_root

    local removed=0

    # 1. 移除安装目录
    if [[ -d "$INSTALL_DIR" ]]; then
        log_step "$(_T \
            'Removing Firefox installation directory...' \
            '正在移除 Firefox 安装目录...')"
        rm -rf "$INSTALL_DIR"
        log_info "$(_T 'Deleted' '已删除'): $INSTALL_DIR"
        removed=1
    else
        log_warn "$(_T 'Installation directory not found' '未找到安装目录'): $INSTALL_DIR"
    fi

    # 2. 移除命令行链接
    if [[ -L "$BIN_LINK" ]]; then
        log_step "$(_T 'Removing command shortcut...' '正在移除命令行快捷方式...')"
        rm -f "$BIN_LINK"
        log_info "$(_T 'Deleted' '已删除'): $BIN_LINK"
        removed=1
    elif [[ -f "$BIN_LINK" ]]; then
        log_warn "$(_T \
            '$BIN_LINK exists but is not our symlink, skipping' \
            '$BIN_LINK 存在但不是本脚本创建的链接，跳过删除')"
    else
        log_warn "$(_T 'Command shortcut not found' '未找到命令行快捷方式'): $BIN_LINK"
    fi

    # 3. 移除桌面文件
    if [[ -f "$DESKTOP_FILE" ]]; then
        log_step "$(_T 'Removing desktop entry...' '正在移除桌面应用入口...')"
        rm -f "$DESKTOP_FILE"
        log_info "$(_T 'Deleted' '已删除'): $DESKTOP_FILE"
        removed=1
    else
        log_warn "$(_T 'Desktop entry not found' '未找到桌面文件'): $DESKTOP_FILE"
    fi

    # 4. 移除图标
    if [[ -f "$ICON_FILE" ]]; then
        log_step "$(_T 'Removing Firefox icon...' '正在移除 Firefox 图标...')"
        rm -f "$ICON_FILE"
        log_info "$(_T 'Deleted' '已删除'): $ICON_FILE"
        removed=1
    else
        log_warn "$(_T 'Icon file not found' '未找到图标文件'): $ICON_FILE"
    fi

    # 5. 更新桌面数据库
    if command -v update-desktop-database &>/dev/null; then
        update-desktop-database /usr/local/share/applications 2>/dev/null || true
        log_info "$(_T 'Desktop database updated' '桌面数据库已更新')"
    fi

    echo ""
    if [[ "$removed" -eq 1 ]]; then
        log_info "$(_T 'Firefox has been uninstalled successfully' 'Firefox 已成功卸载')"
    else
        log_warn "$(_T \
            'No Firefox files found to uninstall' \
            '没有找到需要卸载的 Firefox 文件')"
    fi
    echo ""
}

main

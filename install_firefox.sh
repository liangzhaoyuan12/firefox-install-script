#!/bin/bash
#
# Firefox Install Script / Firefox 安装脚本
# Auto-detect system language and architecture, download and install Firefox
# 自动检测系统语言和架构，从官网下载并安装 Firefox
#

set -euo pipefail

# ==================== 多语言支持 ====================

# 根据系统 LANG 决定脚本显示语言
# If system is Chinese (zh_*), show Chinese messages; otherwise English
case "${LANG:-}" in
    zh_CN*|zh_CN.*|zh-CN*|zh_SG*|zh_*)
        MSG_LANG="zh"
        ;;
    *)
        MSG_LANG="en"
        ;;
esac

# 双语消息函数: _T "en" "zh"
_T() {
    if [[ "$MSG_LANG" == "zh" ]]; then
        echo -n "$2"
    else
        echo -n "$1"
    fi
}

# ==================== 配置 ====================

INSTALL_DIR="/opt/firefox"
BIN_DIR="/usr/local/bin"
DESKTOP_DIR="/usr/local/share/applications"
ICON_DIR="/usr/local/share/icons/hicolor/256x256/apps"

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# ==================== 工具函数 ====================

# 全局清理变量，避免 trap 相互覆盖
CLEANUP_TMPDIR=""
CLEANUP_TARBALL=""

cleanup() {
    [[ -n "$CLEANUP_TMPDIR" ]] && rm -rf "$CLEANUP_TMPDIR" 2>/dev/null || true
    [[ -n "$CLEANUP_TARBALL" ]] && rm -f "$CLEANUP_TARBALL" 2>/dev/null || true
}
trap cleanup EXIT

log_info()    { echo -e "${GREEN}[INFO]${NC} $*" >&2; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC} $*" >&2; }
log_error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }
log_step()    { echo -e "${CYAN}==>${NC} $*" >&2; }

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        log_error "$(_T \
            'Please run this script as root (sudo ./install_firefox.sh)' \
            '请使用 root 权限运行此脚本 (sudo ./install_firefox.sh)')"
        exit 1
    fi
}

# ==================== 支持的语言映射 ====================

declare -A LOCALE_MAP

load_locale_map() {
    LOCALE_MAP["af_ZA"]="af"
    LOCALE_MAP["an_ES"]="an"
    LOCALE_MAP["ar_SA"]="ar";     LOCALE_MAP["ar_EG"]="ar";     LOCALE_MAP["ar"]="ar"
    LOCALE_MAP["as_IN"]="as"
    LOCALE_MAP["ast_ES"]="ast"
    LOCALE_MAP["az_AZ"]="az"
    LOCALE_MAP["be_BY"]="be"
    LOCALE_MAP["bg_BG"]="bg"
    LOCALE_MAP["bn_BD"]="bn-BD";   LOCALE_MAP["bn_IN"]="bn-IN"
    LOCALE_MAP["br_FR"]="br"
    LOCALE_MAP["bs_BA"]="bs"
    LOCALE_MAP["ca_ES"]="ca"
    LOCALE_MAP["cs_CZ"]="cs"
    LOCALE_MAP["cy_GB"]="cy"
    LOCALE_MAP["da_DK"]="da"
    LOCALE_MAP["de_DE"]="de";      LOCALE_MAP["de_AT"]="de";     LOCALE_MAP["de_CH"]="de"
    LOCALE_MAP["dsb_DE"]="dsb"
    LOCALE_MAP["el_GR"]="el"
    LOCALE_MAP["en_GB"]="en-GB";   LOCALE_MAP["en_ZA"]="en-ZA"
    LOCALE_MAP["eo"]="eo"
    LOCALE_MAP["es_AR"]="es-AR";   LOCALE_MAP["es_CL"]="es-CL"
    LOCALE_MAP["es_MX"]="es-MX";   LOCALE_MAP["es_ES"]="es-ES"
    LOCALE_MAP["et_EE"]="et"
    LOCALE_MAP["eu_ES"]="eu"
    LOCALE_MAP["fa_IR"]="fa"
    LOCALE_MAP["ff"]="ff"
    LOCALE_MAP["fi_FI"]="fi"
    LOCALE_MAP["fr_FR"]="fr";      LOCALE_MAP["fr_CA"]="fr"
    LOCALE_MAP["fy_NL"]="fy-NL"
    LOCALE_MAP["ga_IE"]="ga-IE"
    LOCALE_MAP["gd_GB"]="gd"
    LOCALE_MAP["gl_ES"]="gl"
    LOCALE_MAP["gu_IN"]="gu-IN"
    LOCALE_MAP["he_IL"]="he"
    LOCALE_MAP["hi_IN"]="hi-IN"
    LOCALE_MAP["hr_HR"]="hr"
    LOCALE_MAP["hsb_DE"]="hsb"
    LOCALE_MAP["hu_HU"]="hu"
    LOCALE_MAP["hy_AM"]="hy-AM"
    LOCALE_MAP["id_ID"]="id"
    LOCALE_MAP["is_IS"]="is"
    LOCALE_MAP["it_IT"]="it"
    LOCALE_MAP["kk_KZ"]="kk"
    LOCALE_MAP["km_KH"]="km"
    LOCALE_MAP["kn_IN"]="kn"
    LOCALE_MAP["ko_KR"]="ko"
    LOCALE_MAP["lij_IT"]="lij"
    LOCALE_MAP["lt_LT"]="lt"
    LOCALE_MAP["lv_LV"]="lv"
    LOCALE_MAP["mai_IN"]="mai"
    LOCALE_MAP["mk_MK"]="mk"
    LOCALE_MAP["ml_IN"]="ml"
    LOCALE_MAP["mr_IN"]="mr"
    LOCALE_MAP["ms_MY"]="ms"
    LOCALE_MAP["nb_NO"]="nb-NO"
    LOCALE_MAP["nl_NL"]="nl";      LOCALE_MAP["nl_BE"]="nl"
    LOCALE_MAP["nn_NO"]="nn-NO"
    LOCALE_MAP["or_IN"]="or"
    LOCALE_MAP["pa_IN"]="pa-IN"
    LOCALE_MAP["pl_PL"]="pl"
    LOCALE_MAP["pt_BR"]="pt-BR";   LOCALE_MAP["pt_PT"]="pt-PT"
    LOCALE_MAP["rm_CH"]="rm"
    LOCALE_MAP["ro_RO"]="ro"
    LOCALE_MAP["ru_RU"]="ru"
    LOCALE_MAP["si_LK"]="si"
    LOCALE_MAP["sk_SK"]="sk"
    LOCALE_MAP["sl_SI"]="sl"
    LOCALE_MAP["son"]="son"
    LOCALE_MAP["sq_AL"]="sq"
    LOCALE_MAP["sr_RS"]="sr"
    LOCALE_MAP["sv_SE"]="sv-SE"
    LOCALE_MAP["ta_IN"]="ta"
    LOCALE_MAP["te_IN"]="te"
    LOCALE_MAP["th_TH"]="th"
    LOCALE_MAP["tr_TR"]="tr"
    LOCALE_MAP["uk_UA"]="uk"
    LOCALE_MAP["uz_UZ"]="uz"
    LOCALE_MAP["vi_VN"]="vi"
    LOCALE_MAP["xh_ZA"]="xh"
    LOCALE_MAP["zh_CN"]="zh-CN"
    LOCALE_MAP["zh_TW"]="zh-TW";   LOCALE_MAP["zh_HK"]="zh-TW"

    # 仅语言简写 fallback
    LOCALE_MAP["ach"]="ach"; LOCALE_MAP["af"]="af";   LOCALE_MAP["sq"]="sq"
    LOCALE_MAP["ar"]="ar";   LOCALE_MAP["an"]="an";   LOCALE_MAP["hy"]="hy-AM"
    LOCALE_MAP["as"]="as";   LOCALE_MAP["ast"]="ast"; LOCALE_MAP["az"]="az"
    LOCALE_MAP["eu"]="eu";   LOCALE_MAP["be"]="be";   LOCALE_MAP["bn"]="bn-IN"
    LOCALE_MAP["bs"]="bs";   LOCALE_MAP["br"]="br";   LOCALE_MAP["bg"]="bg"
    LOCALE_MAP["ca"]="ca";   LOCALE_MAP["zh"]="zh-CN";LOCALE_MAP["hr"]="hr"
    LOCALE_MAP["cs"]="cs";   LOCALE_MAP["da"]="da";   LOCALE_MAP["nl"]="nl"
    LOCALE_MAP["en"]="en-US";LOCALE_MAP["eo"]="eo";   LOCALE_MAP["et"]="et"
    LOCALE_MAP["fi"]="fi";   LOCALE_MAP["fr"]="fr";   LOCALE_MAP["fy"]="fy-NL"
    LOCALE_MAP["ff"]="ff";   LOCALE_MAP["gd"]="gd";   LOCALE_MAP["gl"]="gl"
    LOCALE_MAP["de"]="de";   LOCALE_MAP["el"]="el";   LOCALE_MAP["gu"]="gu-IN"
    LOCALE_MAP["he"]="he";   LOCALE_MAP["hi"]="hi-IN";LOCALE_MAP["hu"]="hu"
    LOCALE_MAP["is"]="is";   LOCALE_MAP["id"]="id";   LOCALE_MAP["ga"]="ga-IE"
    LOCALE_MAP["it"]="it";   LOCALE_MAP["ja"]="en-US";LOCALE_MAP["kn"]="kn"
    LOCALE_MAP["kk"]="kk";   LOCALE_MAP["km"]="km";   LOCALE_MAP["ko"]="ko"
    LOCALE_MAP["lv"]="lv";   LOCALE_MAP["lij"]="lij"; LOCALE_MAP["lt"]="lt"
    LOCALE_MAP["mk"]="mk";   LOCALE_MAP["mai"]="mai"; LOCALE_MAP["ms"]="ms"
    LOCALE_MAP["ml"]="ml";   LOCALE_MAP["mr"]="mr";   LOCALE_MAP["nb"]="nb-NO"
    LOCALE_MAP["nn"]="nn-NO";LOCALE_MAP["or"]="or";   LOCALE_MAP["fa"]="fa"
    LOCALE_MAP["pl"]="pl";   LOCALE_MAP["pt"]="pt-BR";LOCALE_MAP["pa"]="pa-IN"
    LOCALE_MAP["ro"]="ro";   LOCALE_MAP["rm"]="rm";   LOCALE_MAP["ru"]="ru"
    LOCALE_MAP["sr"]="sr";   LOCALE_MAP["si"]="si";   LOCALE_MAP["sk"]="sk"
    LOCALE_MAP["sl"]="sl";   LOCALE_MAP["son"]="son"; LOCALE_MAP["es"]="es-ES"
    LOCALE_MAP["sv"]="sv-SE";LOCALE_MAP["ta"]="ta";   LOCALE_MAP["te"]="te"
    LOCALE_MAP["th"]="th";   LOCALE_MAP["tr"]="tr";   LOCALE_MAP["uk"]="uk"
    LOCALE_MAP["uz"]="uz";   LOCALE_MAP["vi"]="vi";   LOCALE_MAP["cy"]="cy"
    LOCALE_MAP["xh"]="xh";   LOCALE_MAP["dsb"]="dsb"; LOCALE_MAP["hsb"]="hsb"
}

DEFAULT_LANG="en-US"

# ==================== 检测系统架构 ====================
detect_arch() {
    local arch
    arch=$(uname -m)
    case "$arch" in
        x86_64|amd64)       echo "linux64" ;;
        i686|i386|i586)     echo "linux" ;;
        aarch64|arm64)      echo "linux64-aarch64" ;;
        armv7l|armv6l)      echo "linux" ;;
        *)
            log_error "$(_T \
                "Unsupported system architecture: $arch" \
                "不支持的系统架构: $arch")"
            return 1
            ;; 
    esac
}

# ==================== 检测系统语言 ====================
detect_lang() {
    load_locale_map

    local sys_lang=""
    for var in LANG LC_ALL LC_MESSAGES; do
        sys_lang="${!var:-}"
        [[ -n "$sys_lang" && "$sys_lang" != "C" && "$sys_lang" != "POSIX" ]] && break
    done

    if [[ -z "$sys_lang" || "$sys_lang" == "C" || "$sys_lang" == "POSIX" ]]; then
        log_warn "$(_T \
            'No system language detected (LANG=C/POSIX), using English version' \
            '未检测到系统语言 (LANG=C/POSIX)，将使用英文版本')"
        echo "$DEFAULT_LANG"
        return
    fi

    log_info "$(_T "Detected system language" "检测到系统语言"): $sys_lang"

    local locale_full
    locale_full=$(echo "$sys_lang" | cut -d'.' -f1)

    local locale_short
    locale_short=$(echo "$sys_lang" | cut -d'_' -f1)

    local ff_lang="${LOCALE_MAP[$locale_full]:-}"

    if [[ -z "$ff_lang" ]]; then
        ff_lang="${LOCALE_MAP[$locale_short]:-}"
    fi

    if [[ -z "$ff_lang" ]]; then
        log_warn "$(_T \
            "System language '$sys_lang' not in Firefox supported list, using English (en-US)" \
            "系统语言 '$sys_lang' 不在 Firefox 支持列表中，将使用英文 (en-US) 版本")"
        echo "$DEFAULT_LANG"
    else
        if [[ "$ff_lang" == "$DEFAULT_LANG" && "$locale_short" != "en" ]]; then
            log_warn "$(_T \
                "Firefox does not support '$locale_short' language, falling back to English (en-US)" \
                "Firefox 不支持 '$locale_short' 语言，将使用英文 (en-US) 版本")"
        else
            log_info "$(_T "Matched Firefox language code" "匹配 Firefox 语言代码"): $ff_lang"
        fi
        echo "$ff_lang"
    fi
}

# ==================== 多线程下载（智能降级） ====================

# 尝试 aria2c 多线程下载，连接数从高到低自动降级
_try_aria2c() {
    local url="$1"
    local dest="$2"
    local conn="$3"
    local split="$4"

    log_info "$(_T \
        "Trying aria2c ($conn connections / $split segments)..." \
        "尝试 aria2c ($conn 连接 / $split 分片)...")"

    if aria2c -x"$conn" -s"$split" --min-split-size=1M -c \
        --console-log-level=warn --summary-interval=10 \
        -d "$(dirname "$dest")" -o "$(basename "$dest")" "$url" 2>&1; then
        return 0
    fi
    return 1
}

# 智能下载：aria2c (x16/s32 → x8/s16) > wget > curl
# aria2c 的 -x 参数上限为 16，-s 可设更高但不突破 -x 限制
smart_download() {
    local url="$1"
    local dest="$2"

    if command -v aria2c &>/dev/null; then
        if _try_aria2c "$url" "$dest" 16 32; then
            return 0
        fi
        log_warn "$(_T \
            'High-concurrency download failed, retrying with fewer connections...' \
            '高并发下载失败，降级连接数重试...')"
        if _try_aria2c "$url" "$dest" 8 16; then
            return 0
        fi
        log_warn "$(_T \
            'aria2c download failed, falling back to single-thread download...' \
            'aria2c 下载失败，回退到单线程下载...')"
    fi

    if command -v wget &>/dev/null; then
        log_info "$(_T 'Using wget (single-threaded)' '使用 wget 单线程下载')"
        wget --progress=bar:force -O "$dest" "$url" && return 0
    fi

    if command -v curl &>/dev/null; then
        log_info "$(_T 'Using curl (single-threaded)' '使用 curl 单线程下载')"
        curl -# -L -o "$dest" "$url" && return 0
    fi

    return 1
}

ensure_downloader_available() {
    if ! command -v aria2c &>/dev/null && \
       ! command -v wget &>/dev/null && \
       ! command -v curl &>/dev/null; then
        log_error "$(_T \
            'No download tool found (aria2c/wget/curl), please install one' \
            '未找到下载工具 (aria2c/wget/curl)，请安装其中之一')"
        log_error "$(_T \
            'Recommend: apt install aria2  (for multi-threaded download)' \
            '推荐: apt install aria2  (支持多线程下载)')"
        exit 1
    fi
}

# ==================== 下载 Firefox ====================
download_firefox() {
    local os_type="$1"
    local lang="$2"
    local dest="$3"

    local url="https://download.mozilla.org/?product=firefox-latest&os=${os_type}&lang=${lang}"
    log_step "$(_T "Download URL" "下载地址"): $url"
    log_info "$(_T \
        'Downloading Firefox (this may take a few minutes)...' \
        '正在下载 Firefox（可能需要几分钟）...')"

    if smart_download "$url" "$dest"; then
        log_info "$(_T "Download complete" "下载完成"): $dest"
    else
        log_error "$(_T \
            'Download failed, please check your network connection' \
            '下载失败，请检查网络连接')"
        exit 1
    fi
}

# ==================== 安装 Firefox ====================
install_firefox() {
    local tarball="$1"

    CLEANUP_TMPDIR=$(mktemp -d)

    log_step "$(_T 'Extracting Firefox...' '正在解压 Firefox...')"
    tar -xJf "$tarball" -C "$CLEANUP_TMPDIR"

    if [[ -d "$INSTALL_DIR" ]]; then
        log_step "$(_T 'Removing old Firefox installation...' '正在移除旧的 Firefox 安装...')"
        rm -rf "$INSTALL_DIR"
    fi

    log_step "$(_T 'Installing Firefox to' '正在安装 Firefox 到') $INSTALL_DIR ..."
    mv "$CLEANUP_TMPDIR/firefox" "$INSTALL_DIR"
    chown -R root:root "$INSTALL_DIR"

    # 安装成功后清理临时目录
    rm -rf "$CLEANUP_TMPDIR"
    CLEANUP_TMPDIR=""

    log_info "$(_T 'Firefox files installed' 'Firefox 文件安装完成')"
}

# ==================== 创建快捷方式 ====================
create_symlinks() {
    log_step "$(_T 'Creating command line shortcut...' '正在创建命令行快捷方式...')"
    ln -sf "$INSTALL_DIR/firefox" "$BIN_DIR/firefox"
    log_info "$(_T 'Created' '已创建'): $BIN_DIR/firefox -> $INSTALL_DIR/firefox"
}

# ==================== 提取图标 ====================
extract_icon() {
    log_step "$(_T 'Extracting Firefox desktop icon...' '正在提取 Firefox 桌面图标...')"
    mkdir -p "$ICON_DIR"

    local icon_src="$INSTALL_DIR/browser/chrome/icons/default/default256.png"
    if [[ -f "$icon_src" ]]; then
        cp "$icon_src" "$ICON_DIR/firefox.png"
        log_info "$(_T 'Icon installed to' '图标已安装到'): $ICON_DIR/firefox.png"
        return 0
    else
        log_warn "$(_T 'Default icon not found' '未找到默认图标')"
        return 1
    fi
}

# ==================== 创建桌面入口 ====================
create_desktop_entry() {
    log_step "$(_T 'Creating desktop application entry...' '正在创建桌面应用入口...')"
    mkdir -p "$DESKTOP_DIR"

    cat > "$DESKTOP_DIR/firefox.desktop" << 'DESKTOPEOF'
[Desktop Entry]
Version=1.0
Name=Firefox
Name[zh_CN]=火狐浏览器
Name[zh_TW]=Firefox 瀏覽器
GenericName=Web Browser
GenericName[zh_CN]=网页浏览器
GenericName[zh_TW]=網頁瀏覽器
Comment=Browse the World Wide Web
Comment[zh_CN]=浏览网页
Comment[zh_TW]=瀏覽網頁
Exec=firefox %u
Terminal=false
Icon=firefox
Type=Application
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;application/xml;application/rss+xml;application/rdf+xml;x-scheme-handler/http;x-scheme-handler/https;
StartupNotify=true
StartupWMClass=Firefox
Actions=new-window;new-private-window;

[Desktop Action new-window]
Name=New Window
Name[zh_CN]=新建窗口
Name[zh_TW]=開新視窗
Exec=firefox --new-window %u

[Desktop Action new-private-window]
Name=New Private Window
Name[zh_CN]=新建隐私窗口
Name[zh_TW]=開新隱私視窗
Exec=firefox --private-window %u
DESKTOPEOF

    log_info "$(_T 'Desktop entry created' '桌面入口已创建'): $DESKTOP_DIR/firefox.desktop"
}

# ==================== 检查依赖 ====================
check_deps() {
    log_step "$(_T 'Checking dependencies...' '正在检查依赖...')"

    # --- 安装脚本需要的命令 ---
    local missing_cmd=()
    for cmd in tar mktemp; do
        if ! command -v "$cmd" &>/dev/null; then
            missing_cmd+=("$cmd")
        fi
    done

    if [[ ${#missing_cmd[@]} -gt 0 ]]; then
        log_error "$(_T 'Missing required commands' '缺少必要的命令'): ${missing_cmd[*]}"
        log_error "$(_T 'Please install' '请先安装'): apt install ${missing_cmd[*]}"
        exit 1
    fi

    # 确保至少有一个下载工具可用
    ensure_downloader_available

    # --- Firefox 运行时需要的系统库 ---
    local runtime_libs=(
        "libstdc++.so.6"
        "libgtk-3.so.0"
        "libdbus-glib-1.so.2"
        "libXt.so.6"
        "libX11.so.6"
        "libXcomposite.so.1"
        "libXdamage.so.1"
        "libXext.so.6"
        "libXfixes.so.3"
        "libXrender.so.1"
        "libXrandr.so.2"
        "libGL.so.1"
        "libasound.so.2"
        "libpulse.so.0"
        "libfontconfig.so.1"
        "libfreetype.so.6"
    )

    local missing_lib=()
    for lib in "${runtime_libs[@]}"; do
        if ! ldconfig -p 2>/dev/null | grep -q "$lib"; then
            missing_lib+=("$lib")
        fi
    done

    if [[ ${#missing_lib[@]} -gt 0 ]]; then
        log_warn "$(_T \
            'Missing Firefox runtime libraries detected:' \
            '检测到缺少以下 Firefox 运行时库:')"
        for lib in "${missing_lib[@]}"; do
            case "$lib" in
                libgtk-3.so.0)       echo "    -> $(_T 'Requires' '需要'): libgtk-3-0 (GTK3)" ;;
                libdbus-glib-1.so.2) echo "    -> $(_T 'Requires' '需要'): libdbus-glib-1-2" ;;
                libXt.so.6)          echo "    -> $(_T 'Requires' '需要'): libxt6" ;;
                libX11.so.6)         echo "    -> $(_T 'Requires' '需要'): libx11-6" ;;
                libXcomposite.so.1)  echo "    -> $(_T 'Requires' '需要'): libxcomposite1" ;;
                libXdamage.so.1)     echo "    -> $(_T 'Requires' '需要'): libxdamage1" ;;
                libXext.so.6)        echo "    -> $(_T 'Requires' '需要'): libxext6" ;;
                libXfixes.so.3)      echo "    -> $(_T 'Requires' '需要'): libxfixes3" ;;
                libXrender.so.1)     echo "    -> $(_T 'Requires' '需要'): libxrender1" ;;
                libXrandr.so.2)      echo "    -> $(_T 'Requires' '需要'): libxrandr2" ;;
                libGL.so.1)          echo "    -> $(_T 'Requires' '需要'): libgl1" ;;
                libasound.so.2)      echo "    -> $(_T 'Requires' '需要'): libasound2" ;;
                libpulse.so.0)       echo "    -> $(_T 'Requires' '需要'): libpulse0" ;;
                libfontconfig.so.1)  echo "    -> $(_T 'Requires' '需要'): libfontconfig1" ;;
                libfreetype.so.6)    echo "    -> $(_T 'Requires' '需要'): libfreetype6" ;;
                libstdc++.so.6)      echo "    -> $(_T 'Requires' '需要'): libstdc++6" ;;
                *)                   echo "    -> $(_T 'Requires' '需要'): $lib" ;;
            esac
        done
        log_warn "$(_T \
            'Firefox may not run correctly, please install the above libraries first' \
            'Firefox 可能无法正常运行，请先安装上述库')"
        if [[ "$MSG_LANG" == "zh" ]]; then
            log_warn "Ubuntu/Debian: sudo apt install libgtk-3-0 libdbus-glib-1-2 libxt6 libx11-6 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxrender1 libxrandr2 libgl1 libasound2 libfontconfig1 libfreetype6"
        else
            log_warn "Ubuntu/Debian: sudo apt install libgtk-3-0 libdbus-glib-1-2 libxt6 libx11-6 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxrender1 libxrandr2 libgl1 libasound2 libfontconfig1 libfreetype6"
        fi
    fi

    log_info "$(_T 'Dependency check passed' '依赖检查通过')"
}

# ==================== 主函数 ====================
main() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║ $(_T 'Firefox Automatic Install Script      ' 'Firefox 自动安装脚本                  ')║${NC}"
    echo -e "${GREEN}║ $(_T 'Auto-detect lang & arch, download & install' '自动检测语言和架构，从官网下载并安装  ')║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════╝${NC}"
    echo ""

    check_root

    # 1. 检测系统架构
    log_step "$(_T 'Detecting system architecture...' '正在检测系统架构...')"
    local os_type
    os_type=$(detect_arch)
    if [[ -z "$os_type" ]]; then
        exit 1
    fi
    log_info "$(_T 'System architecture' '系统架构'): $os_type"

    # 2. 检测系统语言
    log_step "$(_T 'Detecting system language...' '正在检测系统语言...')"
    local lang
    lang=$(detect_lang)

    # 3. 从官网下载
    CLEANUP_TARBALL="/tmp/firefox-latest-$$.tar.xz"
    download_firefox "$os_type" "$lang" "$CLEANUP_TARBALL"

    # 验证下载文件不为空
    if [[ ! -s "$CLEANUP_TARBALL" ]]; then
        log_error "$(_T \
            'Downloaded file is empty, aborting' \
            '下载的文件为空，终止安装')"
        exit 1
    fi

    # 4. 安装
    install_firefox "$CLEANUP_TARBALL"

    # 5. 快捷方式
    create_symlinks

    # 6. 图标和桌面入口
    extract_icon || true
    create_desktop_entry

    # 7. 验证
    echo ""
    log_step "$(_T 'Verifying installation...' '正在验证安装...')"
    if "$INSTALL_DIR/firefox" --version 2>/dev/null; then
        log_info "$(_T 'Firefox installed successfully!' 'Firefox 安装成功！')"
        echo ""
        log_info "$(_T \
            "Run 'firefox' in terminal, or find Firefox in your application menu" \
            "在终端输入 'firefox' 启动，或从应用菜单中找到 Firefox")"
    else
        log_warn "$(_T \
            'Installation complete but version check failed, try running firefox command manually' \
            '安装完成但版本检查失败，请尝试手动运行 firefox 命令')"
    fi
    echo ""
}

check_deps
main

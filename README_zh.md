# Firefox 安装脚本

自动检测系统语言和架构，从 Mozilla 官方 CDN 下载最新版 Firefox 并完成安装。

## 功能特性

- 自动检测系统架构（x86_64 / i686 / aarch64 / armv7l）
- 自动检测系统语言（支持 90+ 种语言，从 locale 自动映射）
- 语言不在支持范围内时自动回退到英文版 (en-US)
- 支持 aria2c 多线程下载（智能降级：16 连接 → 8 连接 → 单线程）
- 创建桌面应用入口和命令行快捷方式
- 附带卸载脚本，干净移除所有安装文件

## 一键安装

> **中国大陆用户建议使用 Gitee 源**，GitHub 源在国内可能下载缓慢或不可用。

### Gitee（推荐中国大陆用户使用）

```bash
curl -fsSL https://gitee.com/liangzhaoyuan12/firefox-install-script/raw/main/install_firefox.sh | sudo bash
```

### GitHub

```bash
curl -fsSL https://raw.githubusercontent.com/liangzhaoyuan12/firefox-install-script/main/install_firefox.sh | sudo bash
```

## 一键卸载

### Gitee

```bash
curl -fsSL https://gitee.com/liangzhaoyuan12/firefox-install-script/raw/main/uninstall_firefox.sh | sudo bash
```

### GitHub

```bash
curl -fsSL https://raw.githubusercontent.com/liangzhaoyuan12/firefox-install-script/main/uninstall_firefox.sh | sudo bash
```

## 前置依赖

### aria2c（强烈推荐，用于多线程加速下载）

Mozilla 官方下载服务器在部分地区速度较慢，安装 aria2 可启用 16 路并发下载，大幅提升下载速度。

| 发行版系列 | 安装命令 |
|-----------|---------|
| **Debian / Ubuntu** | `sudo apt install aria2` |
| **Fedora / RHEL / CentOS** | `sudo dnf install aria2` |
| **openSUSE** | `sudo zypper install aria2` |
| **Arch Linux** | `sudo pacman -S aria2` |

如果未安装 aria2，脚本会自动回退到 wget 或 curl 单线程下载，仍然可以正常安装。

## 手动安装

```bash
# 克隆仓库（中国大陆用户建议使用 Gitee）
git clone https://gitee.com/liangzhaoyuan12/firefox-install-script.git
# 或 GitHub
git clone https://github.com/liangzhaoyuan12/firefox-install-script.git

cd firefox-install-script

# 安装
sudo ./install_firefox.sh

# 卸载
sudo ./uninstall_firefox.sh
```

## 脚本做了什么

**install_firefox.sh：**
1. 检查依赖（aria2c/wget/curl、tar、Firefox 运行时库）
2. 检测系统架构 → 映射为 Mozilla 平台代码
3. 检测系统语言 → 映射为 Firefox 语言代码
4. 从 `download.mozilla.org` 多线程下载最新版 Firefox
5. 解压安装到 `/opt/firefox`
6. 创建 `/usr/local/bin/firefox` 命令链接
7. 创建桌面入口（`/usr/local/share/applications/firefox.desktop`）

**uninstall_firefox.sh：**
1. 删除 `/opt/firefox` 目录
2. 删除 `/usr/local/bin/firefox` 软链接
3. 删除桌面入口和图标文件
4. 更新桌面数据库

## 支持语言

脚本会将系统的 POSIX locale 映射到 Firefox 支持的 90+ 种语言代码。  
如果当前系统语言不在支持列表中，自动使用 **英文版 (en-US)**。

## 许可证

MIT

# agentassistant-input

agentassistant-input 是一个命令行工具，用于将命令行参数 input/input64(base64 encoded utf8 string) 发送到当前系统中。

## 用法

```bash
agentassistant-input -input <string> -input64 <base64 encoded utf8 string>
```

其中 input 是明文，input64 是 base64 编码的 utf8 字符串.
input和input64不能同时使用，但必须提供一个.

## spec

**write in golang**
**use github.com/go-vgo/robotgo to send key events & text**

## Linux/Wayland 行为与依赖

在 KDE Plasma Wayland 会话中，本工具优先通过 KWin EIS/libei 直接向活动输入焦点
注入 UTF-8 文本，不读取或改写剪贴板，也不要求 `xdotool` 能控制原生 Wayland
窗口。该路径需要 KWin 提供 `org.kde.KWin.EIS.RemoteDesktop` 接口，并要求 libei
支持 UTF-8 文本输入（参考 douinput 的实现，推荐使用 libei 1.6+）。

其他 Linux 环境仍回退到“写入剪贴板并发送粘贴快捷键”的方式；常见终端使用
`Ctrl+Shift+V`，普通 GUI 输入框使用 `Ctrl+V`。此回退路径优先使用 `xdotool`。
需要注意，`xdotool` 在 Wayland 下通常只对 XWayland 窗口有效。

Linux 构建需要安装 libei 开发包以及 robotgo 需要的 X11 开发包。例如：

```bash
# Debian/Ubuntu
sudo apt install build-essential pkg-config libei-dev libx11-dev libxtst-dev libx11-xcb-dev libxcb-xkb-dev libxkbcommon-x11-dev xdotool

# Arch/Manjaro
sudo pacman -S --needed base-devel pkgconf libei libx11 libxtst libxcb libxkbcommon-x11 xdotool
```

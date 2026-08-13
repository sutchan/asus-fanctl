# Changelog

本文件记录 AsustorControl（仓库 `asus-fanctl`）所有重要变更，格式遵循 [Keep a Changelog](https://keepachangelog.com/)，版本号遵循 [VERSIONING.md](./docs/VERSIONING.md)（SemVer）。

## [1.3.2] - 2026-08-13

### 新增
- AS6404T 安装期自动运行 `diag_as6404t.sh` 收集硬件信息，作为试验性支持的验证护栏
- `diag_as6404t.sh` 增加磁盘 LED 计数与 it87 `gpled*` 节点探测，辅助真机确认盘位与闪烁控制

### 变更
- AS6404T 盘位数固化为 4：安装时写入 `wizard_led_disk_count=4`，`apply_led.sh` 按实际盘位循环，不再访问不存在的 disk5/6 LED
- 新增机型 env 片段 `/etc/asustor-control/asustor-control.env`，由 `install_callback`/`config_callback`/`apply_led.sh` 统一读取

### 文档
- README 新增「AS6404T 试验性支持说明」，明确 4 盘位、诊断脚本用法与功能限制

---

## [1.3.0] - 2026-08-13

### 新增
- AS6404T（Apollo Lake）实验性支持，通过 `force_device=AS61xx` 临时复用 AS61xx GPIO/LED 布局
- `cmd/install_callback` 四阶段全自动安装框架：依赖探测 → 驱动编译/预编译加载 → 运行时依赖 → 服务编排
- `app/bin/fancontrol_daemon.sh` 风扇调速守护进程（温差平方算法 + 迟滞）
- `app/bin/apply_led.sh` LED 控制脚本（状态灯/电源灯/USB/LAN/硬盘灯）
- `app/ui/index.cgi` CGI 仪表盘入口与 `/api/status`、`/api/leds` 接口
- `app/server/asus-fanctl` Go 编译的 Web 仪表盘（端口 7681）
- `flake.nix` NixOS 模块化加载支持（`hardware.asustor.enable`）
- 驱动预编译目录 `app/driver/prebuilt/<kernel>/` 支持秒级安装

### 变更
- 升级驱动构建系统 `Makefile`，支持内核头路径注入与 DKMS 安装
- 优化 `install_init` 兼容性探测（DM、厂商型号白名单）
- 重构 LED/风扇控制为独立脚本，解耦 Web 层与硬件操作

### 修复
- `index.cgi` 修复目录穿越风险（`..` 检测）
- `fancontrol_daemon.sh` 修复 HDD 温度采样频率与 PWM 钳位边界

### 兼容
- 支持 AS6602T/AS6604T/AS6702T/AS6704T/AS6706T/AS5402T/AS5404T 及 IT8625E 机型
- 内核支持 5.10 / 6.1 系列（`gpio_device_find` 6.7+ 兼容）

---

## 版本说明

- 每个版本对应一个 Git Tag（`vX.Y.Z`），与 `manifest` 版本严格一致。
- 文档变更不单独列出条目，随功能/修复一并记录。
- 首次发布基线为 `1.3.0`（承袭上游 `asustor-platform-driver` 历史）。

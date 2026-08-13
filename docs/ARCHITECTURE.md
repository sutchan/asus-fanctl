# 系统架构规范（ARCHITECTURE）

> 定义 AsustorControl 的整体架构、目录布局、模块职责与运行时数据流。

## 1. 系统分层

```
┌─────────────────────────────────────────────────────────────┐
│                       ASUSTOR ADM (Web)                       │
└───────────────┬─────────────────────────────────────────────┘
                │ HTTP / CGI
┌───────────────▼─────────────────────────────────────────────┐
│  app/ui/index.cgi  静态资源 + API (CGI 入口)                  │
│  app/server/asus-fanctl  Go 编译的 Web 仪表盘 (:7681)         │
└───────────────┬─────────────────────────────────────────────┘
                │ shell 调用 / sysfs 读写
┌───────────────▼─────────────────────────────────────────────┐
│  app/bin/fancontrol_daemon.sh  风扇调速守护进程               │
│  app/bin/apply_led.sh          LED 控制脚本                   │
└───────────────┬─────────────────────────────────────────────┘
                │ sysfs / ioctl
┌───────────────▼─────────────────────────────────────────────┐
│  内核驱动: asustor / asustor_it87 / asustor_gpio_it87        │
│  (hwmon: it87, gpio: asustor_gpio_it87, platform: asustor)   │
└─────────────────────────────────────────────────────────────┘
```

## 2. 目录布局与职责

| 路径 | 职责 | 关键文件 |
|------|------|---------|
| `app/driver/` | 内核模块源码、构建系统、Nix 支持 | `asustor_main.c`, `Makefile`, `flake.nix`, `README.md` |
| `app/server/` | Go 编译的 Web 仪表盘二进制 | `asus-fanctl`（编译产物） |
| `app/www/` | 前端静态资源（HTML/CSS/JS） | `index.html`, `app.js`, `style.css`, `config.js` |
| `app/ui/` | CGI 入口，提供静态托管与 `/api/*` | `index.cgi` |
| `app/bin/` | 运行时守护脚本 | `fancontrol_daemon.sh`, `apply_led.sh` |
| `cmd/` | FPK 安装生命周期回调 | `install_init`, `install_callback`, `config_callback`, `main` |
| `config/` | 应用元数据与权限 | `resource`, `privilege` |
| `wizard/` | 安装向导配置 | `config.json` |
| `asus_fanctl/` | RPM spec（NixOS/包管理构建） | `asus-fanctl.spec` |
| `manifest` | FPK 包清单 | 包名、版本、入口声明 |

## 3. 模块职责边界

- **驱动层（driver）**：仅负责与硬件寄存器/sysfs 交互，不处理业务逻辑。
- **守护脚本（bin）**：仅负责读取配置、轮询传感器、写入 PWM/LED，不暴露网络。
- **Web 层（server/www/ui）**：仅负责展示与接收用户输入，通过本地脚本/sysfs 与底层交互，**不直接操作硬件寄存器**。
- **安装层（cmd）**：仅负责环境探测、依赖安装、驱动加载、服务编排，不实现控制逻辑。

## 4. 运行时数据流

1. 用户通过 ADM 打开应用 → `app/ui/index.cgi` 提供页面与 `/api/status`。
2. 仪表盘 `app/server/asus-fanctl` 监听 `:7681`，读取 `app/www` 静态资源与 `sysfs`。
3. `fancontrol_daemon.sh` 周期性读取温度/转速，按策略写回 PWM。
4. 用户改配置 → `cmd/config_callback` → 重启守护进程 + 应用 LED。
5. 安装时 `cmd/install_callback` 完成 4 阶段：依赖→驱动→运行时依赖→服务编排。

## 5. 架构约束

- 各层之间只能通过约定的接口（shell 调用、sysfs、HTTP）通信，禁止跨层直连。
- 新增硬件支持应在驱动层扩展 DMI 表，而非在脚本/Web 层硬编码。
- 任何新增顶层目录须同步更新本规范第 2 节与 `README.md`。

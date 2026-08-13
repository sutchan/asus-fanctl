# AsustorControl 项目规范文档

> 本文档是 AsustorControl 项目所有规范的**索引与总览**。所有开发、维护、发布行为均须遵循本文档及所引用的子规范。

## 项目简介

AsustorControl（仓库名 `asus-fanctl`）是一个面向 **ASUSTOR NAS** 设备的风扇与 LED 控制应用（FPK 包），支持：

- 内核态驱动（`asustor` / `asustor_it87` / `asustor_gpio_it87`）实现硬件访问
- 用户态 Web 服务与 CGI 面板提供状态展示与手动控制
- 风扇调速守护进程与 LED 控制脚本
- 全自动安装框架（依赖探测、驱动编译/预编译加载、服务自启）

## 文档结构

| 文档 | 说明 | 适用场景 |
|------|------|---------|
| [ARCHITECTURE.md](./ARCHITECTURE.md) | 系统架构、目录布局、模块职责与数据流 | 新人了解项目、架构评审 |
| [CODING-STANDARDS.md](./CODING-STANDARDS.md) | Shell/C/前端编码与命名规范 | 编写或修改代码 |
| [DRIVER-GUIDE.md](./DRIVER-GUIDE.md) | 内核驱动开发、编译、调试规范 | 修改驱动 `app/driver` |
| [WEB-SERVICE.md](./WEB-SERVICE.md) | Web 服务、CGI、前端 UI 规范 | 修改 `app/server`、`app/www`、`app/ui` |
| [INSTALL-FRAMEWORK.md](./INSTALL-FRAMEWORK.md) | 安装生命周期回调、FPK 打包规范 | 修改 `cmd/*`、`manifest`、驱动打包 |
| [VERSIONING.md](./VERSIONING.md) | 版本号语义与发布流程 | 每次提交、打 Tag |
| [GIT-CONVENTIONS.md](./GIT-CONVENTIONS.md) | 分支策略与提交信息规范 | 所有 Git 操作 |

## 核心约定速览

- **响应语言**：文档与沟通使用简体中文。
- **单一职责**：每个模块只负责一类关注点，文件超过 200 行必须拆分。
- **文件头版本**：每个源文件顶部标注 `// <relative-path> vX.Y.Z`，修改时同步更新被改动文件。
- **安全红线**：代码与日志不得包含密钥/Token；Web 输入需校验；生产环境强制 HTTPS。
- **自动化优先**：依赖安装、驱动编译、服务启动由安装框架全自动化完成。

## 适用范围

本规范适用于 `asus-fanctl` 仓库内所有文件，无论类型（C/Shell/HTML/JSON/配置）。凡规则冲突，以本文档及其索引的子规范中**更具体**者为准。

---

*文档版本：本文件随项目演进维护，版本号遵循 [VERSIONING.md](./VERSIONING.md)。*

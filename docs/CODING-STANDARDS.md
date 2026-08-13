# 编码与脚本规范（CODING-STANDARDS）

> 适用于本项目所有 Shell、C、前端（HTML/CSS/JS）及配置代码的编写规范。

## 1. 通用原则

- **单一职责**：函数/脚本只做一件事，函数超过 20 行应考虑拆分。
- **可读性优先**：关键逻辑必须添加中文注释；命名清晰表达意图。
- **无密码/密钥**：代码与日志中不得出现 Token、私钥、密码。
- **防御性编程**：外部输入（HTTP 参数、文件路径、设备名）必须先校验再使用。

## 2. Shell 脚本规范（`.sh` / `cmd/*`）

### 2.1 头部与风格
```bash
#!/bin/bash
# <脚本名> - 一句话说明用途
# 详细描述（可选）
set -e   # 出错即退出（守护脚本可酌情放宽）
```

### 2.2 规范要点
- 使用 `bash` 而非 `sh`，变量加引号：`"$VAR"`。
- 日志统一用 `log() { echo "[AsustorControl] $*" | tee -a "$LOG_FILE"; }` 风格。
- 命令存在性检查：`command -v foo &>/dev/null`。
- 路径常量集中定义于脚本顶部（如 `APP_DIR`、`DRIVER_DIR`）。
- 禁止 `eval` 用户输入；路径做目录穿越检查（参考 `app/ui/index.cgi` 的 `..\` 拦截）。
- 后台进程用 `nohup ... >> log 2>&1 &`，并先 `pkill -f` 清理旧实例。

### 2.3 安全
- 解析 `dmidecode`、`uname -r` 等系统信息时做空值兜底。
- 写入 `/etc/modules-load.d`、`/etc/modprobe.d` 需明确注释来源（自动生成）。

## 3. C 语言规范（内核驱动 `app/driver/*.c`）

- 文件头标注路径与版本：`// app/driver/asustor_main.c vX.Y.Z`。
- 遵循 Linux 内核编码风格（`scripts/checkpatch.pl`）。
- 所有 `printk` 使用合适的日志级别（`KERN_INFO`/`KERN_ERR`）。
- `probe`/`remove` 必须成对处理资源申请与释放，避免内存泄漏。
- 新增设备需扩展 DMI 匹配表，并标注是否为 EXPERIMENTAL（参考 `force_device` 机制）。

## 4. 前端规范（`app/www/*`，`app/ui/*`）

- HTML 语义化，`lang="zh-CN"`，CSS 变量集中定义主题色。
- 响应式布局（`grid` + `auto-fit`），移动端可访问。
- JS 通过 `fetch('/api/...')` 与后端交互，错误需 `try/catch` 并提示用户。
- 所有用户可见文案提取为常量，避免散落硬编码。
- 禁止在 JS 中直接拼接系统命令；所有控制经由后端 API。

## 5. JSON 配置规范

- `config/resource`、`config/privilege`、`wizard/config.json` 必须为合法 JSON。
- 权限配置遵循最小权限（`run-as: root` 仅在必要时，普通操作用 `asustorctl` 用户/组）。

## 6. 文件大小约束

- 任何源文件超过 **200 行**必须按职责拆分为更小模块，保持公开 API 稳定。
- 拆分后更新 `ARCHITECTURE.md` 对应条目。

## 7. 质量门禁

- Shell 脚本通过 `shellcheck`。
- C 代码通过内核 `checkpatch` 与编译（无 warning）。
- 前端无控制台 `console.log`/调试语句残留。

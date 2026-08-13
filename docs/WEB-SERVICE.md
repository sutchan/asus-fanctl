# Web 服务与前端规范（WEB-SERVICE）

> 适用于 `app/server/asus-fanctl`（Go 仪表盘）、`app/www/*`（静态资源）、`app/ui/index.cgi`（CGI 入口）。

## 1. 服务组成

| 组件 | 端口 | 职责 |
|------|------|------|
| `app/server/asus-fanctl` | 7681 | Go 编译的 Web 仪表盘，读取 sysfs 展示状态 |
| `app/ui/index.cgi` | 80/443 (ADM) | CGI 入口，托管 `app/www` 静态资源与 `/api/*` |
| `app/www/*` | — | 前端 HTML/CSS/JS 资源 |

## 2. 后端规范（server / cgi）

- **端口**：Web 仪表盘固定 `WEB_PORT=7681`（由 `cmd/main` 注入 `PORT` 环境变量）。
- **API 契约**：
  - `GET /api/status` → `{ fan_rpm, fan_pwm, sys_temp }`
  - `GET /api/leds` → `{ leds: [{ name, brightness }] }`
  - 未知端点返回 `404 {"error": "..."}`。
- **安全**：
  - 所有文件路径经 `..` 穿越检测（参考 `index.cgi` 第 21-28 行）。
  - 仅允许白名单 MIME 类型。
  - 响应显式声明 `Content-Type`（含 `charset=utf-8`）。
- **日志**：输出至 `web.log`，禁止打印密钥。

## 3. 前端规范（www）

- 语言 `zh-CN`，深色主题通过 CSS 变量集中管理（参考 `index.html` `:root`）。
- 响应式卡片布局，适配 NAS 管理界面。
- 通过 `fetch('/api/...')` 拉取数据，`try/catch` 处理异常并展示错误状态。
- 控制操作（调速/LED）统一走后端 API，前端不直连硬件。
- 禁止遗留 `console.log`/`debugger`。

## 4. 启动与停止

- 由 `cmd/main {start|stop|status}` 统一编排：
  - `start`：先 `pkill` 旧实例 → `nohup asus-fanctl &` → 启动风扇守护 → 应用 LED。
  - `status`：`pgrep` 检测进程，返回退出码（Web 运行则 0，否则 3）。
- 修改服务端口须同步更新 `cmd/main` 的 `WEB_PORT` 常量与本规范。

## 5. 可访问性

- 语义化 HTML（`header`/`main`/`section`）。
- 交互元素支持键盘操作，色彩对比度满足 WCAG AA。

## 6. 配置

- 前端可调项（如默认策略）集中在 `app/www/config.js`，不硬编码于 HTML。

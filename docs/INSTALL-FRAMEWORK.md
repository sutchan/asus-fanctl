# 安装框架与生命周期规范（INSTALL-FRAMEWORK）

> 适用于 `cmd/*` 回调脚本、`manifest` 清单、FPK 打包与驱动预编译发布流程。

## 1. FPK 安装生命周期

ASUSTOR ADM 按固定顺序调用以下回调：

| 阶段 | 脚本 | 触发时机 | 职责 |
|------|------|---------|------|
| 预安装 | `cmd/install_init` | 文件落盘前 | 探测 DMI 兼容性（仅告警，不阻断） |
| 安装后 | `cmd/install_callback` | 文件落盘后 | 4 阶段：依赖→驱动→运行时依赖→服务编排 |
| 配置变更 | `cmd/config_callback` | 用户改配置 | 重启守护 + 应用 LED |
| 服务编排 | `cmd/main` | 由回调调用 | `start`/`stop`/`status` 统一管控 |

## 2. `install_callback` 四阶段规范

1. **Phase 1 — 构建依赖**：检测 `make/gcc/cc`，按 distro（apt/apk/yum）安装；自动探测并安装 `linux-headers-$(uname -r)`，失败时尝试软链或告警放行。
2. **Phase 2 — 驱动**：优先复制 `prebuilt/<kernel>/<drv>.ko` 到对应 `kernel/...` 目录；不足 3 个则源码编译（`make` + `make install`）；缺失内核头则 FATAL 退出。
3. **Phase 3 — 运行时依赖**：安装 `lm-sensors`、`smartmontools`、`i2c-tools`、`dmidecode`（失败仅告警）。
4. **Phase 4 — 服务编排**：写 `/etc/modules-load.d/asustor-control.conf` 与 `/etc/modprobe.d/asustor-control.conf`；`modprobe` 加载；复制 `bin/*` 到 `/usr/local/bin`；调用 `cmd/main start`。

## 3. 兼容性探测

- `install_init` 维护已知兼容厂商/型号白名单：
  - `ASUSTOR Inc.`
  - `Insyde` + `GeminiLake`
  - `Intel Corporation` + `Jasper Lake`
- 未匹配时仅警告，提示可用 `force_device` 强映射。
- **AS6404T（Apollo Lake）为 EXPERIMENTAL**：`install_callback` 中通过 `dmidecode` 检测并强制 `force_device=AS61xx`，写入 modprobe 配置并加注释说明。

## 4. manifest 规范

- `manifest` 声明：包名、版本、图标、入口（`cmd/main`/`install_*`）、权限依赖。
- 任何回调脚本路径变更须同步更新 `manifest`。
- 图标引用 `ICON.PNG` / `ICON_256.PNG`。

## 5. 配置与权限

- `config/resource`：应用资源元数据（当前为空对象，扩展时遵循 JSON 规范）。
- `config/privilege`：定义运行身份，默认 `run-as: root`，服务用户 `asustorctl`/`asustorctl` 组（最小权限原则）。
- `wizard/config.json`：安装向导字段，变更须与 `config_callback` 处理逻辑一致。

## 6. 打包与发布产物

- 驱动预编译目录 `app/driver/prebuilt/<kernel>/` 须随源码提交并标注内核版本。
- `asus_fanctl/asus-fanctl.spec` 用于 RPM/NixOS 构建，版本须与 `manifest` 一致。
- 构建默认升级 MINOR 版本（见 [VERSIONING.md](./VERSIONING.md)）。

## 7. 约束

- 所有回调必须 `set -e` 且对可选依赖失败做兜底（不中断主流程）。
- 写入系统目录（`/etc`、`/usr/local/bin`、`/lib/modules`）须记录日志，便于排障。
- 禁止在回调中硬编码设备专属逻辑，应通过 DMI/配置驱动。

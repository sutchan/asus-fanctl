# 内核驱动开发规范（DRIVER-GUIDE）

> 适用于 `app/driver/` 下三个内核模块 `asustor`、`asustor_it87`、`asustor_gpio_it87` 的开发、构建与调试。

## 1. 模块概览

| 模块 | 子系统 | 职责 |
|------|--------|------|
| `asustor` | platform/x86 | 平台设备探测、DMI 匹配、风扇/LED 主控制器 |
| `asustor_it87` | hwmon | 基于 IT87 系列芯片的温度/风扇/电压监测 |
| `asustor_gpio_it87` | gpio | GPIO 扩展（LED/按键）控制 |

## 2. 构建系统

### 2.1 Makefile
- `make` 编译三个 `.ko`。
- `make install` 安装到 `/lib/modules/$(uname -r)/kernel/...` 并 `depmod -a`。
- `make clean` 清理产物。
- 构建变量 `KERNEL_MODULES` 用于指定内核构建目录（Nix 环境注入）。

### 2.2 Nix 支持（`flake.nix`）
- 提供 `nixosModules.default`，暴露 `hardware.asustor.enable` 选项。
- 构建前 `sed -i '/depmod/d' Makefile` 禁用宿主 `depmod`。
- 许可：`gpl2Plus`，基于 `mafredri/asustor-platform-driver`。

## 3. 开发规范

1. **版本头**：每个 `.c` 文件顶部 `// app/driver/<file>.c vX.Y.Z`。
2. **设备匹配**：新增 NAS 型号须扩展 DMI 表；未验证型号使用 `force_device` 临时映射并标注 `EXPERIMENTAL`。
3. **资源配对**：`probe` 中申请的 `device_create`、`gpiochip_add` 等必须在 `remove` 中释放。
4. **日志**：使用 `dev_info`/`dev_err` 带设备上下文，避免裸 `printk`。
5. **sysfs**：属性文件需提供 `show`/`store`，`store` 校验输入范围。

## 4. 本地编译与加载

```bash
cd app/driver
make KERNEL_MODULES=/lib/modules/$(uname -r)/build
sudo make install
sudo modprobe asustor
sudo modprobe asustor_it87
sudo modprobe asustor_gpio_it87
# 查看
ls /sys/class/hwmon/
dmesg | grep asustor
```

## 5. 预编译模块（prebuilt）

- 路径：`app/driver/prebuilt/<kernel-version>/<drv>.ko`。
- 安装框架优先使用 prebuilt，缺失时回退源码编译。
- 提交预编译模块须注明对应内核版本，避免与源码不一致。

## 6. 调试

- `echo 8 > /proc/sys/kernel/printk` 提升日志级别。
- 使用 `bindeb-pkg` 或 `make modules_install` 后 `depmod -a`。
- 卸载：`modprobe -r asustor_gpio_it87 asustor_it87 asustor`。

## 7. 安全与稳定性

- 驱动运行于内核态，**禁止**任何用户态数据未校验直接写入硬件寄存器。
- `copy_from_user` 必须检查长度。
- 不得引入私有权限提升逻辑；遵循 GPL 许可证合规。

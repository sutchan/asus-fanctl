# Asustor Fan & LED Control for FnOS (飞牛OS)

将华硕 AS6604T/AS6602T 等机型的风扇控制和前面板 LED 指示灯迁移到飞牛OS的 FPK 应用包。

## 功能

- **风扇自动温控**：基于 CPU + 系统 + 硬盘三温度源，温差平方算法平滑调速
- **LED 指示灯控制**：绿色状态灯、蓝色电源灯、USB 灯、LAN 灯、硬盘灯
- **Web 仪表盘**：实时显示温度/转速/PWM 占空比
- **设置向导**：可调温度阈值、PWM 范围、检测间隔等参数

## 安装（零人工介入）

### 方式一：直接装 FPK（推荐）
1. 飞牛OS 应用中心 → 上传 `AsustorControl.fpk` → 安装
2. **等待 2-5 分钟**，安装程序会自动：
   - 检测系统内核版本
   - 安装编译依赖（make/gcc）
   - 安装内核头文件（linux-headers）
   - 编译内核驱动模块
   - 安装运行时依赖（lm-sensors、smartmontools）
   - 加载驱动并配置开机自启动
   - 启动风扇温控守护进程
3. **重启设备**使驱动完全生效
4. 打开应用查看 Web 仪表盘

### 方式二：预编译模块（给贡献者）
在有内核 headers 的设备上预先编译 `.ko` 文件放到 `app/driver/prebuilt/<kernel版本>/`，安装时秒级完成，无需联网。

```
app/driver/prebuilt/
├── 5.10.0-trim/
│   ├── asustor.ko
│   ├── asustor_it87.ko
│   └── asustor_gpio_it87.ko
└── 6.1.0-trim/
    └── ...
```

## 构建

```bash
./fnpack build
```

## 支持的机型

- AS6602T / AS6604T / AS6702T / AS6704T / AS6706T
- AS5402T / AS5404T
- 其他使用 IT8625E SuperIO 芯片的华硕 NAS

## 致谢

基于 [mafredri/asustor-platform-driver](https://github.com/mafredri/asustor-platform-driver) 开源驱动。

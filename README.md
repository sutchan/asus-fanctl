# Asustor Fan & LED Control for FnOS (飞牛OS)

将华硕 AS6604T/AS6602T 等机型的风扇控制和前面板 LED 指示灯迁移到飞牛OS的 FPK 应用包。

## 功能

- **风扇自动温控**：基于 CPU + 系统 + 硬盘三温度源，温差平方算法平滑调速
- **LED 指示灯控制**：绿色状态灯、蓝色电源灯、USB 灯、LAN 灯、硬盘灯
- **Web 仪表盘**：实时显示温度/转速/PWM 占空比
- **设置页面**：可调温度阈值、PWM 范围、检测间隔等参数

## 安装

1. 在飞牛OS应用中心上传 `.fpk` 文件安装
2. 重启设备使驱动生效
3. 打开应用查看仪表盘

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

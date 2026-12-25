# 晴川校园 · Summer Campus

一个可以走进教室、沿着走廊转一圈，再飞到看台上空的 3D 校园游戏。用 Godot 4.8 开发，面向 Android，也可以在桌面端打开工程。

**项目已完结** · 公开源码基于构建 196 · [游戏入口](game/project.godot) · [可编辑模型](models/) · [第三方素材](THIRD_PARTY.md)

![用 Blender 工作台渲染的校园建模母版](docs/campus.png)

*上图是 Blender 母版预览。游戏运行时另有材质、植被、照明、家具和局部建筑更新。*

## 体验

- **自由探索**　步行、跑步、跳跃或飞行。首页可以调整画质。
- **星火竞技**　六名角色，个人战、团队战、歼灭战和占领战。支持人机和局域网房间，最多 16 个参赛席位，含电脑角色。
- **模型编辑**　[校园主体](models/Campus.blend)、[教室道具](models/ClassroomProps.blend)和[楼层端部](models/FloorEnd.blend)可分别打开。只想看建模时，无需安装 Godot。

## 运行游戏

1. 在 GitHub 选择 **Code → Download ZIP**，解压到较短的本地路径。也可以使用下方的 Git 命令。
2. 用 Godot 4.8 stable 标准版导入 [game/project.godot](game/project.godot)。首次导入会重建桌面和移动端纹理缓存，所需时间取决于 CPU 和硬盘。
3. 等待导入完成，按 **F5** 从首页启动。Windows 默认使用 Vulkan。若显卡不支持，建议先确认驱动和渲染器兼容性。

```sh
git clone --depth 1 https://github.com/1812245401/SummerCampus.git
cd SummerCampus
godot --headless --path game --import
godot --path game
```

命令示例假定 Godot 可执行文件名是 `godot`。仓库直接存放资源文件，无需 Git LFS。运行游戏不需要先导出 Blender 文件。

| 桌面探索操作 | 输入 |
| --- | --- |
| 移动与转向 | WASD、鼠标 |
| 跑步与跳跃 | Shift、空格 |
| 切换飞行 | F |
| 飞行升降 | E / Q |
| 菜单与返回 | Tab / Esc |

## Android 和局域网

[Android 预设](game/export_presets.cfg)面向 ARM64，采用公开版包名。自行构建时请安装与 Godot 匹配的导出模板、JDK 和 Android SDK，并使用自己的签名。请保留预设中对二进制数据和 JSON 的包含规则。局域网功能适合在可信网络内使用，无公共匹配服务器。

本仓库是可编辑源码归档。公开版调整了标题和标牌，移除了地理配准备注、个人标识、签名材料、原始照片和旧测试包。公开版不提供原签名 APK，也不能用来覆盖安装历史版本。建筑比例、室内布置和人物均有创作成分，请勿用于现实导航。

## 阅读源码

| 文件 | 作用 |
| --- | --- |
| [title183.gd](game/title183.gd) | 首页、设置、角色和模式选择 |
| [campus.gd](game/campus.gd) | 场景加载、资源装配、探索入口 |
| [walker13.gd](game/walker13.gd) | 角色移动 |
| [arena185.gd](game/arena185.gd) · [roles192.gd](game/roles192.gd) | 对局规则和角色配置 |
| [assets](game/assets/) | GLB、渲染资源、音频及运行数据 |
| [模型说明](models/README.md) | Blender 文件与游戏资源的关系 |

文件名中的数字沿用开发时的模块编号，均属于同一份工程。部分生成数据以运行时格式保留，历史工具链和每一步生成脚本未全部收录。

## 启动检查

在仓库根目录完成首次导入后，可以运行以下检查。PowerShell 中请用本机的 Godot 控制台程序替换 `godot`。

```sh
godot --headless --path game --script "$PWD/tests/smoke.gd" -- explore
godot --headless --path game --script "$PWD/tests/smoke.gd" -- solo
```

两项检查都从实际首页进入，等待校园加载和玩家物理更新。第二项还会核对四个模式按钮、局域网入口及一名本地玩家与十五名电脑角色的开局。已在 Windows、Godot 4.8 stable 无窗口模式下通过。三份母版已用 Blender 5.3.1 重新打开。

检查范围不含图形渲染、整局流程、多设备联机和 Android 实机运行。

## 许可

本项目原创代码、原创模型与原创素材按 [MIT License](LICENSE) 开放。字体、外部模型及纹理保留各自许可，详见[来源说明](THIRD_PARTY.md)。项目已停止更新，欢迎 Fork 后继续创作。

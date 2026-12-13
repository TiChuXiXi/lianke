# 练刻 · LianKe

**练刻由 OpenAI Codex 全权设计与开发。** 从产品交互、界面设计到 Flutter 与 Android 代码、自动化测试和打包，均由 Codex 完成。

**[下载 Android 安装包 v1.0.0（55 MiB）](https://github.com/TiChuXiXi/lianke/releases/download/v1.0.0/LianKe-1.0.0.apk)** · [查看最新版本](https://github.com/TiChuXiXi/lianke/releases/latest) · [SHA-256 校验文件](https://github.com/TiChuXiXi/lianke/releases/download/v1.0.0/SHA256.txt)

支持 Android 7.0 及以上。用手机打开下载的 APK，按系统提示安装即可。

练刻是一款离线的 Android 健身计划与打卡应用。你可以把每一组的节奏和休息时间提前排好，训练时跟着倒计时走。比如计划做 10 次俯卧撑，今天做了 8 次，打卡就记 8 次。下次再练，目标仍是 10 次。

## 44 秒看一次训练

https://github.com/user-attachments/assets/9118f88c-bd95-4b9f-9050-5b9b76b71ca1

[下载介绍视频（MP4）](https://raw.githubusercontent.com/TiChuXiXi/lianke/main/docs/media/lianke-intro.mp4) · Android 16 模拟器实录，部分等待时间已加速。视频含中文字幕和原创配乐。

## 按自己的节奏练

<p align="center">
  <img src="docs/media/home.png" width="31%" alt="练刻首页，查看本周打卡与今天的训练动作">
  <img src="docs/media/sets.png" width="31%" alt="俯卧撑编辑页，逐组设置目标和休息">
  <img src="docs/media/session.png" width="31%" alt="训练中的计时圆环、当前组次与暂停按钮">
</p>

1. **排计划。** 从全身力量、核心强化、活力燃脂三套计划开始，也可以新建计划。从动作库选择或自定义动作，拖动排序，选定每周训练日。
2. **逐组设置。** 每组可以按次数或时间训练，组间休息与换动作休息分别设置。先把第一组的配置应用到全部，再改个别组。
3. **开始训练。** 自动计次按设定节奏倒计时。每次用时设为 0 时，做完点「完成本组」。训练中可暂停、跳过本组，或给休息加 15 秒。
4. **核对后打卡。** 自动结束的组会按目标预填，应用不使用传感器识别动作。可以逐组修正实际完成量，写下感受和备注。日历按天统计，训练明细保留每次的计划快照。

### 视频里的俯卧撑计划

| 组次 | 目标 | 每次用时 | 组后安排 |
| --- | ---: | ---: | --- |
| 第 1 组 | 10 次 | 3 秒 | 休息 30 秒 |
| 第 2 组 | 12 次 | 3 秒 | 休息 60 秒 |
| 第 3 组 | 10 次 | 3 秒 | 换动作休息 60 秒，再做哑铃弯举 |

最后一组只使用换动作休息，整套计划结束后直接进入核对页。准备和暂停不计入训练时长。任意一组实际完成量大于 0 就能打卡，达到目标的组另行统计。

## 本地数据

- 无需注册。发布版不申请网络权限，训练时保持屏幕常亮。锁屏或切到后台会自动暂停。
- 每次切换阶段、暂停，以及训练期间约每 4 秒保存一次进度。意外退出后可从首页恢复，最后几秒可能未保存。
- 换机或卸载前，在「训练设置 → 导出备份」保存 JSON 文件。备份包含计划、已确认的记录与偏好，未结束的训练不包含在内。
- 备份是明文文件，请妥善保管。恢复时会先校验，再提示确认是否替换本机数据。

## 从源码运行

支持 Android 7.0（API 24）及以上。项目使用 Flutter 3.44.2、Dart 3.12.2、Android SDK 36、JDK 21 和 Gradle 9.1.0 构建验证。Windows 上建议使用纯英文目录，避免 AOT 编译器无法识别路径。

```sh
git clone https://github.com/TiChuXiXi/lianke.git
cd lianke
flutter pub get
dart analyze
flutter test
flutter run
```

### 构建 APK

```sh
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/app-release.apk`，包名为 `studio.lian.lianke`。默认本地构建使用调试签名。正式发布时，在构建进程中设置 `LIANKE_STORE` 和 `LIANKE_PASSWORD`，分别指定自己的密钥库绝对路径和密码。项目默认密钥别名为 `lianke`，签名配置见 [build.gradle.kts](android/app/build.gradle.kts)。不同签名的 APK 无法互相覆盖安装。

## 源码导航

| 文件 | 负责内容 |
| --- | --- |
| [model.dart](lib/model.dart) | 训练计划、计时和休息规则、阶段推进、记录模型 |
| [home.dart](lib/home.dart) · [editor.dart](lib/editor.dart) | 周历、计划库、动作排序与逐组配置 |
| [player.dart](lib/player.dart) | 训练计时、暂停、进度恢复与打卡核对 |
| [journal.dart](lib/journal.dart) | 历史日历、训练明细、设置与备份 |
| [MainActivity.java](android/app/src/main/java/studio/lian/lianke/MainActivity.java) | Android 文件读写、文件选择器、常亮、振动与提示音 |
| [test](test) | 训练引擎测试与 Flutter 界面测试 |

## 制作与许可

应用中的计划封面和动作插画由 OpenAI 图像生成工具制作，[artwork](artwork) 保留生成提示词。介绍视频由 Codex 录制、剪辑和配乐。

本项目采用 [MIT 许可证](LICENSE)。

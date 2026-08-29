# 构建网络镜像说明

本项目在 Windows 和 Unix 的 Gradle Wrapper 中默认启用国内镜像，但如果调用方已经设置了 `FLUTTER_STORAGE_BASE_URL`，则尊重调用方的值。

## 当前镜像

- Gradle Wrapper：腾讯云 `mirrors.cloud.tencent.com/gradle`
- Android/Gradle Plugin 与公共 Maven 构件：阿里云 Maven
- Flutter Engine Maven 构件：`storage.flutter-io.cn`
- 官方 Google/Maven Central/Gradle Plugin Portal：保留为 fallback

## 为什么不只改 Maven 源

`flutter build apk` 不仅需要 Gradle Wrapper 和 Android/Kotlin 插件，还需要解析 Flutter Engine 的 Maven 构件，例如 `io.flutter:arm64_v8a_debug`。这部分默认来自 `storage.googleapis.com/download.flutter.io`，所以本项目同时在 `android/gradlew.bat` 与 `android/gradlew` 中设置 `FLUTTER_STORAGE_BASE_URL`。

## 使用方式

通常直接执行：

```powershell
flutter build apk --debug
```

如果要临时覆盖项目默认的 Flutter 镜像：

```powershell
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.googleapis.com"
flutter build apk --debug
```

如果构建仍然停留在某个任务，使用以下命令打印具体依赖或任务状态：

```powershell
cd android
.\gradlew.bat assembleDebug --console=plain --info
```

常见判断：

- `Downloading ... gradle-8.12-all.zip`：Gradle Wrapper 分发下载；
- `Downloading ... download.flutter.io`：Flutter Engine 构件下载；
- `compileDebugKotlin`：Kotlin/Android 编译阶段，不再是 Gradle 源本身；
- `mergeDebugResources`：Android 资源处理阶段。

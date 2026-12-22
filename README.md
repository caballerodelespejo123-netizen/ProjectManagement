# 序库 Folio — 极简跨行业项目管理与文件归档工具

面向 **Android**、**Windows 11** 与 **Linux** 三端的极简跨行业项目管理应用，专注于**项目文件统一存放管理**、**项目整体规划**、**时间节点追踪**与**项目完成封存归档**。

## 核心特性

- **14+ 行业开箱模板 & 自定义行业扩展**
  - 内置：工程设计、科研项目、财务管理、人事管理、杂志报刊编辑、医学项目、档案管理、刑事民事案件、小说创作、漫画创作、艺术创作、动画项目（分镜/设定等）、游戏项目（策划/美术/程序构建等）、通用项目。
  - 每个模板预置标准子目录树、行业专属属性字段、推荐时间节点与结项归档核对清单，并支持自由新建/克隆自定义行业模板。
- **双模式真实文件系统管理**
  - **统一工作区**：按行业与编号自动在工作区内建立清晰可读的真实文件夹。
  - **绑定已有目录**：原地纳管现有大文件目录（如 CAD 工程、游戏资产、影像与归档库），不移动不复制原文件，并支持一键补全标准子目录。
  - 支持文件导入、新建目录、新建 Markdown 笔记、版本与状态标签（`核心交付`/`定稿`/`待审核` 等）、星标置顶、重命名/移动、图片与文本内置预览，以及调用系统默认专业软件打开。
- **整体规划 & 时间节点**
  - 项目简介、核心目标、行业专属字段、预期交付物清单、干系人与规划变更日志。
  - 项目级里程碑时间轴与嵌套子任务、跨项目全局甘特概览与到期/逾期提醒。
- **完成封存与安全归档**
  - 结项核对清单、只读封存保护、自动计算全部文件 **SHA-256 校验码**并生成人类可读的 `ARCHIVE_MANIFEST.md` 与 `archive_manifest.json`。
  - 支持一键打包导出便携 `.zip` 归档包，以及独立「归档库」检索与解封恢复。
- **天然适配三端同步**
  - 每个项目的全部元数据以明文保存在各自目录下的 `.folio/project.json` 中。配合 **Syncthing / OneDrive / Nextcloud / NAS** 同步工作区文件夹，即可在 Android、Windows 11、Linux 之间无缝同步，无数据库锁死风险。

## 环境要求与构建

### 1. 拉取依赖与运行测试

```bash
flutter pub get
flutter analyze
flutter test
```

### 2. Android 构建

```bash
flutter build apk --release
# 输出：build/app/outputs/flutter-apk/app-release.apk
```

### 3. Linux 桌面端构建（Ubuntu / Debian）

```bash
sudo apt-get update
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev
flutter build linux --release
# 输出：build/linux/x64/release/bundle/
```

### 4. Windows 11 桌面端构建

在 Windows 11 上安装 Flutter SDK 与 Visual Studio（勾选“使用 C++ 的桌面开发”工作负载）后运行：

```powershell
flutter build windows --release
# 输出：build\windows\x64\runner\Release\
```

仓库同时附带 GitHub Actions 工作流（`.github/workflows/build.yml`），推送代码即可自动并行构建 Android APK、Windows 11 压缩包与 Linux 压缩包。

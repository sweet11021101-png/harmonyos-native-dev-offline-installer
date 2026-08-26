# HarmonyOS Native Dev Offline Installer

面向 ChatGPT/Codex 的 HarmonyOS 原生开发插件离线安装包，让 ChatGPT 能以 DevEco Studio 开发助手的方式处理 ArkTS 编码、编译错误、运行时崩溃和项目创建任务。

<p align="center">
  <img src="docs/images/chatgpt-plugin-overview.png" alt="HarmonyOS Native Dev 插件界面" width="100%">
</p>

<p align="center">
  <img src="docs/images/deveco-code-codegenie.png" alt="DevEco Studio 中的 CodeGenie 与 DevEco Code 界面" width="72%">
</p>

## 项目解决什么问题

通用 AI 在辅助 HarmonyOS 开发时，容易直接套用 TypeScript 或其他前端框架的写法，忽略 ArkTS 的严格类型限制、ArkTSLinter 规则、目标 API 版本和 DevEco Studio 工程结构。面对编译错误、`jscrash`、faultlog 或 hilog 时，如果缺少专门的知识和诊断流程，也往往只能给出宽泛建议。

本项目把面向 HarmonyOS/ArkTS 的知识、诊断脚本和工程模板封装成四项独立技能，使 ChatGPT/Codex 可以：

- 根据 ArkTS 编译信息定位常见语法和类型问题，并给出尽量小的修改方案；
- 在编写 `.ets` 文件前关注工程配置、目标 API 和 ArkTSLinter 约束；
- 从崩溃日志中提取异常类型、错误信息、疑似文件和关键堆栈；
- 根据本机 DevEco Studio SDK 创建可继续开发的原生 ArkTS 工程骨架。

它是 **DevEco Studio 的辅助工具**，不会替代 DevEco Studio、HarmonyOS SDK、编译器、模拟器或真机环境，也不能保证未经实际编译和运行的代码一定通过验证。

## 项目来源

本项目基于鸿蒙官方推出的 **DevEco Code** 所沉淀的知识库与技能整理、提取而成，并封装为可离线安装的 ChatGPT/Codex 插件，目标是让 ChatGPT 更好地辅助 **DevEco Studio** 中的原生 HarmonyOS 应用开发。

> [!IMPORTANT]
> 本仓库是社区整理项目，并非华为官方发布的 ChatGPT 插件，也不代表华为官方立场或背书。HarmonyOS、DevEco Studio、DevEco Code、CodeGenie 等名称及相关商标归其各自权利人所有。

## 主要功能

| 技能 | 适用场景 | 实际能力与输出 |
| --- | --- | --- |
| **ArkTS Error Fixes** | ArkTS/HarmonyOS 编译失败、类型不匹配、空值、对象字面量、接口签名等错误 | 结合错误信息和相关 `.ets` 代码解释原因，并给出针对常见错误模式的修改建议或代码补丁 |
| **ArkTS Grammar Standards** | 编写或修改 ArkTS、从 TypeScript 迁移、开发 ArkUI 组件 | 按 ArkTSLinter 1.1 规则检查常见禁用写法；读取工程配置并关注目标 API；提供 ArkUI、状态、导航、表单等规则和参考方案 |
| **ArkTS Runtime Fix** | 编译成功但启动或交互后闪退、白屏，出现 `jscrash`、faultlog、hilog 或未捕获异常 | 使用随插件提供的 Node.js 脚本解析崩溃证据，提取 `error_type`、`error_message`、`suspected_file`、关键堆栈和建议的下一步；必要时可通过已配置的 `hdc` 查找设备日志 |
| **DevEco Create Project** | 从空目录创建原生 HarmonyOS ArkTS 项目 | 使用随插件提供的工程模板和脚本创建项目；自动从 `DEVECO_HOME` 指向的 SDK 读取默认 API 信息，并返回项目路径、应用名、Bundle Name、API/SDK 信息及验证状态 |

### 能力边界

- ArkUI 组件参考方案中明确验证过的部分以 API 23 为基准；其他 API 版本需要结合本机 SDK 声明核对，插件不会把 API 23 写法直接冒充为其他版本的已验证结果。
- 运行时诊断脚本依赖 Node.js；设备日志收集还依赖可用的 `hdc`、设备连接和调试权限。
- 创建项目要求正确配置 `DEVECO_HOME`，并且应用名必须以英文字母开头，只能包含英文字母、数字或下划线。
- 插件可以修改用户授权范围内的项目文件，但最终结果仍应在 DevEco Studio 中编译、运行和测试。

## 安装方法

### 环境要求

- Windows 版 ChatGPT/Codex 桌面应用，并且左侧可以看到 **Plugins** 入口；
- Windows PowerShell；
- 若要使用运行时诊断脚本，需要安装 Node.js；
- 若要创建、编译、运行或真机调试项目，需要安装 DevEco Studio、HarmonyOS SDK，并为项目创建功能配置 `DEVECO_HOME`。

### 安装步骤

1. 点击 GitHub 页面右上角的 **Code → Download ZIP** 下载本仓库。
2. 完整解压 ZIP。不要直接在压缩包预览窗口中运行文件。
3. 双击根目录中的 `双击安装 HarmonyOS Native Dev.cmd`。
4. 等待安装窗口显示成功，然后完全退出并重新打开 ChatGPT/Codex 桌面应用。
5. 如果脚本没有自动完成最后一步，请打开 **Plugins → Personal → HarmonyOS Native Dev → Install**。
6. 新建聊天，输入 `使用 HarmonyOS Native Dev 帮我检查一个鸿蒙 ArkTS 项目`，确认插件能够被调用。

安装器会把插件复制到当前用户的个人插件目录，并在 Personal 插件源中登记。它不会删除其他插件条目；发现同名旧版本时，会先创建备份再更新。

## 使用方法

安装并重启应用后，在新聊天中直接说明要使用 **HarmonyOS Native Dev**，再提供任务所需的信息。

### 修复编译错误

建议提供：

- DevEco Studio 的完整错误信息；
- 报错文件及相关 `.ets` 代码；
- 项目根目录或 `build-profile.json5`、模块配置；
- 使用的 HarmonyOS API/SDK 版本（如果已知）。

示例提示词：

```text
使用 HarmonyOS Native Dev 修复这个 ArkTS 编译错误。
项目根目录是 D:\Projects\MyApp，请先读取工程配置，再分析 DevEco Studio 输出和相关 .ets 文件，尽量做最小修改。
```

### 分析运行时崩溃

优先提供 `jscrash`、faultlog、hilog 或完整堆栈，以及项目根目录和复现步骤。如果日志证据已经足够，插件会先解析现有日志，不会无目的地收集更多信息。

```text
使用 HarmonyOS Native Dev 分析这个闪退。
项目根目录：D:\Projects\MyApp
崩溃日志：D:\Logs\jscrash.log
复现步骤：打开首页后点击“开始”按钮。
```

### 创建原生 ArkTS 项目

至少提供父目录和英文应用名。API 版本可以显式指定；未指定时，创建脚本会从 `DEVECO_HOME\sdk\default\sdk-pkg.json` 自动检测，不会凭空猜测。

```text
使用 HarmonyOS Native Dev 在 D:\HarmonyProjects 下创建一个名为 HelloWorld 的原生 ArkTS 项目。
API 版本从本机 DevEco SDK 自动检测。
```

如果用户给出中文或其他非 ASCII 应用名，插件会先给出 2～3 个 UpperCamelCase 英文候选名并询问选择，不会擅自创建或把非法名称传给脚本。

## 输入输出示例

以下示例用于说明交互形式。自然语言解释会随项目上下文变化；脚本字段则来自仓库内的实际实现。

### 示例 1：修复 ArkTS 对象字面量错误

**输入**

```text
使用 HarmonyOS Native Dev 修复下面的 ArkTS 错误：
arkts-no-untyped-obj-literals

const config = { timeout: 30 }
```

**代表性输出**

```text
原因：ArkTS 对象字面量需要明确的类型上下文。

interface RequestConfig {
  timeout: number
}

const config: RequestConfig = { timeout: 30 }
```

插件还会结合实际报错位置检查对象是否用于参数、回调返回值或嵌套结构，因为这些位置同样可能需要显式类型。

### 示例 2：解析运行时崩溃日志

**输入**

```text
使用 HarmonyOS Native Dev 分析 D:\Logs\jscrash.log，告诉我异常类型、疑似文件、关键堆栈和下一步。
```

**脚本输出结构示例**

```text
Crash signature detected.
source: D:\Logs\jscrash.log
device: ...
bundle: ...
process: ...
error_type: TypeError
error_message: ...
suspected_file: entry/src/main/ets/pages/Index.ets
keywords: ...

Top stack:
...

Evidence excerpt:
...

next_action: ...
```

在此基础上，助手会回到疑似文件和调用路径，解释根因并建议最小修复；如果日志没有清晰特征，会明确返回 `No clear crash signature detected.`，而不是编造结论。

### 示例 3：创建 HarmonyOS ArkTS 项目

**输入**

```text
使用 HarmonyOS Native Dev 在 D:\HarmonyProjects 创建 HelloWorld 项目，API 版本自动检测。
```

**创建脚本成功输出示例**

```json
{
  "projectRoot": "D:\\HarmonyProjects\\HelloWorld",
  "appName": "HelloWorld",
  "bundleName": "com.example.helloworld",
  "apiLevel": 23,
  "sdkVersion": "<示例机器检测到的 SDK 版本>",
  "modelVersion": "<示例机器检测到的模型版本>",
  "source": "<SDK 元数据来源>",
  "detectedFrom": "<sdk-pkg.json 路径>",
  "devecoHome": "<DEVECO_HOME 实际路径>",
  "verified": true
}
```

`apiLevel`、SDK 版本及相关路径取决于本机环境。若 `DEVECO_HOME` 缺失、SDK 元数据无效、目标目录非空或应用名非法，脚本会返回结构化错误并停止，不会静默覆盖现有项目。

## 安装器行为与安全性

- 不会删除或覆盖其他插件条目；
- 更新同名插件前会备份旧版本；
- 更新个人插件源前会备份已有 `marketplace.json`；
- 配置文件无效时会在更改插件前停止，避免留下部分安装；
- 安装包不包含 ChatGPT 会话、聊天记录或其他会话中上传的项目文件；
- 仓库包含安装器行为测试，覆盖全新安装、已有插件共存、重复安装和异常配置保护。

## 目录结构

```text
HarmonyOS-Native-Dev-Offline-Installer/
├─ README.md
├─ 双击安装 HarmonyOS Native Dev.cmd
├─ Install-HarmonyOSNativeDev.ps1
├─ 安装说明.txt
├─ docs/images/
├─ payload/
│  └─ harmonyos-native-dev/
│     ├─ .codex-plugin/plugin.json
│     └─ skills/
│        ├─ arkts-error-fixes/
│        ├─ arkts-grammar-standards/
│        ├─ arkts-runtime-fix/
│        └─ deveco-create-project/
└─ tests/
   └─ Test-OfflineInstaller.ps1
```

## 卸载

在 ChatGPT/Codex 的 **Plugins** 列表中停用或卸载 **HarmonyOS Native Dev** 即可。

## 许可证

本项目原创部分采用 [MIT License](LICENSE)，版权所有 © 2026 JERRY_SONG。

仓库中已包含独立版权头或许可证声明的第三方文件，继续适用其各自的原许可证。例如，带有华为版权声明的相关脚本和模板文件仍按照其文件头注明的 [Apache License 2.0](LICENSES/Apache-2.0.txt) 授权；根目录的 MIT License 不替代这些既有声明。详见 [第三方声明](THIRD_PARTY_NOTICES.md)。

---

## English summary

HarmonyOS Native Dev is a community-maintained, offline-installable ChatGPT/Codex plugin for assisting native HarmonyOS development in DevEco Studio. Its knowledge base and skills were organized and extracted from material associated with Huawei's DevEco Code.

The plugin covers ArkTS language constraints, common compilation errors, runtime-crash analysis, and native ArkTS project scaffolding. It does not replace DevEco Studio, the HarmonyOS SDK, a compiler, an emulator, or device testing, and it is not an official Huawei plugin or endorsement.

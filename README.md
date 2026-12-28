# Ollama CUDA 13 · RTX 2080 Ti · SM 7.5

**Windows x64 · Ollama 0.40.26 · llama.cpp b13665 · CUDA 13.5.79**

[下载编译好的 Windows 后端](https://github.com/SkAuto2/ollama-rtx2080ti-sm75-cuda13/releases/tag/v0.40.26-sm75.1) · [版本锁定与 SHA-256](versions/v0.40.26.json) · [第三方声明](docs/third-party.md)

Unofficial native SM75 backend for the Windows x64 build of Ollama 0.40.26. Tested on an RTX 2080 Ti (11 GB). Use a separate runtime copy. Other versions have not been verified.

## 选择后端

| 版本 | 适合场景 | 下载 |
|---|---|---|
| 稳定版（默认） | 短对话、显存紧张、优先兼容 | [稳定版](https://github.com/SkAuto2/ollama-rtx2080ti-sm75-cuda13/releases/tag/v0.40.26-sm75.1) |
| v0.3 可选长文版 | 长提示、文档阅读、长上下文取值 | [使用说明及对照数据](docs/long-context.md) · [长文版 ZIP 与校验清单](https://github.com/SkAuto2/ollama-rtx2080ti-sm75-cuda13/releases/tag/v0.3.0-sm75-long) |
| v0.4 可选分块版 | 保留长文加速，同时减少 v0.3 的临时显存 | [实测与用法](docs/compact.md) · [分块版 ZIP 与校验清单](https://github.com/SkAuto2/ollama-rtx2080ti-sm75-cuda13/releases/tag/v0.4.0-sm75-compact) |

本轮同条件复测，M32 对比 v0.3 进程峰值少 64.0 MiB，4K 输入吞吐变化 -4.31%，长生成变化 -1.93%。稳定版仍为默认。

**v0.3 Long Context** is opt-in. It improves prompt processing on the tested 9B model (4K +18.65%, 8K +18.32%) with about 118 MiB extra peak GPU memory. Decode speed was unchanged. [Benchmark and limitations](docs/long-context.md).

下面的下载校验步骤和哈希针对稳定版。v0.3 使用独立清单，勿混用两个版本的 DLL 摘要。

## 使用预编译后端

1. 从 [Ollama 官方发行页](https://github.com/ollama/ollama/releases/tag/v0.40.26) 准备相匹配的 Windows x64 运行时副本。保留原有安装和 CUDA 12 目录。确认副本含 CUDA 13 所需的 cuBLAS 等依赖。
2. 从本项目 Release 下载名称含 `windows-x64` 的 ZIP 与 `SHA256SUMS.txt`。GitHub 自动生成的 Source code 压缩包只含构建脚本。此社区构建未签名，运行前请核对两个摘要。
3. 将 ZIP 解压到空目录。下方 PowerShell 7 命令检查后端及三个基础文件的版本。请先修改示例路径。执行时应位于本仓库根目录。

```powershell
$ErrorActionPreference = 'Stop'
$runtime = 'D:\input\runtime'
$unpacked = 'D:\input\sm75'
$rel = 'lib\ollama\cuda_v13\ggml-cuda.dll'
$ref = (Get-Content .\versions\v0.40.26.json -Raw | ConvertFrom-Json).reference
$files = @{
    (Join-Path $runtime 'ollama.exe') = $ref.server
    (Join-Path $runtime 'lib\ollama\llama-server.exe') = $ref.runner
    (Join-Path $runtime 'lib\ollama\ggml-base.dll') = $ref.base
    (Join-Path $unpacked $rel) = $ref.sha256
}
foreach ($file in $files.Keys) {
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $files[$file]) {
        throw "Version or checksum mismatch at $file"
    }
}
'PASS'
```

4. 确认副本未运行。在副本中另存原始 DLL，然后把解压目录的 `lib\ollama\cuda_v13\ggml-cuda.dll` 复制到副本内相同位置。不要替换整套依赖。通过下文的隔离基准检查实际加载路径和 GPU 层数。回退时停止副本、还原原 DLL，或直接回到原有运行时。
5. 升级 Ollama 后需要重新核对 ABI 并构建。请勿跨版本套用本附件。若遇到运行错误，提交问题前请移除本地路径、模型数据、账户和凭据。

**DLL SHA-256**

```text
176606E99EA27153A85EE564A75E26E96514280B938FDEF794018899E0C8A72E
```

## 构建说明

针对 Windows x64 的独立构建与回环测试脚本。仅 RTX 2080 Ti 11 GB 已通过本机 GPU 测试，其他 Turing 或 SM 7.5 型号待验证。项目没有部署入口。请使用独立工作目录、可信的官方运行时副本和单模型测试库。不要在服务目录、云同步目录或仓库内生成构建树。

## 版本与用途

首条记录见 [versions/v0.40.26.json](versions/v0.40.26.json)。Ollama v0.40.26 固定到 e26e8ad74e547a85e3c723c7410cee2ffe87cedf，llama.cpp b13665 固定到 868803eb50d0c014f8c68a6ab94a877e90920416。沿用官方 llama_cuda_v13_windows 预设和两个兼容补丁，将 CMAKE_CUDA_ARCHITECTURES 覆盖为 75。参考 DLL 中检出 173 个 SM 7.5 ELF 模块和 173 个 PTX 模块。清单附有 nvcc 编译参数与 SASS 样例。

目标是减少只含 PTX 的后端在首次推理时的驱动编译开销。CUDA 13 标识不能证明已载入原生 DLL。应同时验证静态设备代码与推理进程中实际模块的路径、哈希和 GPU 驻留。

## 在 Windows 中使用

使用 PowerShell 7 x64。示例中的 D:\scratch、D:\archives、D:\input 均为占位路径。选择本地短路径，先建空 scratch 目录。每次操作创建新的独立子目录。源码和工具可先人工从清单所列的 URL 下载，以 packages 下的键名保存。下载包总量、展开目录和构建中间文件会占用数 GiB，建议至少预留 12 GiB，基准测试另计模型和运行时副本。

```powershell
pwsh -NoProfile -File .\tests\offline.ps1
pwsh -NoProfile -File .\scripts\build.ps1 -Lab D:\scratch -Archives D:\archives -PrepareOnly
```

构建需先进入 x64 VS 2022 开发者 PowerShell，使用 MSVC 19.44.35230、Windows SDK 10.0.26100.0 和 Git for Windows。参考构建 Git 2.56.1.windows.2。脚本使用经摘要校验的 CUDA 13.5.79 组件、CMake 3.31.10 和 Ninja 1.13.0，仅在进程内设置工具路径。用子进程执行，避免污染当前 shell。若明确同意联网，可用 -Download 替代 -Archives。默认不下载。-ConfigureOnly 会执行配置与补丁检查并在长时间编译前退出。

```powershell
pwsh -NoProfile -File .\scripts\build.ps1 -Tag v0.40.26 -Lab D:\scratch -Archives D:\archives -Jobs 2
```

完整构建会在输出路径下生成 stage 和 review。stage 保留本机待测文件，review 仅含静态检查清单及文本样例。重编生成的 PE 可能有新哈希。仅核验首条记录的原文件时使用 -Reference。静态检查需英文 dumpbin、cuobjdump 13.5.76 以及 nvdisasm。

```powershell
pwsh -NoProfile -File .\scripts\static.ps1 -Lab D:\scratch -Dll D:\input\ggml-cuda.dll -Reference
```

## 隔离基准

准备含 ollama.exe 和 lib\ollama 的同版本完整运行时副本。自编版在副本的 cuda_v13 目录放入已静态核验的后端，保留相容的官方依赖。事先审核其余依赖与来源。模型目录只能存放一个已批准的测试模型，包含 manifests 或 manifests-v2 及 blobs。将环境变量 MODEL_NAME 与 MODEL_DIGEST 设置为本地别名和 64 位十六进制摘要。请在单张空闲 GPU 上执行，脚本以 7,600 MiB 为最低空闲检查值，更大的模型需要另行确认容量。

```powershell
pwsh -NoProfile -File .\scripts\bench.ps1 -Lab D:\scratch -Runtime D:\input\runtime -Models D:\input\models -Model $env:MODEL_NAME -Digest $env:MODEL_DIGEST -Backend cuda13-sm75 -Port 11436 -Rounds 1
```

新 DLL 通过 -DllHash 传入本次静态检查的实际摘要，官方 cuda12、cuda13 同样需要经核实的 -DllHash。脚本只使用 11436 至 11999 中的空闲回环端口，禁云端，复制到新目录再启动，每轮新建服务、用户目录及缓存。只结束自己创建的进程树。每轮 1 次短冷请求、5 次等长热请求，非流式记录完整请求、服务端纳秒指标与 token/s，未记录首字。results.csv 留在本地。测试目录含模型副本及临时身份文件，请勿上传。确认服务停止后仅清理自己的工作子目录。

## 本机参考数据

使用 Huihui-Qwen3.5-9B-abliterated Q4_K_M、16,384 上下文、单并发、batch 512、温度 0、关闭思考。原始实验使用流式短问，20 token 输出上限。三轮 ABC、BCA、CAB，均从新服务和空 CUDA 编译缓存开始，未清系统文件缓存。每组 3 次冷请求，15 次热请求。连续生成另用 1,568 输入、256 输出 token，每组 3 次。表中均为中位数。该表来自先前的完整对照。仓库的精简基准仅用于独立复核。

| 组 | 冷请求 s | 热请求 ms | 生成 token/s |
|---|---:|---:|---:|
| A 官方 CUDA 12 | 3.880 | 285.88 | 89.92 |
| B 官方 CUDA 13 | 96.320 | 284.95 | 89.86 |
| C 自编 CUDA 13 SM75 | 3.594 | 284.93 | 89.73 |

C 相对 B 主要改善首次请求。B 单次复用驱动缓存后耗时 4.341 秒。C 相对 A 的热态变化很小。新复制模型的精简基准曾出现 20.35 秒首请求，首次文件读取状态与驱动编译缓存应分开记录。其他设备与版本不保证相同结果。

## 升级与发布

详见 [升级、回滚与许可检查](docs/upgrade.md)。手动 CI 草案位于 ci/examples，未启用、未上云实跑。工作流只存放短期静态核验证据，不能替代本机 GPU 实测。代码树不包含模型、驱动或运行时二进制。发布附件单独提供针对指定版本的 ggml CUDA 后端及声明文件。

## v0.4 实验复核

[完整记录与逐请求数据](docs/compact.md)。在 PowerShell 7 运行 `pwsh -NoProfile -File .\tests\rescore.ps1` 离线复算。在原基准命令附加 `-ShortPrompts` 可单列流式短问、首字、换题与编号校验。

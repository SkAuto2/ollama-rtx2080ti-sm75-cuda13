# SM75 v0.4 实测 · 生成、短请求与显存

M32 满足预先设定的显存收益和回归要求，作为单独的可选版本发布。 [下载 v0.4 Windows x64 ZIP 与 SHA-256](https://github.com/SkAuto2/ollama-rtx2080ti-sm75-cuda13/releases/tag/v0.4.0-sm75-compact)

**Windows x64, Ollama 0.40.26 only.** M32 reduced median peak GPU process memory by 64 MiB versus v0.3, with 4.3% and 3.9% lower 4K/8K prefill throughput. Generation and short requests did not improve consistently. Prefer v0.3 for maximum prompt throughput, or the stable build for the lowest memory use. FP16 results and generated text can differ.

**使用建议**　短对话、显存最紧时继续用稳定版。长文优先吞吐时用 v0.3。M32 与 v0.3 相比，进程显存峰值中位数减少 64.0 MiB，仍比稳定版多 54.3 MiB。与稳定版相比，M32 的 4K 和 8K 输入吞吐分别变化 +13.29% 和 +13.81%。1.5K 输入相对 v0.3 降低 5.55%，这个辅助指标未设为发布门槛。优先处理这个长度时，建议选 v0.3。其他精度、模型、架构和驱动待测。

## 同一轮的三组数据

| 指标 | 稳定版 A | v0.3 H384 | M32 | M32 相对 v0.3 |
|---|---:|---:|---:|---:|
| 连续生成 token/s | 74.86 | 75.32 | 73.87 | -1.93% |
| 重复短问 ms | 122.66 | 116.25 | 113.65 | -2.24% |
| 重复短问 P95 ms | 140.19 | 129.75 | 136.05 | +4.86% |
| 重复短问首字 ms | 67.55 | 61.00 | 54.91 | -9.98% |
| 换题短问 ms | 135.56 | 133.50 | 135.19 | +1.27% |
| 换题短问 P95 ms | 153.46 | 149.89 | 153.28 | +2.26% |
| 换题短问首字 ms | 91.75 | 89.93 | 92.92 | +3.33% |
| 结构化 JSON ms | 715.00 | 713.49 | 719.92 | +0.90% |
| 结构化 JSON P95 ms | 814.84 | 838.23 | 827.17 | -1.32% |
| 约 1.5K 输入 token/s | 2,355.80 | 2,614.23 | 2,469.22 | -5.55% |
| 约 4K 输入 token/s | 2,481.54 | 2,937.99 | 2,811.38 | -4.31% |
| 约 8K 输入 token/s | 2,438.12 | 2,887.95 | 2,774.94 | -3.91% |
| 4K 首字 ms | 1,729.10 | 1,450.89 | 1,515.77 | +4.47% |
| 8K 首字 ms | 3,444.02 | 2,906.99 | 3,050.12 | +4.92% |
| 模型重载 ms | 3,866.44 | 3,771.67 | 3,860.86 | +2.36% |
| 服务就绪 ms | 2,009.33 | 1,923.77 | 1,920.05 | -0.19% |
| 进程显存峰值中位数 MiB | 6,816.56 | 6,934.91 | 6,870.91 | -64.00 MiB |
| 进程显存最高峰 MiB | 6,816.56 | 6,935.07 | 6,871.16 | -63.91 MiB |
| 全卡最高峰 MiB | 8,941.00 | 8,987.00 | 8,642.00 | -345.00 MiB |
| 全卡最小余量 MiB | 2,087.00 | 2,041.00 | 2,386.00 | +345.00 MiB |

除最大值、最小值和 P95 外均为中位数。P95 用最邻近秩。显存按 Windows GPU 进程专用内存计数器采样，逐进程取峰值，再对三个进程取中位数。全卡由 nvidia-smi 采样，约 233 ms 一次，含桌面等其他占用，可能漏掉短暂尖峰。三轮进程显存分别节省 63.91、64.00、64.00 MiB。连续生成的分块变化为 -1.46%、-0.71%、-1.54%。只有三个独立区块，未作显著性承诺。

## 实验范围

- Windows x64、RTX 2080 Ti 11 GB、Ollama 0.40.26、llama.cpp b13665、CUDA 13.5.79、SM75 原生 SASS 和 PTX。沿用官方预设的编译选项。基准版本为公开的稳定版和 v0.3 长文版。每次运行校验程序、已加载 DLL 路径和摘要、模型 manifest、33/33 GPU、实际上下文和并发。
- 同一 Defiant Fable 9B 普通 Q4_K_M，GGUF SHA-256 为 d33db5e583b9c9251402e876443791bc979f12af934bfb0630eadfb456279f84。上下文 16,384，batch、ubatch 均为 512，并发 1，KV F16，温度 0，seed 752026，禁用思考和草稿解码。所有请求均为本地合成任务。长提示的实际 runner 输入数与 API 计数核对。输入、生成速率各按实际 token 数除以相应阶段纳秒数再乘 10⁹ 计算。
- 先在 18 组进程中筛选，后续单列两种 Q4_K 反量化和两组 v0.3 对照。正式复测按 H384→M32→A、M32→A→H384、A→H384→M32 串行进行。每组每区块新建进程、独立驱动缓存和两次模型加载。未清系统文件缓存。共 414 个配对请求，每版 138 个。包含 6 次模型重载、30 次相同短问、30 次换题短问、36 个中文 JSON、各 6 次三档长提示、12 次长文编号提取、3 次自然结束和 3 次兼容接口。连续生成取 6 次实际产生 256 token 的请求。P95 比较不使用冷加载。正式跑分禁用分析器和调试。
- 同题短问可能命中前缀缓存。换题短问改变首字和编号，检查实际输出。请求用 Windows 本机客户端，首字为首个非空内容。完整耗时含 HTTP 和响应处理，JSON 计到成功解析。CPU 调度和采样会影响短请求。正式判据要求长生成中位数至少提升 3%、两类短问中位数的几何平均耗时至少降低 7%，或进程显存配对峰值节省中位数至少 32 MiB，至少一项三轮同向。若关键时延或 4K、8K、生成吞吐总体劣化超过 5% 且至少两轮也超过 5%，判退化。曾预留更严格的低显存专项条件，三轮均须节省至少 64 MiB，4K 和 8K 吞吐不低于稳定版的 97% 且不低于 v0.3 的 90%。本轮首个区块节省 63.91 MiB，未用该例外。保留所有失败与次优结果。

## 为什么选择这个版本

M32 保留 v0.3 的长输入路径。对 SM75、Q4_K/Q6_K、连续单矩阵、FP16 输出且列数至少 384 的大矩阵，按输出行拆分反量化临时缓冲。预算 32 MiB，分块对齐到 256 行，不能安全分块时沿用上游方式。保留完整 K 维、目标步长和同一 CUDA 流。该预算只针对这一次矩阵转换。未更改 KV、张量精度、模型、上下文或输出工作量。线上服务和默认发布渠道未切换。

- 额外的 Nsight Systems 跟踪按实际 runner PID 核对。4K 首字阶段的 GEMM 内核调用从 1568 增到 3560。长生成阶段量化矩阵向量和浮点矩阵向量内核分别占 M32 累计内核时间约 64.0% 和 27.7%。分块只减小输入转换工作区，单 token 解码沿用旧路径。内核累计时间不等于端到端时间。
- 改变解码循环展开、预取、输出层线程数、短输入矩阵选路和 batch 均未得到足够稳定的全面收益。另用 6 个独立进程专门核实 CUDA Graph 分块 128。重复短问和换题各 30 条每组，综合耗时相对默认分块变化 +2.47%，各轮为 -0.50%、+2.79%、+2.47%。独立复核未支持默认改用 128，保留 512。单独跟踪的 256 token 解码期间，默认版和分块 128 版的 CUDA Graph 启动调用分别为 1,265 次和 4,301 次。
- 结构化格式三组各通过 36/36，严格语义命中分别为 21/36、21/36、21/36，按固定合成标签检查的风险计数为 3、3、3。长文编号各 12/12、12/12、12/12。三项风险均出现在合成的禁止保存题中，错误地返回了状态或当前值。没有连接记忆服务。M32 相比 v0.3 的 18 条长输入中有 6 条输出哈希不同。开放式长文允许不同续写，未把这些答案作语义等价保证。两版另各做 3 次卸载重载、50 次连续请求、自然结束和兼容接口。M32 连续运行时分段内存中位数为 [6806.56, 6810.56, 6810.56, 6810.56, 6810.56] MiB。
- 矩阵级补测使用合成 Q4_K 与 Q6_K、5 种尺寸组合和 384、505、512 列，比较原整块运算与分块运算。51,646,464 个元素中 21,087,835 个位模式不同，最大相对 L2 误差 0.00589637。输出两侧哨兵检查通过。受矩阵形状和 cuBLAS 内核选择影响，同精度也无法保证逐位完全相同。

## 数据与复算

[22 组初筛](v0.4-screen.csv) · [414 条配对数据](v0.4-paired.csv) · [分块结果](v0.4-blocks.csv) · [短请求复核](v0.4-short.csv) · [矩阵数值](v0.4-tile.csv) · [独立跟踪](v0.4-kernels.csv)

在仓库根目录用 PowerShell 7 执行 `pwsh -NoProfile -File .\tests\rescore.ps1` 可离线重算。基准增加 `-ShortPrompts`，在原有测试后发一次单列的流式起始请求，再做 5 次重复和 5 次换题，输出完整时间及首字。这个公开脚本用于单机快速复核，采样密度和正式客户端不同。原有模式保持不变。


## 只在独立副本试用

在 Windows PowerShell 7 的仓库根目录中操作。备好已退出的 Windows x64 Ollama 0.40.26 独立运行时副本和解压到空目录的本版 ZIP。核对目录及 ZIP 摘要后，把示例盘符和路径替换为这两个独立目录。保留 CUDA 13 依赖，版本不符请停止。只修改副本。

```powershell
$ErrorActionPreference = 'Stop'
$runtime = 'D:\input\runtime-copy'
$unpacked = 'D:\input\compact'
$rel = 'lib\ollama\cuda_v13\ggml-cuda.dll'
$base = (Get-Content .\versions\v0.40.26.json -Raw | ConvertFrom-Json).reference
$compact = Get-Content .\versions\v0.40.26-compact.json -Raw | ConvertFrom-Json
$checks = @{
    (Join-Path $runtime 'ollama.exe') = $base.server
    (Join-Path $runtime 'lib\ollama\llama-server.exe') = $base.runner
    (Join-Path $runtime 'lib\ollama\ggml-base.dll') = $base.base
    (Join-Path $unpacked $rel) = $compact.dllSha256
}
foreach ($p in $checks.Keys) {
    if ((Get-FileHash -LiteralPath $p).Hash -ne $checks[$p]) { throw "Mismatch $p" }
}
$dst = Join-Path $runtime $rel
[IO.File]::Copy($dst, "$dst.before-v04", $false)
[IO.File]::Copy((Join-Path $unpacked $rel), $dst, $true)
if ((Get-FileHash -LiteralPath $dst).Hash -ne $compact.dllSha256) { throw 'Copy mismatch' }
```

保留副本中的原版 CUDA 13 依赖。回退时退出该副本，改用未改动的稳定版，或把同目录下的 ggml-cuda.dll.before-v04 复制回 ggml-cuda.dll。不要复制到其他 Ollama 版本。

## 从固定源码构建与测试

使用主说明中的工具链和独立空目录。脚本默认仍构建稳定版。显式传入 -CompactLongContext 才应用本补丁。若希望只配置和验证，可附加 -ConfigureOnly。重编 DLL 的二进制摘要可能不同。

```powershell
pwsh -NoProfile -File .\tests\offline.ps1
pwsh -NoProfile -File .\scripts\build.ps1 -Lab D:\scratch -Archives D:\archives -CompactLongContext -Jobs 2
```

在独立副本中使用单模型测试库，按主说明填写模型别名和 digest。-LongPrompts 附加两轮三种长度的中文输入。稳定版使用稳定 DLL 和对应摘要重复同样的命令。不同模型分词长度会变化。公开快测脚本输出非流式总耗时、实际输入输出长度与速度。正式实验另有流式首字、进程监测及 runner 计数核对。

```powershell
$compact = Get-Content .\versions\v0.40.26-compact.json -Raw | ConvertFrom-Json
pwsh -NoProfile -File .\scripts\bench.ps1 -Lab D:\scratch -Runtime D:\input\runtime-copy -Models D:\input\models -Model $env:MODEL_NAME -Digest $env:MODEL_DIGEST -Backend cuda13-sm75 -DllHash $compact.dllSha256 -Port 11436 -LongPrompts -ShortPrompts
```


本轮由固定源码重编修改的 mm.cu，沿用 v0.3 对应的 mmq.cu 对象和已验证的 171 个其余 CUDA 对象，再重新链接。另用空工作目录检查了公开脚本的干净配置及补丁后文件哈希。没有重复全量编译。重编版 DLL 可能因链接和路径导致哈希变化，复测应传入重编件的实际摘要。本次发布的 DLL SHA-256 如下。

`6A0B418FB1D15727A066000EB9E983DC0D712A87D473C502BEA8B469459D1A94`

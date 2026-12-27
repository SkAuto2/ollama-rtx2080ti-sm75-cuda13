# v0.3 · Long Context for RTX 2080 Ti

[Download for Windows x64](https://github.com/SkAuto2/ollama-rtx2080ti-sm75-cuda13/releases/tag/v0.3.0-sm75-long) · [SHA-256 & versions](../versions/v0.40.26-long.json) · [Third-party notices](third-party.md)

Optional **long-prompt** build of the SM75 backend for Ollama 0.40.26. With a Defiant Fable 9B Q4_K_M test model and a batch size of 512, median prompt throughput improved by 18.65% at 4,089 tokens and 18.32% at 8,177 tokens. The GPU process used about 118 MiB more at peak. Decode stayed near 76.4 tokens/s. Expect numerical and text differences from the original path. Short prompts may see no benefit or a regression. The default build and the previous stable download remain available.

## 适用条件

仅实测 Windows x64、RTX 2080 Ti 11 GB、驱动 621.47、CUDA 13.5.79、Ollama v0.40.26、llama.cpp b13665。文件为未签名社区构建。型号相近、SM 相同或版本号相同均不能替代对基础文件的核验。优先在副本中试用。上下文容量没有增加。

[补丁](../patches/sm75-prefill.patch) 只在计算能力 7.5、非专家矩阵、权重为 Q4_K 或 Q6_K 且矩阵列数至少为 384 时选择上游原有的 cuBLAS 路径。阈值看的是当前运算的列数，通常取决于分批后的实际输入长度。长文本也会拆成小块。小于 384 的 microbatch 可能完全不触发补丁。单列生成保留原来的 MMVQ。没有更换模型、KV 精度或注意力实现。

## 使用

从本版发布附件下载名称含 long 的 ZIP，解压到空目录。按[主说明](../README.md)核对三个基础文件。以下命令在仓库根目录使用 PowerShell 7，检查本版 DLL 并将它安装到**未运行的独立副本**。先设定两个绝对路径。不要对正式安装目录运行。

```powershell
$ErrorActionPreference = 'Stop'
$runtime = 'D:\input\runtime-copy'
$unpacked = 'D:\input\long'
$rel = 'lib\ollama\cuda_v13\ggml-cuda.dll'
$base = (Get-Content .\versions\v0.40.26.json -Raw | ConvertFrom-Json).reference
$long = Get-Content .\versions\v0.40.26-long.json -Raw | ConvertFrom-Json
$checks = @{
    (Join-Path $runtime 'ollama.exe') = $base.server
    (Join-Path $runtime 'lib\ollama\llama-server.exe') = $base.runner
    (Join-Path $runtime 'lib\ollama\ggml-base.dll') = $base.base
    (Join-Path $unpacked $rel) = $long.dllSha256
}
foreach ($p in $checks.Keys) {
    if ((Get-FileHash -LiteralPath $p).Hash -ne $checks[$p]) { throw "Mismatch $p" }
}
$dst = Join-Path $runtime $rel
[IO.File]::Copy($dst, "$dst.before-v03", $false)
[IO.File]::Copy((Join-Path $unpacked $rel), $dst, $true)
if ((Get-FileHash -LiteralPath $dst).Hash -ne $long.dllSha256) { throw 'Copy mismatch' }
```

保留副本中的原版 CUDA 13 依赖。回退时退出该副本，改用未改动的稳定版，或把同目录下的 ggml-cuda.dll.before-v03 复制回 ggml-cuda.dll。不要复制到其他 Ollama 版本。

## 从固定源码构建与测试

使用主说明中的工具链和独立空目录。脚本默认仍构建稳定版。显式传入 -LongContext 才应用本补丁。若希望只配置和验证，可附加 -ConfigureOnly。重编 DLL 的二进制摘要可能不同。

```powershell
pwsh -NoProfile -File .\tests\offline.ps1
pwsh -NoProfile -File .\scripts\build.ps1 -Lab D:\scratch -Archives D:\archives -LongContext -Jobs 2
```

在独立副本中使用单模型测试库，按主说明填写模型别名和 digest。-LongPrompts 附加两轮三种长度的中文输入。稳定版使用稳定 DLL 和对应摘要重复同样的命令。不同模型分词长度会变化。公开快测脚本输出非流式总耗时、实际输入输出长度与速度。正式实验另有流式首字、进程监测及 runner 计数核对。

```powershell
$long = Get-Content .\versions\v0.40.26-long.json -Raw | ConvertFrom-Json
pwsh -NoProfile -File .\scripts\bench.ps1 -Lab D:\scratch -Runtime D:\input\runtime-copy -Models D:\input\models -Model $env:MODEL_NAME -Digest $env:MODEL_DIGEST -Backend cuda13-sm75 -DllHash $long.dllSha256 -Port 11436 -LongPrompts
```

## v0.3 对照结果

新基准使用 Defiant Fable 9B 普通 Q4_K_M。该文件 SHA-256 为 d33db5e583b9c9251402e876443791bc979f12af934bfb0630eadfb456279f84。原生模板、16,384 上下文、单并发、batch 与 ubatch 512、F16 KV、温度 0、seed 752026、关闭思考与推测解码。基线为此前发布的 SM75 稳定版。单 GPU 串行，三独立区块，顺序为稳定→长文、长文→稳定、稳定→长文。每版 108 次请求。两边各测试 6 次重载、30 次热短问、36 条中文 JSON、12 条长文取值、每档 6 次长提示以及自然结束和兼容接口。输出上限和实际计数均核对，前三种长度以不同首字打散前缀，并比对了底层 runner 实际重算数量。每组只有三个独立进程，本机结果不保证外推。

| 指标，中位数 | 稳定版 | v0.3 长文版 | 变化 |
|---|---:|---:|---:|
| 1,569 tokens 输入速度 | 2,375.44 | 2,634.73 | +10.92% |
| 4,089 tokens 输入速度 | 2,495.78 | 2,961.21 | +18.65% |
| 8,177 tokens 输入速度 | 2,464.77 | 2,916.34 | +18.32% |
| 4,089 tokens 首字 | 1,692 ms | 1,444 ms | −248 ms |
| 8,177 tokens 首字 | 3,397 ms | 2,889 ms | −508 ms |
| 8,177 tokens 完整请求，输出 12 tokens | 3,555 ms | 3,048 ms | −507 ms |
| 256 tokens 连续生成 | 76.39 t/s | 76.38 t/s | −0.01% |
| 热短问，实际输出 5 tokens | 118.13 ms | 121.35 ms | +2.73% |
| 中文 JSON 完成 | 696.50 ms | 697.43 ms | +0.13% |
| 模型重载含短问 | 3.707 s | 3.703 s | −0.10% |
| 进程显存峰值 | 6,815 MiB | 6,933 MiB | +118 MiB |

- 三个区块的 4K 吞吐分别提升 17.11%、18.65%、19.27%，8K 提升 16.84%、18.34%、18.71%。全卡采样峰值为 8,731 与 8,848 MiB。最低剩余 2,297 与 2,180 MiB。采样中位间隔约 233 ms。
- 额外的边界实验中，394 个输入 token 的吞吐低了约 5.9%，421 个高了约 11.0%，各两次。不要将一个小样本阈值当成所有机器的分界。
- 两版长文精确取值都为 12/12，完成时间中位数从 1,680 降至 1,520 ms。短中文 JSON 格式均为 36/36，严格语义均为 21/36，其中各 3 个潜在误判。未调用实际记忆系统。连续 50 条 JSON 的格式均合格，严格语义各 29/50，另有三次卸载重载和兼容接口检查。不能依赖这个 DLL 过滤敏感信息或控制业务判断。
- 18 对自由文本长输入中，8 对输出摘要不同。不同矩阵算法可能产生不同的浮点结果，固定种子也不保证逐 token 相同。对比的性能指标以实际 token 数计算。
- 独立 Nsight 轨迹显示，4K 输入中 `mul_mat_q` 的调用数从 1,704 降到 0，GEMM 内核从 0 增至 1,568。256 token 生成阶段两组 `mul_mat_vec_q` 均有 36,720 次调用。跟踪数据不计入正式性能统计。

[逐请求记录](v0.3-paired.csv) · [分组复算](v0.3-blocks.csv) · [GPU 调用摘要](v0.3-kernels.csv)

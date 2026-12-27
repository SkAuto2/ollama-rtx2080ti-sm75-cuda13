# 升级、回滚与发布前审查

1. 从 [Ollama 官方仓库](https://github.com/ollama/ollama) 解析正式发布标签与实际提交，核对 LLAMA_CPP_VERSION 及 [llama.cpp](https://github.com/ggml-org/llama.cpp) 对应提交。只接受经过审阅的正式标签。新增独立 versions 记录，保留旧记录，核对归档 SHA-256、预设与 CMake 文件、补丁摘要、ABI、工具链和运行库。若归档被重新生成，先查明差异。
2. 从 [NVIDIA CUDA Redist](https://developer.download.nvidia.com/compute/cuda/redist/) 复核编译组件与版本，检查 nvcc --list-gpu-code、主机编译器和驱动兼容性。先做最小探针，再用全新目录配置。逐条检查 code=[compute_75,sm_75]。不跳过编译器兼容检查。确认补丁反向检查通过后再编译。
3. 审查 x64、导入表、ELF 与反汇编，保存本次实际哈希。不要用旧 DLL 配新版本。运行时只在新副本中切换 DLL，核对官方程序和基础库摘要。使用相同模型、模板、上下文和采样口径做交替冷测、缓存复用、长提示和连续生成，测试结构化回答、乱码、错误、显存、两次卸载重载。检查真实模块及日志中的 GPU 层数。
4. 失败时停止本次隔离进程，保留失败数据，选回先前验证过的完整官方 CUDA 12 副本并重新验证。部署和回退由使用者自己的管理系统完成，仓库不会修改服务或驱动。
5. CI 草案仅手动触发。启用前复核 Action 提交、Windows 镜像可用性、Git 和 MSVC 版本以及 SDK。托管镜像会变化，缺少指定工具时应停止。预算 180 分钟、至少 12 GiB 空间、最多两个构建任务。构建输出留在临时工作区，只上传 review 内清单及文本，保留三天。禁止自动发布、签名或连接自托管 GPU。CI 成功只代表静态构建验证。
6. 公开前逐项检查 Ollama、llama.cpp 的 LICENSE、版权声明、NOTICE 和 vendored third-party notices。核对源码修改与补丁的许可、NVIDIA Toolkit EULA 和允许再分发清单、cuBLAS 与 CUDA 运行库条款、MSVC Redistributable 和 Windows SDK 权利、构建依赖及模型许可。审查静态链接内容和二进制依赖。另行明确本仓库脚本许可及维护责任。未完成审查时不发布 DLL、运行库、官方程序或模型。
7. 发布前人工复核差异、哈希清单、源提交、工具签名、失败样本与受测设备范围。检查仓库和历史中的密钥、身份信息、设备标识、绝对路径、私有网址、模型与原始日志。未知或未测项明确标出。仅在获得独立授权后才可建立远程仓库或发布版本。

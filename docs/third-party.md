# Upstream and binary notices

This is an independent community build, unaffiliated with Ollama, ggml or NVIDIA. The archive includes the compiled ggml CUDA backend, its version record and attribution notices. It does not bundle the Ollama application, model weights, GPU driver, standalone NVIDIA DLLs, SDK or compiler. The build uses CUDA components. Use any incorporated NVIDIA runtime components only as part of this application, subject to the [NVIDIA CUDA Toolkit EULA](https://docs.nvidia.com/cuda/eula/index.html). No separate rights to the NVIDIA SDK are granted.

- [Ollama source and compatibility patches](https://github.com/ollama/ollama/tree/e26e8ad74e547a85e3c723c7410cee2ffe87cedf)
- [llama.cpp including ggml](https://github.com/ggml-org/llama.cpp/tree/868803eb50d0c014f8c68a6ab94a877e90920416)
- [Build manifest](../versions/v0.40.26.json)

The notices below apply to their respective upstream works. They do not grant a separate license for the repository scripts. Additional upstream vendor notices are included in the binary archive. The reference DLL has embedded source file names from the build environment for diagnostics. These do not configure the runtime path.

## Ollama

MIT License

Copyright (c) Ollama

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## llama.cpp and ggml

MIT License

Copyright (c) 2023-2026 The ggml authors

Additional MIT notices for respective components

Copyright (c) 2023 Jeffrey Quesnelle and Bowen Peng.

Copyright (C) 2024 Intel Corporation

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

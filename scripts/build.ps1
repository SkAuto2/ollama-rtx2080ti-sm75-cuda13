param([Parameter(Mandatory)][string]$Lab,[string]$Tag='v0.40.26',[string]$Archives,
 [switch]$Download,[switch]$LongContext,[switch]$CompactLongContext,[switch]$PrepareOnly,[switch]$ConfigureOnly,[ValidateRange(1,2)][int]$Jobs=2)
. "$PSScriptRoot/common.ps1"
$m=Get-Record $Tag
if($CompactLongContext){
 if($LongContext){throw 'Choose one context variant'}
 $null=Get-CompactRecord $Tag
}
if($LongContext){$null=Get-LongContextRecord $Tag}
if(!$Archives -and !$Download){throw 'Pass archive folder or opt in with -Download'}
$work=New-Workspace $Lab
$env:VSLANG='1033'
$cuda="$work\cuda";$bin="$work\tools";$src="$work\oll";$ll="$work\ll"
$build="$work\build";$stage="$work\stage";$env:TMP=$work;$env:TEMP=$work
$env:GIT_CONFIG_NOSYSTEM='1';$env:GIT_CONFIG_GLOBAL='NUL';$env:GIT_TERMINAL_PROMPT='0'
foreach($k in 'OLLAMA_LLAMA_CPP_SOURCE','NVCC_APPEND_FLAGS','NVCC_PREPEND_FLAGS','CMAKE_TOOLCHAIN_FILE','CUDAFLAGS'){Remove-Item "Env:$k" -ErrorAction SilentlyContinue}
foreach($key in $m.packages.Keys){
 if($key -notmatch '^[a-z0-9_]+\.zip$'){throw 'Unsafe archive name'}
 $pkg=$m.packages[$key]
 $z="$work\$key"
 if($Archives){$z=Join-Path $Archives $key}
 else{Invoke-WebRequest $pkg.source -OutFile $z -MaximumRedirection 0}
 Assert-Hash $z $pkg.sha256
 $archive=[IO.Compression.ZipFile]::OpenRead($z)
 try{
  foreach($entry in $archive.Entries){
   if(!$entry.Name){continue}
   $item=$entry.FullName
   $rel=$item -replace '^[^/]+/',''
   if($key -eq 'oll.zip'){$folder=$src}
   elseif($key -eq 'll.zip'){$folder=$ll}
   elseif($key -eq 'ninja.zip'){if(!$item.EndsWith('/ninja.exe')){continue};$folder=$bin;$rel='ninja.exe'}
   elseif($key -eq 'fastcmake.zip'){if(!$item.StartsWith('cmake/data/')){continue};$folder=$bin;$rel=$item.Substring(11)}
   else{$folder=$cuda}
   if(!$rel -or $rel -match '(^|[\\/])\.\.([\\/]|$)|:' -or [IO.Path]::IsPathRooted($rel)){throw 'Unexpected zip entry'}
   $file=[IO.Path]::GetFullPath("$folder\$rel")
   if(!$file.StartsWith("$folder\")){throw 'Path escape'}
   [void][IO.Directory]::CreateDirectory((Split-Path $file))
   if(!(Test-Path -LiteralPath $file)){[IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$file,$false)}
  }
 }finally{$archive.Dispose()}
}
foreach($k in $m.sourceFiles.Keys){Assert-Hash "$src\$k" $m.sourceFiles[$k]}
if((Get-Content "$src\LLAMA_CPP_VERSION" -Raw).Trim() -cne $m.llama){throw 'Wrong llama.cpp'}
foreach($p in $m.patches){Assert-Hash "$src\llama\compat\$($p.name)" $p.sha256}
$nvcc="$cuda\bin\nvcc.exe"
$env:PATH="$bin;$bin\bin;$cuda\bin;$cuda\bin\x64;$env:PATH"
$env:CUDA_PATH=$cuda;$env:CUDACXX=$nvcc;$env:CUDA_PATH_V13_5=$cuda
$env:NVCC_PREPEND_FLAGS='--use-local-env'
if(!((& $nvcc --version|Out-String).Contains($m.build.nvcc)) -or !((& $nvcc --list-gpu-code) -contains 'sm_75')){throw 'Unexpected CUDA compiler'}
if(!((cmake --version|Out-String).Contains($m.build.cmake)) -or !(ninja --version).StartsWith($m.build.ninja)){throw 'Unexpected CMake/Ninja'}
if($PrepareOnly){return $work}
if($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or $env:WindowsSDKVersion.TrimEnd('\') -ne $m.sdk){throw 'Use x64 Developer PowerShell and pinned Windows SDK'}
$cl=(Get-Command cl.exe).Source
if(!(Get-Item $cl).VersionInfo.FileVersion.StartsWith($m.build.msvc)){throw 'Unsupported cl version'}
$cfg=@('-S',"$src\llama\server",'--preset',$m.build.preset,'-B',$build,'-G','Ninja','--install-prefix',$stage,
 '-DCMAKE_BUILD_TYPE=Release','-DCMAKE_CUDA_ARCHITECTURES=75',"-DCMAKE_CUDA_COMPILER:FILEPATH=$nvcc",
 "-DCUDAToolkit_ROOT:PATH=$cuda",'-DCMAKE_EXPORT_COMPILE_COMMANDS=ON',"-DFETCHCONTENT_SOURCE_DIR_LLAMA_CPP:PATH=$ll",'-DFETCHCONTENT_FULLY_DISCONNECTED=ON')
cmake @cfg | Out-Host
Assert-Native 'configure'
foreach($p in $m.patches){
 git -C $ll apply --reverse --check "$src\llama\compat\$($p.name)"
 Assert-Native 'Ollama compatibility patch'
}
if($LongContext -or $CompactLongContext){Add-LongContextPatch $Tag $ll}
if($CompactLongContext){Add-CompactPatch $Tag $ll}
$cu=@(Get-Content "$build\compile_commands.json" -Raw|ConvertFrom-Json|Where-Object {$_.file.EndsWith('.cu')})
if(!$cu.Count -or @($cu|Where-Object {$_.command -notmatch 'code=\[compute_75,sm_75\]' -or $_.command -match 'compute_(?!75)'}).Count){throw 'Expected native SASS plus PTX'}
if($ConfigureOnly){Write-Host "Verified $($cu.Count) CUDA commands";return $work}
cmake --build $build --config Release --parallel $Jobs --target ggml-cuda |Out-Host
Assert-Native 'compile'
cmake --install $build --config Release --component llama-server --prefix $stage |Out-Host
Assert-Native 'stage'
$dll="$stage\lib\ollama\cuda_v13\ggml-cuda.dll"
$out=& "$PSScriptRoot/static.ps1" -Dll $dll -Tag $Tag -Lab $work
$bundle=New-Item -ItemType Directory -Path "$work\review"
Copy-Item "$out\manifest.json","$out\sass.txt","$out\elf.txt","$out\ptx.txt" $bundle.FullName
$cu[0].command.Replace($work,'<WORK>').Replace($work.Replace('\','/'),'<WORK>') |Set-Content "$work\review\nvcc.txt"
Copy-Item "$PSScriptRoot\..\versions\$Tag.json" $bundle.FullName
if($LongContext -or $CompactLongContext){Copy-Item "$PSScriptRoot\..\versions\v0.40.26-long.json" $bundle.FullName}
if($CompactLongContext){Copy-Item "$PSScriptRoot\..\versions\v0.40.26-compact.json" $bundle.FullName}
Write-Host "Local-only DLL: $dll"
return $bundle.FullName

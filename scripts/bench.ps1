param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Runtime,
 [Parameter(Mandatory)][string]$Models,[Parameter(Mandatory)][string]$Model,
 [Parameter(Mandatory)][string]$Digest,[string]$Tag='v0.40.26',[int]$Port=11436,
 [ValidateSet('cuda12','cuda13','cuda13-sm75')]$Backend='cuda13-sm75',[string]$DllHash,
 [switch]$LongPrompts,[ValidateRange(1,5)][int]$Rounds=1,[ValidateRange(512,32768)][int]$Context=16384)
. "$PSScriptRoot/common.ps1"
Assert-Port $Port
if($LongPrompts -and $Context -ne 16384){throw 'LongPrompts requires the 16384 context preset'}
$m=Get-Record $Tag
if($Digest -notmatch '^[a-f0-9]{64}$' -or $Model -notmatch '^[A-Za-z0-9_.:-]+$'){throw 'Expected local model and digest'}
if(!$DllHash -and $Backend -eq 'cuda13-sm75'){$DllHash=$m.reference.sha256}
$lib=if($Backend -eq 'cuda12'){'cuda_v12'}else{'cuda_v13'}
foreach($dir in $Runtime,$Models){
 if(![io.path]::IsPathFullyQualified($dir) -or ((Get-Item $dir).Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Get-ChildItem $dir -Recurse -Force -Attributes ReparsePoint)){throw 'Expected plain dedicated input trees'}
}
Assert-Hash "$Runtime\ollama.exe" $m.reference.server
Assert-Hash "$Runtime\lib\ollama\llama-server.exe" $m.reference.runner
Assert-Hash "$Runtime\lib\ollama\ggml-base.dll" $m.reference.base
Assert-Hash "$Runtime\lib\ollama\$lib\ggml-cuda.dll" $DllHash
$out=New-Workspace $Lab
foreach($dir in $Runtime,$Models){if($out.StartsWith((Get-Item $dir).FullName+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Lab must be separate from inputs'}}
if(@(Get-ChildItem $Models -Force|Where-Object Name -notin @('blobs','manifests-v2','manifests','metadata')).Count){throw 'Supply only an isolated model store'}
Copy-Item $Models "$out\models" -Recurse
[void](New-Item "$out\runtime\lib\ollama" -ItemType Directory)
$exe="$out\runtime\ollama.exe";Copy-Item "$Runtime\ollama.exe" $exe
Get-ChildItem "$Runtime\lib\ollama" -File|Copy-Item -Destination "$out\runtime\lib\ollama"
Copy-Item "$Runtime\lib\ollama\$lib" "$out\runtime\lib\ollama" -Recurse
$dll="$out\runtime\lib\ollama\$lib\ggml-cuda.dll"
Assert-Hash $dll $DllHash
function Owner {
 $lsn=@(Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue)
 if($lsn.Count -ne 1 -or $lsn[0].LocalAddress -ne '127.0.0.1' -or $lsn[0].OwningProcess -ne $proc.Id -or $proc.HasExited -or $proc.Path -ne $exe -or $proc.StartTime -ne $born){throw 'Unexpected port owner'}
}
$url="http://127.0.0.1:$Port/api"
foreach($i in 1..$Rounds){
 if(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue){throw 'Port busy'}
 $free=[int](nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits)
 if($free -lt $(if($LongPrompts){8400}else{7600})){throw 'Wait for dedicated GPU capacity'}
 $homeDir=(New-Item -ItemType Directory "$out\session-$i").FullName
 $cache=(New-Item -ItemType Directory "$out\cache-$i").FullName
 $si=[Diagnostics.ProcessStartInfo]::new($exe,'serve')
 $si.WorkingDirectory="$out\runtime";$si.UseShellExecute=$false;$si.CreateNoWindow=$true
 $si.Environment.Clear()
 foreach($k in 'WINDIR','SystemDrive','SystemRoot'){$si.Environment[$k]=[Environment]::GetEnvironmentVariable($k)}
 $vars=@{USERPROFILE=$homeDir;HOME=$homeDir;TMP=$homeDir;TEMP=$homeDir;PATH="$out\runtime;$out\runtime\lib\ollama;$out\runtime\lib\ollama\$lib;$env:WINDIR\System32";OLLAMA_HOST="127.0.0.1:$Port";OLLAMA_MODELS="$out\models";OLLAMA_NO_CLOUD='1';OLLAMA_NUM_PARALLEL='1';OLLAMA_CONTEXT_LENGTH="$Context";OLLAMA_KEEP_ALIVE='30m';OLLAMA_NOPRUNE='1';OLLAMA_LLM_LIBRARY=$lib;CUDA_CACHE_PATH=$cache}
 foreach($k in $vars.Keys){$si.Environment[$k]=$vars[$k]}
 $si.RedirectStandardOutput=$true;$si.RedirectStandardError=$true
 $proc=[Diagnostics.Process]::Start($si);$born=$proc.StartTime
 try{
  $stdout=$proc.StandardOutput.BaseStream.CopyToAsync([io.stream]::Null)
  $stderr=$proc.StandardError.BaseStream.CopyToAsync([io.stream]::Null)
  for($n=0;$n -lt 60;$n++){
   if($proc.HasExited){throw 'Server exited'}
   if(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction Ignore){break}
   Start-Sleep -Milliseconds 350
  }
  Owner
  $opts=@{NoProxy=$true;MaximumRedirection=0;TimeoutSec=300}
  if("v$((Invoke-RestMethod @opts "$url/version").version)" -cne $Tag -or (Invoke-RestMethod @opts "$url/ps").models.Count){throw 'Version or cold state mismatch'}
  $tags=@((Invoke-RestMethod @opts "$url/tags").models)
  if($tags.Count -ne 1 -or $tags[0].digest -ne $Digest -or $tags[0].name -ne $Model){throw 'Provide one isolated model'}
  $last=if($LongPrompts){11}else{5}
  foreach($j in 0..$last){
   Owner
   $prompt=if($j){"用中文回答，$($j)周有几天？"}else{'用中文回答，一周有几天？'}
   $cap=20
   $test=if($j){'hot'}else{'reload'}
   if($j -ge 6){
    $idx=($j-6)%3
    $test=@('input-1.5K','input-4K','input-8K')[$idx]
    $repeat=@(55,145,291)[$idx]
    $cap=if($idx -eq 0){256}else{12}
    $prompt=[string]'甲乙丙丁戊己'[$j-6]+('北岭档案馆每周复核入库编号、图书分类、版本和借阅记录。发现缺页时登记原因，再安排补录。' * $repeat)+'请根据上述材料，写出完整的档案管理工作细则，至少八百个汉字。'
   }
   $body=@{model=$Model;stream=$false;think=$false;prompt=$prompt;options=@{num_ctx=$Context;num_batch=512;num_predict=$cap;temperature=0;seed=752026;draft_num_predict=0}}|ConvertTo-Json -Depth 5
   $sw=[Diagnostics.Stopwatch]::StartNew()
   $answer=Invoke-RestMethod @opts "$url/generate" -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType application/json
   $sw.Stop()
   Owner
   $gpu=(Invoke-RestMethod @opts "$url/ps").models[0]
   if(!$answer.done -or !$answer.response -or $gpu.digest -ne $Digest -or $gpu.size_vram -ne $gpu.size -or $gpu.context_length -ne $Context){throw 'Inference or GPU check failed'}
   $kids=@(Get-CimInstance Win32_Process -Filter "ParentProcessId=$($proc.Id)"|Where-Object {$_.ExecutablePath -eq "$out\runtime\lib\ollama\llama-server.exe" -and $_.CreationDate -ge $born.AddSeconds(-1)})
   if($kids.Count -ne 1){throw 'Runner mismatch'}
   $cu=@((Get-Process -Id $kids[0].ProcessId).Modules|Where-Object ModuleName -eq 'ggml-cuda.dll')
   if($cu.Count -ne 1 -or $cu[0].FileName -ne $dll){throw 'Wrong loaded DLL'}
   Assert-Hash $dll $DllHash
   $tps=if($answer.eval_duration -gt 0){1e9*$answer.eval_count/$answer.eval_duration}
   $inputRate=if($answer.prompt_eval_duration -gt 0){1e9*$answer.prompt_eval_count/$answer.prompt_eval_duration}
   [pscustomobject]@{test=$test;input_tokens=$answer.prompt_eval_count;input_tps=$inputRate;limit=$cap;finish=$answer.done_reason;round=$i;request=$j;ms=$sw.Elapsed.TotalMilliseconds;load_ns=$answer.load_duration;prompt_ns=$answer.prompt_eval_duration;eval_ns=$answer.eval_duration;tokens=$answer.eval_count;tps=$tps;hash=$DllHash;backend=$Backend}|Export-Csv -Append "$out\results.csv"
  }
 }catch{
  "round=$i failed=$($_.Exception.GetType().Name)"|Add-Content "$out\failures.txt"
  throw
 }finally{
  if(!$proc.HasExited -and $proc.Path -eq $exe -and $proc.StartTime -eq $born){
   $proc.Kill($true);[void]$proc.WaitForExit(10000)
  }
 }
}
Write-Output "$out\results.csv"

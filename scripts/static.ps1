param([Parameter(Mandatory)][string]$Dll,[Parameter(Mandatory)][string]$Lab,
 [string]$Tag='v0.40.26',[string]$Cuobjdump='cuobjdump.exe',[string]$Dumpbin='dumpbin.exe',[switch]$Reference)
. "$PSScriptRoot/common.ps1"
$m=Get-Record $Tag
$d=(Get-Item -LiteralPath $Dll).FullName
if($Reference){Assert-Hash $d $m.reference.sha256}
$o=New-Workspace $Lab
Push-Location $o
try{
 $hdr=& $Dumpbin /headers $d
 Assert-Native 'PE'
 if(!($hdr -match '8664 machine')){throw 'Expected PE x64 (use English dumpbin)'}
 $hdr|Select-String '8664 machine'|Set-Content pe.txt
 & $Dumpbin /imports $d > imports.txt
 Assert-Native 'imports'
 $imports=Get-Content imports.txt -Raw
 foreach($lib in 'ggml-base.dll','cublas64_13.dll','cublasLt64_13.dll'){if(!$imports.Contains($lib)){throw "Missing $lib"}}
 $ver=& $Cuobjdump --version
 Assert-Native 'cuobjdump'
 if(!($ver -match [regex]::Escape($m.build.cuobjdump))){throw 'Wrong cuobjdump'}
 & $Cuobjdump --all-fatbin --list-elf $d > elf.txt
 Assert-Native 'ELF'
 & $Cuobjdump --all-fatbin --list-ptx $d > ptx.txt
 Assert-Native 'PTX'
 $elf=@(Select-String 'sm_75\.cubin' elf.txt)
 $ptx=@(Select-String 'sm_75\.ptx' ptx.txt)
 if(!$elf.Count -or !$ptx.Count){throw 'SM75 ELF or PTX absent'}
 $name=($elf[0].Line -split ': ')[-1].Trim()
 if($name -notmatch '^ggml-cuda\.\d+\.sm_75\.cubin$'){throw 'Unrecognized ELF'}
 & $Cuobjdump --extract-elf $name $d|Out-Null
 Assert-Native 'extract'
 & $Cuobjdump --dump-sass $name > disassembly.txt
 Assert-Native 'SASS'
 $sample=Get-Content disassembly.txt -TotalCount 60
 if(!($sample -match 'code for sm_75') -or !($sample -match '/\*[0-9a-f]+\*/\s+\w+')){throw 'SASS absent'}
 $sample|Set-Content sass.txt
 $record=[ordered]@{tag=$Tag;sha256=(Get-FileHash $d).Hash;bytes=(Get-Item $d).Length;elf75=$elf.Count;ptx75=$ptx.Count;static=$true;gpuTested=$false}
 if($Reference -and ($elf.Count -ne $m.reference.elf75 -or $ptx.Count -ne $m.reference.ptx75)){throw 'Module count mismatch'}
 $record|ConvertTo-Json|Set-Content manifest.json
 Write-Host "Static checks passed in $o"
 return $o
}finally{Pop-Location}

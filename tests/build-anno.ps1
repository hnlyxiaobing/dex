# Controlled sample build script (fx-anno: annotations + static initial values).
# Usage (from dex/ module root): powershell -File tests/build-anno.ps1 [-Update]
# Output: tests/fixtures/fx-anno.classes.dex (d8 --min-api 21 keeps MethodParameters).
# Tool versions are recorded in tests/ASSETS.md (javac 21.0.9 / d8 8.6.2-dev / android-35).
param([switch]$Update)
$ErrorActionPreference = 'Stop'
$work = Join-Path $PSScriptRoot 'work-anno'          # tests/work-anno (not committed)
$fixDir = Join-Path $PSScriptRoot 'fixtures'
$javac = 'C:\Program Files\Java\jdk-21\bin\javac.exe'
$d8 = 'D:\Android\Sdk\build-tools\35.0.0\d8.bat'
$androidJar = 'D:\Android\Sdk\platforms\android-35\android.jar'
$env:JAVA_HOME = 'C:\Program Files\Java\jdk-21'
New-Item -ItemType Directory -Force -Path $work | Out-Null
Get-ChildItem $work -Recurse -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
$classes = Join-Path $work 'classes'
New-Item -ItemType Directory -Force -Path $classes | Out-Null
# -parameters emits the MethodParameters attribute (-> dalvik/annotation/MethodParameters).
& $javac --release 11 -parameters -encoding UTF-8 -cp $androidJar -d $classes (Join-Path $PSScriptRoot 'src\FxAnno.java')
if ($LASTEXITCODE -ne 0) { throw "javac failed: $LASTEXITCODE" }
$classFiles = Get-ChildItem $classes -Recurse -Filter *.class | ForEach-Object { $_.FullName }
& $d8 --min-api 21 --lib $androidJar --output $work @classFiles
if ($LASTEXITCODE -ne 0) { throw "d8 failed: $LASTEXITCODE" }
$src = Join-Path $work 'classes.dex'
$dst = Join-Path $fixDir 'fx-anno.classes.dex'
$sha = (Get-FileHash $src -Algorithm SHA256).Hash
Write-Output "built $src sha256=$sha"
if ($Update) {
  Copy-Item $src $dst -Force
  Write-Output "updated $dst"
} else {
  if ((Get-FileHash $dst -Algorithm SHA256).Hash -ne $sha) { Write-Output 'DIFF: fixture differs from fresh build' } else { Write-Output 'OK: fixture == fresh build' }
}

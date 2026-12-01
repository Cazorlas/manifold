# Build the standalone Paper C API DLL with the Visual Studio x64 toolchain.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

try {
    $vsRoot = 'C:\Program Files\Microsoft Visual Studio\18\Community'
    $vcvars = Join-Path $vsRoot 'VC\Auxiliary\Build\vcvars64.bat'
    $cmake = Join-Path $vsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
    $ninja = Join-Path $vsRoot 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe'
    foreach ($tool in @($vcvars, $cmake)) {
        if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) {
            throw "Required Visual Studio tool missing: $tool"
        }
    }

    $environment = & $env:ComSpec /d /s /c ('call "' + $vcvars + '" >nul && set')
    if ($LASTEXITCODE -ne 0) { throw "vcvars64.bat failed (exit $LASTEXITCODE)." }
    foreach ($line in $environment) {
        if ($line -match '^([^=]+)=(.*)$') {
            [Environment]::SetEnvironmentVariable($matches[1], $matches[2], 'Process')
        }
    }
    if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64') { throw 'Expected an MSVC x64 environment.' }

    $buildDir = Join-Path $PSScriptRoot 'build-paper'
    $driverDir = Join-Path $buildDir 'driver'
    $outDir = Join-Path $buildDir 'out\win-x64'
    New-Item -ItemType Directory -Force -Path $driverDir, $outDir | Out-Null
    # Directory scope overrides the shared cache default for the core only.
    $wrapper = @"
cmake_minimum_required(VERSION 3.18)
cmake_policy(SET CMP0091 NEW)
project(PaperManifold LANGUAGES CXX)
set(BUILD_SHARED_LIBS OFF)
add_subdirectory("`$`{CMAKE_CURRENT_LIST_DIR}/../.." engine)
set_target_properties(manifoldc PROPERTIES RUNTIME_OUTPUT_DIRECTORY "`$`{CMAKE_BINARY_DIR}/lib")
"@
    [IO.File]::WriteAllText((Join-Path $driverDir 'CMakeLists.txt'), $wrapper, [Text.Encoding]::ASCII)

    $generator = 'NMake Makefiles'
    $makeProgram = (Get-Command nmake.exe -CommandType Application -ErrorAction Stop).Source
    if (Test-Path -LiteralPath $ninja -PathType Leaf) {
        $generator = 'Ninja'
        $makeProgram = $ninja
    }
    $configureArgs = @(
        '-S', $driverDir, '-B', $buildDir, '-G', $generator,
        "-DCMAKE_MAKE_PROGRAM=$makeProgram",
        '-DCMAKE_CXX_COMPILER=cl.exe',
        '-DCMAKE_BUILD_TYPE=Release',
        '-DBUILD_SHARED_LIBS=ON',
        '-DMANIFOLD_PAPER_SHARED_CAPI=ON',
        '-DMANIFOLD_CBIND=ON',
        '-DMANIFOLD_PAR=OFF',
        '-DMANIFOLD_TEST=OFF',
        '-DBUILD_TESTING=OFF',
        '-DMANIFOLD_PYBIND=OFF',
        '-DMANIFOLD_DOWNLOADS=OFF',
        '-DMANIFOLD_DEBUG=OFF',
        '-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded'
    )
    Write-Host "Configuring Release win-x64 with $generator (static core and CRT)."
    & $cmake @configureArgs
    if ($LASTEXITCODE -ne 0) { throw "CMake configure failed (exit $LASTEXITCODE)." }
    & $cmake --build $buildDir --config Release --target manifoldc --parallel 2
    if ($LASTEXITCODE -ne 0) { throw "CMake build failed (exit $LASTEXITCODE)." }

    $dll = Join-Path $buildDir 'lib\manifoldc.dll'
    if (-not (Test-Path -LiteralPath $dll -PathType Leaf)) { throw "Missing build output: $dll" }
    Copy-Item -LiteralPath $dll -Destination (Join-Path $outDir 'manifoldc.dll') -Force
    Write-Host "Built: $(Join-Path $outDir 'manifoldc.dll')"
    exit 0
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
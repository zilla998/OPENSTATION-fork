function Resolve-LinuxAdb {
    param([string]$Requested)

    if ($Requested) {
        if (Test-Path -LiteralPath $Requested -PathType Leaf) {
            return (Resolve-Path -LiteralPath $Requested).Path
        }
        $command = Get-Command -Name $Requested -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($command) { return $command.Source }
        throw "Указанный adb не найден: $Requested"
    }

    $command = Get-Command adb -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }

    foreach ($directory in @("$RootDir/tools", $RootDir, $env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$HOME/Android/Sdk")) {
        if ($directory) {
            $candidate = Join-Path $directory "platform-tools/adb"
            if (Test-Path -LiteralPath $candidate -PathType Leaf) { return (Resolve-Path -LiteralPath $candidate).Path }
        }
    }
    throw "adb не найден. Установите Android Platform Tools или укажите -AdbPath."
}

function Resolve-LinuxAndroidSdk {
    foreach ($directory in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$HOME/Android/Sdk")) {
        if ($directory -and (Test-Path -LiteralPath $directory -PathType Container)) {
            return (Resolve-Path -LiteralPath $directory).Path
        }
    }
    throw "Android SDK не найден. Укажите его каталог в ANDROID_HOME."
}

function Resolve-LinuxJavaHome {
    if ($env:JAVA_HOME -and (Test-Path -LiteralPath "$env:JAVA_HOME/bin/javac" -PathType Leaf)) {
        return (Resolve-Path -LiteralPath $env:JAVA_HOME).Path
    }

    $javac = Get-Command javac -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($javac) {
        $path = & readlink -f -- $javac.Source
        if ($LASTEXITCODE -eq 0) { return (Split-Path -Parent (Split-Path -Parent $path)) }
    }
    throw "JDK не найден. Установите JDK 17 и задайте JAVA_HOME."
}

function Get-LinuxSdkToolPaths {
    param([string]$SdkRoot, [string]$Name)
    Get-ChildItem "$SdkRoot/cmake/*/bin/$Name" -File -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -ExpandProperty FullName
}

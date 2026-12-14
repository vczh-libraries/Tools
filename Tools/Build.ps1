param (
    [String]$Project = "",
    [switch]$Fast
)

. $PSScriptRoot\Common.ps1
. $PSScriptRoot\ProjectVlpp.ps1
. $PSScriptRoot\ProjectVlppOS.ps1
. $PSScriptRoot\ProjectVlppRegex.ps1
. $PSScriptRoot\ProjectVlppReflection.ps1
. $PSScriptRoot\ProjectVlppParser.ps1
. $PSScriptRoot\ProjectVlppParser2.ps1
. $PSScriptRoot\ProjectWorkflow.ps1
. $PSScriptRoot\ProjectGacUI.ps1
. $PSScriptRoot\BuildRelease.ps1

function Write-Title($text) {
    Write-Host $text -ForegroundColor Blue -BackgroundColor White
}

function Update-Binaries-Prepare-CodePack {
    Write-Title "    Preparing CodePack ..."
    if (-not [System.IO.File]::Exists("$PSScriptRoot\CodePack.backup.exe")) {
        if (-not [System.IO.File]::Exists("$PSScriptRoot\CodePack.exe")) {
            if (-not [System.IO.File]::Exists("$PSScriptRoot\.Output\CodePack.exe")) {
                Build-Tool-CodePack
            } else {
                Test-Single-Binary CodePack.exe
            }
        }
        Copy-Item $PSScriptRoot\CodePack.exe $PSScriptRoot\CodePack.backup.exe
    }
}

function Update-Binaries-And-Bundle {
    Write-Title "    Cleaning ..."
    Remove-Item .\CodePack.backup.exe -Force | Out-Null
    Remove-Item .\CodePack.exe -Force | Out-Null
    Remove-Item .\CppMerge.exe -Force | Out-Null
    Remove-Item .\ParserGen.exe -Force | Out-Null
    Remove-Item .\GlrParserGen.exe -Force | Out-Null
    Remove-Item .\GacGen.exe -Force | Out-Null
    Remove-Item .\GacBuild.exe -Force -ErrorAction SilentlyContinue | Out-Null
    Remove-Item .\Reflection32.bin -Force | Out-Null
    Remove-Item .\Reflection64.bin -Force | Out-Null
    Remove-Item .\ReflectionCore32.bin -Force | Out-Null
    Remove-Item .\ReflectionCore64.bin -Force | Out-Null
    Remove-Item .\.Output -Force -Recurse -ErrorAction SilentlyContinue | Out-Null
    New-Item .\.Output -ItemType directory -ErrorAction SilentlyContinue | Out-Null
    
    Update-Binaries-Prepare-CodePack
}

function Task-Vlpp([switch]$Fast) {
    Write-Title Build-Vlpp
    Import-Vlpp
    if (-not $Fast) {
        Build-Vlpp
    }
    Release-Vlpp
}

function Task-VlppOS([switch]$Fast) {
    Write-Title Build-VlppOS
    Import-VlppOS
    if (-not $Fast) {
        Build-VlppOS
    }
    Release-VlppOS
}

function Task-VlppRegex([switch]$Fast) {
    Write-Title Build-VlppRegex
    Import-VlppRegex
    if (-not $Fast) {
        Build-VlppRegex
    }
    Release-VlppRegex
}

function Task-VlppReflection([switch]$Fast) {
    Write-Title Build-VlppReflection
    Import-VlppReflection
    if (-not $Fast) {
        Build-VlppReflection
    }
    Release-VlppReflection
}

function Task-VlppParser([switch]$Fast) {
    Write-Title Build-VlppParser
    Import-VlppParser
    if (-not $Fast) {
        Build-VlppParser
    }
    Release-VlppParser
}

function Task-VlppParser2([switch]$Fast) {
    Write-Title Build-VlppParser2
    Import-VlppParser2
    if (-not $Fast) {
        Build-VlppParser2
    }
    Release-VlppParser2
}

function Task-Workflow([switch]$Fast) {
    Write-Title Build-Workflow
    Import-Workflow
    if (-not $Fast) {
        Build-Workflow
    }
    $rpcStdioScript = Resolve-Path $PSScriptRoot\..\..\Workflow\Test\StartRpcStdio.ps1
    $rpcStdioSkipList = Resolve-Path $PSScriptRoot\..\..\Workflow\Test\StartRpcStdio_SharedMemspSkipList.txt
    $powerShell = (Get-Process -Id $PID).Path
    Start-Process-And-Wait (,(
        $powerShell,
        "-NoProfile -ExecutionPolicy Bypass -File `"$rpcStdioScript`" -SkippedTestCaseListFile `"$rpcStdioSkipList`" -Configuration Release -Platform x64"
    )) $true
    Release-Workflow
}

function Task-GacUI([switch]$Fast) {
    Write-Title Build-GacUI
    Import-GacUI
    Build-GacUI -Fast:$Fast
    Release-GacUI
}

function Task-Update-Repos {
    Write-Title Update-Binaries-And-Bundle
    Update-Binaries-And-Bundle
}

function Task-Update-ReleaseRepo {
    Write-Title Build-Release
    Build-Release-Update
}

function Task-Verify-Workflow {
    Write-Title Build-Release-Verify-Workflow
    Build-Release-Verify-Workflow
}

function Task-Verify-Xml {
    Write-Title Build-Release-Verify-GacUI-Xml
    Build-Release-Verify-GacUI-Xml
}

function Task-Verify-Cpp([switch]$Fast) {
    Write-Title Build-Release-Verify-GacUI-Cpp
    Build-Release-Verify-GacUI-Cpp $False -Fast:$Fast
}

function Task-Verify-Cpp-OpenFolders([switch]$Fast) {
    Write-Title Build-Release-Verify-GacUI-Cpp
    Build-Release-Verify-GacUI-Cpp $True -Fast:$Fast
}

function Task-Check-Unsubmitted-Repos {
    Write-Title "    Check Repo ..."
    & $PSScriptRoot\CheckRepo.ps1 CheckAll
}

# Verify UseMultiToolTask environment variable
$useMultiToolTask = [System.Environment]::GetEnvironmentVariable('UseMultiToolTask')
if ($null -eq $useMultiToolTask) {
    throw "Environment variable 'UseMultiToolTask' does not exist. Please set it to 'true'."
}
if ($useMultiToolTask -ne 'true') {
    throw "Environment variable 'UseMultiToolTask' is '$useMultiToolTask', expected 'true'."
}

# Prevent from displaying "Debug or Close Application" dialog on crash
$dontshowui_key = "HKCU:\Software\Microsoft\Windows\Windows Error Reporting"
$dontshowui_value = (Get-ItemProperty $dontshowui_key).DontShowUI
Set-ItemProperty $dontshowui_key -Name DontShowUI -Value 1
Push-Location $PSScriptRoot | Out-Null

try {
    switch ($Project) {
        "" {
            $time_update = [DateTime]::Now
            Task-Update-Repos; [Console]::ResetColor()

            $time_vlpp = [DateTime]::Now
            Task-Vlpp -Fast:$Fast; [Console]::ResetColor()

            $time_vlpp_os = [DateTime]::Now
            Task-VlppOS -Fast:$Fast; [Console]::ResetColor()

            $time_vlpp_regex = [DateTime]::Now
            Task-VlppRegex -Fast:$Fast; [Console]::ResetColor()

            $time_vlpp_reflection = [DateTime]::Now
            Task-VlppReflection -Fast:$Fast; [Console]::ResetColor()

            $time_vlpp_parser = [DateTime]::Now
            Task-VlppParser -Fast:$Fast; [Console]::ResetColor()

            $time_vlpp_parser2 = [DateTime]::Now
            Task-VlppParser2 -Fast:$Fast; [Console]::ResetColor()

            $time_workflow = [DateTime]::Now
            Task-Workflow -Fast:$Fast; [Console]::ResetColor()

            $time_gacui = [DateTime]::Now
            Task-GacUI -Fast:$Fast; [Console]::ResetColor()

            $time_release = [DateTime]::Now
            Task-Update-ReleaseRepo; [Console]::ResetColor()
            Task-Verify-Workflow; [Console]::ResetColor()
            Task-Verify-Xml; [Console]::ResetColor()
            Task-Verify-Cpp -Fast:$Fast; [Console]::ResetColor()

            $time_finished = [DateTime]::Now
            Write-Title Finished!
            Write-Host "Update       : $time_update, Elapsed: $((New-TimeSpan $time_update $time_vlpp).ToString())"
            Write-Host "Vlpp         : $time_vlpp, Elapsed: $((New-TimeSpan $time_vlpp $time_vlpp_os).ToString())"
            Write-Host "  OS         : $time_vlpp_os, Elapsed: $((New-TimeSpan $time_vlpp_os $time_vlpp_regex).ToString())"
            Write-Host "  Regex      : $time_vlpp_regex, Elapsed: $((New-TimeSpan $time_vlpp_regex $time_vlpp_reflection).ToString())"
            Write-Host "  Reflection : $time_vlpp_reflection, Elapsed: $((New-TimeSpan $time_vlpp_reflection $time_vlpp_parser).ToString())"
            Write-Host "  Parser     : $time_vlpp_parser, Elapsed: $((New-TimeSpan $time_vlpp_parser $time_vlpp_parser2).ToString())"
            Write-Host "  Parser2    : $time_vlpp_parser2, Elapsed: $((New-TimeSpan $time_vlpp_parser2 $time_workflow).ToString())"
            Write-Host "Workflow     : $time_workflow, Elapsed: $((New-TimeSpan $time_workflow $time_gacui).ToString())"
            Write-Host "GacUI        : $time_gacui, Elapsed: $((New-TimeSpan $time_gacui $time_release).ToString())"
            Write-Host "Release      : $time_release, Elapsed: $((New-TimeSpan $time_release $time_finished).ToString())"
            Write-Host "Total        : $((New-TimeSpan $time_vlpp $time_finished).ToString())"
            
            Task-Check-Unsubmitted-Repos
        }
        "Vlpp" {
            Update-Binaries-Prepare-CodePack
            Task-Vlpp -Fast:$Fast
        }
        "VlppOS" {
            Update-Binaries-Prepare-CodePack
            Task-VlppOS -Fast:$Fast
        }
        "VlppRegex" {
            Update-Binaries-Prepare-CodePack
            Task-VlppRegex -Fast:$Fast
        }
        "VlppReflection" {
            Update-Binaries-Prepare-CodePack
            Task-VlppReflection -Fast:$Fast
        }
        "VlppParser" {
            Update-Binaries-Prepare-CodePack
            Task-VlppParser -Fast:$Fast
        }
        "VlppParser2" {
            Update-Binaries-Prepare-CodePack
            Task-VlppParser2 -Fast:$Fast
        }
        "Workflow" {
            Update-Binaries-Prepare-CodePack
            Task-Workflow -Fast:$Fast
        }
        "GacUI" {
            Update-Binaries-Prepare-CodePack
            Task-GacUI -Fast:$Fast
        }
        "Update-Prepare-CodePack" {
            Update-Binaries-Prepare-CodePack
        }
        "Release" {
            Task-Update-ReleaseRepo
            Task-Verify-Workflow
            Task-Verify-Xml
            Task-Verify-Cpp-OpenFolders -Fast:$Fast
            Task-Check-Unsubmitted-Repos
        }
        "UpdateRelease" {
            Task-Update-ReleaseRepo
            Task-Check-Unsubmitted-Repos
        }
        "VerifyReleaseWorkflow" {
            Task-Verify-Workflow
            Task-Check-Unsubmitted-Repos
        }
        "VerifyReleaseXml" {
            Task-Verify-Xml
            Task-Check-Unsubmitted-Repos
        }
        "VerifyReleaseCpp" {
            Task-Verify-Cpp-OpenFolders -Fast:$Fast
            Task-Check-Unsubmitted-Repos
        }
        "VerifyRelease" {
            Task-Verify-Workflow
            Task-Verify-Xml
            Task-Verify-Cpp-OpenFolders -Fast:$Fast
            Task-Check-Unsubmitted-Repos
        }
        default {
            throw "Unknown project `"$Project`". Project can be either unspecified or one of the following value: Vlpp, VlppOS, VlppRegex, VlppReflection, VlppParser, VlppParser2, Workflow, GacUI, Update-Prepare-CodePack, Release(UpdateRelease + VerifyRelease(VerifyReleaseWorkflow + VerifyReleaseXml + VerifyReleaseCpp))."
        }
    }
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    throw
}
finally {
    Pop-Location | Out-Null
    Set-ItemProperty $dontshowui_key -Name DontShowUI -Value $dontshowui_value
    [Console]::ResetColor()
}

<#
.SYNOPSIS
    Update the ARMv8-A ports from the generic ARMv8-A port.

.DESCRIPTION
    Generate ports, examples and tests from common files.

.EXAMPLE
    To update the ThreadX ports for the source tree run:
    pwsh -Command .\update.ps1 -PortSets tx -CopyCommonFiles -CopyPortFiles -CopyExample -PatchFiles

    To update the ThreadX ports for the test tree run:
    pwsh -Command .\update.ps1 -PortSets tx -CopyCommonFiles -CopyPortFiles -CopyExample -CopyValidationTest -CopyRegressionTest -PatchFiles

.LINK
    https://azure.com/rtos

.NOTES
    Author: Andres Mlinar
    Date:   2021
#>

[CmdletBinding(PositionalBinding=$false)] Param(

    [string]
    #The script root directory, if not specified it defaults to this script's directory
    $ScriptDir = $PSScriptRoot,

    [Parameter(Mandatory)]
    [ValidateSet(
        "tx", "tx_smp",
        "txm", "txm_smp"
    )]
    [string[]]
    #Specify the flavor or flavors of ThreadX to generate. Options are: tx, tx_smp, txm, txm_smp
    $PortSets,

    [switch]
    #Copy common files
    $CopyCommonFiles = $false,

    [switch]
    #Copy port files
    $CopyPortFiles = $false,

    [switch]
    #Copy the example
    $CopyExample = $false,

    [switch]
    #Copy the validation tests
    $CopyValidationTest = $false,

    [switch]
    #Copy the regression tests
    $CopyRegressionTest = $false,

    [switch]
    #Copy port files
    $PatchFiles = $false,

    [string]
    #The output log directory
    $LogDir = $( Join-Path $PSScriptRoot 'log' )

)

$ErrorActionPreference = "Stop"

Write-Host "Update the ARMv8 ports"

Write-Verbose ("Script directory: $ScriptDir")
Write-Verbose ("Port sets: $PortSets")
Write-Verbose ("Copy common files: $CopyCommonFiles")
Write-Verbose ("Copy port files: $CopyPortFiles")
Write-Verbose ("Copy example: $CopyExample")
Write-Verbose ("Copy validation test: $CopyValidationTest")
Write-Verbose ("Copy regression test: $CopyRegressionTest")
Write-Verbose ("Patch files: $PatchFiles")
Write-Verbose ("LogDir: $LogDir")

$cores = @("cortex_a34", "cortex_a35", "cortex_a53", "cortex_a55", "cortex_a57", "cortex_a65", "cortex_a65ae", "cortex_a72", "cortex_a73", "cortex_a75", "cortex_a76", "cortex_a76ae", "cortex_a77")

# Cortex-A78 ships as an SMP port only: ports_smp\cortex_a78_smp exists but
# ports\cortex_a78 does not. Listing it separately keeps the generator from
# creating a ThreadX port that the tree has never had.
$cores_smp_only = @("cortex_a78")

$compilers = @("ac6", "gnu")
$patches = @(
    ,('example_build\tx\.cproject', (
        (('value="cortex-a35"'), ('value="cortex-$($core_short_lower)"')),
        (('Cortex-A35.AArch64.ARMv8.Neon.Crypto'), ('Cortex-$($core_short_upper).AArch64.ARMv8.Neon.Crypto'))
    ))
)

# Create the log directory if it doesn't already exists
If (-Not (Test-Path -Path $LogDir -PathType Container)) {
    $LogDirObject = New-Item -Path $LogDir -ItemType Directory
}

Function Copy-FilesVerbose {
    [CmdletBinding()] Param (
        [string] $source,
        [string] $destination_directory
    )
    Write-Verbose ("Copying common files...")
    Write-Verbose ("Copy: " + $source + " -> " + $destination_directory)
    Copy-Item -Path $source -Destination $destination_directory -Recurse -Force
    Write-Verbose("Done.")
}

ForEach ($PortSet in $PortSets) {
    If ($PortSet -in @("txm", "txm_smp")) {
        # The module ports have their own kernel and module library sources.
        If ($CopyExample) {
            $moduleSuffix = ""
            $moduleSmp = "OFF"
            $moduleCores = "1"
            If ($PortSet -eq "txm_smp") {
                $moduleSuffix = "_smp"
                $moduleSmp = "ON"
                $moduleCores = "4"
            }
            $moduleExample = "..\..\ports_module\cortex_a35${moduleSuffix}\gnu\example_build"
            New-Item -Path $moduleExample -ItemType Directory -Force | Out-Null
            ForEach ($file in @("board.h", "boot.S", "vectors.S", "mmu.c", "gic.c", "timer.c", "uart.c", "registers.S")) {
                Copy-FilesVerbose -source "threadx\example\gnu\$file" -destination_directory $moduleExample
            }
            If ($PortSet -eq "txm_smp") {
                Copy-FilesVerbose -source "threadx_smp\example\gnu\smp_boot.S" -destination_directory $moduleExample
            }
            Copy-FilesVerbose -source "threadx_modules\example\gnu\*" -destination_directory $moduleExample
            $readme = (Resolve-Path -LiteralPath (Join-Path $moduleExample "readme.md")).ProviderPath
            $content = [IO.File]::ReadAllText($readme)
            $content = $content.Replace("@PORT_SUFFIX@", $moduleSuffix).Replace("@SMP@", $moduleSmp)
            [IO.File]::WriteAllText($readme, $content.Replace("@CORES@", $moduleCores))
        }
        continue
    }
    If ($PortSet -eq "tx_smp") {
        $PortSetCores = $cores + $cores_smp_only
    } Else {
        $PortSetCores = $cores
    }

    ForEach ($core in $PortSetCores) {
        Switch ($PortSet) {
            "tx" { $core_directory = "..\..\ports\" + $core }
            "tx_smp" { $core_directory = "..\..\ports_smp\" + $core + "_smp" }
            Default {}
        }
        ForEach ($compiler in $compilers) {
            $compiler_directory = $core_directory + "\" + $compiler
            Write-Verbose ("Compiler directory: $compiler_directory")
            $compiler_directory_object = New-Item -Path $compiler_directory -ItemType "directory" -Force

            $destination_directory = $compiler_directory

            If ($CopyCommonFiles) {
                Copy-FilesVerbose -source "threadx\common\*" -destination_directory $destination_directory
            }

            If ($CopyPortFiles) {
                Copy-FilesVerbose -source "threadx\ports\$compiler\*" -destination_directory $destination_directory
            }

            If ($PortSet -eq 'tx_smp') {
                If ($CopyCommonFiles) {
                    Copy-FilesVerbose -source "threadx_smp\common\*" -destination_directory $destination_directory
                }
                If ($CopyPortFiles) {
                    Copy-FilesVerbose -source "threadx_smp\ports\$compiler\*" -destination_directory $destination_directory
                }
            }

            If ($PortSet -in @("tx", "tx_smp") -and $compiler -eq "gnu" -and $CopyExample) {
                $targetCore = $core -Replace "^cortex_",""
                $qemuCore = switch -Regex ($targetCore) {
                    "^a34$" { "a35" }
                    "^a73$" { "a72" }
                    "^a(65|65ae|75|76ae|77|78)$" { "a76" }
                    default { $targetCore }
                }
                $exampleDir = Join-Path $destination_directory "example_build"
                New-Item -Path $exampleDir -ItemType Directory -Force | Out-Null
                Copy-FilesVerbose -source "threadx\example\gnu\*" -destination_directory $exampleDir
                If ($PortSet -eq "tx_smp") {
                    Copy-FilesVerbose -source "threadx_smp\example\gnu\*" -destination_directory $exampleDir
                }
                If ($qemuCore -eq $targetCore) {
                    $modelNote = "QEMU emulates the target Cortex-$($targetCore.ToUpperInvariant()) directly."
                } Else {
                    $modelNote = "QEMU uses Cortex-$($qemuCore.ToUpperInvariant()) as a stand-in for Cortex-$($targetCore.ToUpperInvariant())."
                }
                $readme = (Resolve-Path -LiteralPath (Join-Path $exampleDir "readme.md")).ProviderPath
                $content = [IO.File]::ReadAllText($readme)
                $content = $content.Replace("@TARGET@", $targetCore.ToUpperInvariant())
                $content = $content.Replace("@CORE@", $targetCore).Replace("@QEMU_CORE@", $qemuCore)
                [IO.File]::WriteAllText($readme, $content.Replace("@MODEL_NOTE@", $modelNote))
            }

            If ($PatchFiles) {
                ForEach ($patch in $patches) {
                    $core_short = $core -Replace "cortex_",""
                    $core_short_upper = $core_short.ToUpper()
                    $core_short_lower = $core_short.ToLower()
                    ForEach ($patch in $patches) {
                        $path = $destination_directory + "\" + $patch[0]
                        Write-Verbose("Patching file: $path")
                        If (Test-Path -Path $path -PathType leaf) {
                            $content = Get-Content -Path $path
                            ForEach ($replacement in $patch[1]) {
                                $original = $replacement[0]
                                $substitute = $replacement[1]
                                $original = $ExecutionContext.InvokeCommand.ExpandString($original)
                                $substitute = $ExecutionContext.InvokeCommand.ExpandString($substitute)
                                Write-Verbose("`tpatch: `"$original`" -> `"$substitute`"")
                                $content = $content -creplace $original,$substitute
                            }
                            Set-Content -Path $path -Value $content -Encoding ascii
                            Write-Verbose("Patched.")
                        } Else {
                            Write-Verbose("File not found.")
                        }
                    }
                }
            }
        }
    }
}

# Azure RTOS ThreadX CI/CD system

**The old Azure RTOS ThreadX CI/CD script and README are preserved with the .old extension**

This directory contains a collection of files to execute test for continuos integration and continuous delivery of Azure RTOS ThreadX.

This directory contains documentation, scripts and auxiliary files (expected test results, etc).

The Azure RTOS ThreadX CI/CD system can be used in various scenarios:
* Setting up the environment for a toolchain
* Cleaning up the local repository
* Building locally or on the pipeline
* Smoke testing examples (on the native IDE)
* Testing an example on a generic architecture simulator (like ARM FVP)
* Running the certification test suite on a port
* Testing locally during development
* Testing automatically on the DevOps pipeline
* Testing ports
* Testing examples
* Testing one or more ports
* Verifying the ports build
* Verifying that examples one or more ports during development

There are several operations that can be performed by the CI/CD system:
* CheckCompliance: perform compliance checks (only debug configurations, valid comments, ...)
* StartCLI: start a CLI environment.
* RealClean: remove all generated files.
* Clean: remove all build generated files.
* Build: compile examples using using the toolchain IDE, project, workspace, etc.
* Test: smoke test examples with the toolchain simulator.
* PlatformTest: test examples using the platform simulator, like the ARM FVP platform.
* CertificationTest: test examples using the certification test suite.
* HardwareTest: test examples using attached hardware.

## Armv7-A single-core GNU examples

These examples use CMake and CTest. Each port's example README gives the
build commands and the QEMU model used for its tests.

| Build target | QEMU machine | QEMU CPU |
| --- | --- | --- |
| [Cortex-A5](../../ports/cortex_a5/gnu/example_build/readme.md) | `vexpress-a9` | Cortex-A9 stand-in |
| [Cortex-A7](../../ports/cortex_a7/gnu/example_build/readme.md) | `virt`, GICv2 | Cortex-A7 |
| [Cortex-A8](../../ports/cortex_a8/gnu/example_build/readme.md) | `realview-pb-a8` | Cortex-A8 |
| [Cortex-A9](../../ports/cortex_a9/gnu/example_build/readme.md) | `vexpress-a9` | Cortex-A9 |
| [Cortex-A12](../../ports/cortex_a12/gnu/example_build/readme.md) | `virt`, GICv2 | Cortex-A15 stand-in |
| [Cortex-A15](../../ports/cortex_a15/gnu/example_build/readme.md) | `virt`, GICv2 | Cortex-A15 |
| [Cortex-A17](../../ports/cortex_a17/gnu/example_build/readme.md) | `virt`, GICv2 | Cortex-A15 stand-in |

## Armv7-A SMP GNU examples

CTest runs each example with four cores on the QEMU machine shown below.
The example README gives the build and test commands.

| Build target | QEMU machine | QEMU CPU |
| --- | --- | --- |
| [Cortex-A5 SMP](../../ports_smp/cortex_a5_smp/gnu/example_build/readme.md) | `vexpress-a9` | Cortex-A9 stand-in |
| [Cortex-A7 SMP](../../ports_smp/cortex_a7_smp/gnu/example_build/readme.md) | `virt`, GICv2 | Cortex-A7 |
| [Cortex-A9 SMP](../../ports_smp/cortex_a9_smp/gnu/example_build/readme.md) | `vexpress-a9` | Cortex-A9 |

## Armv8-A single-core GNU examples

The examples in this table use CMake and run through CTest on QEMU `virt`
with GICv3. Build and run instructions are in each port's example README.

| Build target | QEMU CPU |
| --- | --- |
| [Cortex-A34](../../ports/cortex_a34/gnu/example_build/readme.md) | Cortex-A35 stand-in |
| [Cortex-A35](../../ports/cortex_a35/gnu/example_build/readme.md) | Cortex-A35 |
| [Cortex-A53](../../ports/cortex_a53/gnu/example_build/readme.md) | Cortex-A53 (EL1 and EL2 entry) |
| [Cortex-A55](../../ports/cortex_a55/gnu/example_build/readme.md) | Cortex-A55 |
| [Cortex-A57](../../ports/cortex_a57/gnu/example_build/readme.md) | Cortex-A57 |
| [Cortex-A65](../../ports/cortex_a65/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A65AE](../../ports/cortex_a65ae/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A72](../../ports/cortex_a72/gnu/example_build/readme.md) | Cortex-A72 |
| [Cortex-A73](../../ports/cortex_a73/gnu/example_build/readme.md) | Cortex-A72 stand-in |
| [Cortex-A75](../../ports/cortex_a75/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A76](../../ports/cortex_a76/gnu/example_build/readme.md) | Cortex-A76 |
| [Cortex-A76AE](../../ports/cortex_a76ae/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A77](../../ports/cortex_a77/gnu/example_build/readme.md) | Cortex-A76 stand-in |

## Armv8-A SMP GNU examples

These examples use CMake and CTest on four-core QEMU `virt` with GICv3.
See each port's example README for build and run instructions.

| Build target | QEMU CPU |
| --- | --- |
| [Cortex-A34 SMP](../../ports_smp/cortex_a34_smp/gnu/example_build/readme.md) | Cortex-A35 stand-in |
| [Cortex-A35 SMP](../../ports_smp/cortex_a35_smp/gnu/example_build/readme.md) | Cortex-A35 |
| [Cortex-A53 SMP](../../ports_smp/cortex_a53_smp/gnu/example_build/readme.md) | Cortex-A53 (EL1 and EL2 entry) |
| [Cortex-A55 SMP](../../ports_smp/cortex_a55_smp/gnu/example_build/readme.md) | Cortex-A55 |
| [Cortex-A57 SMP](../../ports_smp/cortex_a57_smp/gnu/example_build/readme.md) | Cortex-A57 |
| [Cortex-A65 SMP](../../ports_smp/cortex_a65_smp/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A65AE SMP](../../ports_smp/cortex_a65ae_smp/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A72 SMP](../../ports_smp/cortex_a72_smp/gnu/example_build/readme.md) | Cortex-A72 |
| [Cortex-A73 SMP](../../ports_smp/cortex_a73_smp/gnu/example_build/readme.md) | Cortex-A72 stand-in |
| [Cortex-A75 SMP](../../ports_smp/cortex_a75_smp/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A76 SMP](../../ports_smp/cortex_a76_smp/gnu/example_build/readme.md) | Cortex-A76 |
| [Cortex-A76AE SMP](../../ports_smp/cortex_a76ae_smp/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A77 SMP](../../ports_smp/cortex_a77_smp/gnu/example_build/readme.md) | Cortex-A76 stand-in |
| [Cortex-A78 SMP](../../ports_smp/cortex_a78_smp/gnu/example_build/readme.md) | Cortex-A76 stand-in |

## Armv8-A GNU module examples

CTest runs the resident manager and separately linked module on QEMU
`virt` with GICv3 and the Cortex-A35 model.

| Build target | QEMU cores |
| --- | --- |
| [Cortex-A35 Modules](../../ports_module/cortex_a35/gnu/example_build/readme.md) | 1 |
| [Cortex-A35 SMP Modules](../../ports_module/cortex_a35_smp/gnu/example_build/readme.md) | 4 |

## azrtos_cicd.ps1
This is the main entry point for Azure RTOS ThreadX CI/CD operations.
To get detailed usage information use the PowerShell Get-Help command passing this script as a parameter.
This file outputs a summary to the screen and detailed log file with all output to files located in the default log directory or a directory specified in the script command line.

## azrtos_cicd.csv
This is the default database of ports, examples and corresponding data and scripts. The database is a CSV file that can be modified or updated by the user. Other databases can be specified on the command line when calling the script.

## -StartCLI
This option will open a CLI with the environment appropriately set for it. It will have the command aliases "realclean", "clean", "build" and "test" set to the corresponding scripts. Useful for developing and debugging.

## Examples:

These examples assume the PowerShell script is called from the Windows Command Interpreter. For calling the script from the PowerShell prompt, remove the leading `pwsh -Command`.

`pwsh -Command Get-Help .\azrtos_cicd.ps1`
Show the help embedded in the script.

`pwsh -Command .\azrtos_cicd.ps1 -clean`
This cleans all examples in the default database.

`pwsh -Command .\azrtos_cicd.ps1 -build`
This builds all examples in the default database.

`pwsh -Command .\azrtos_cicd.ps1 -test`
This runs the bassic tests on all examples in the default database.

`pwsh -Command .\azrtos_cicd.ps1 -clean -build -test`
This first cleans, then builds and finally runs tests on all examples in the default database.

`pwsh -Command .\azrtos_cicd.ps1 -MatchName 'Modules' -build`
This builds all ThreadX Modules examples.

`pwsh -Command .\azrtos_cicd.ps1 -MatchName 'Modules','IAR' -build`
This builds all examples in the default database that have names matching the string 'Modules' and 'IAR'.

`pwsh -Command .\azrtos_cicd.ps1 -MatchName 'Cortex M4','ARM compiler v6' -StartCli`
This opens a CLI with set environment for all examples in the default database that have names matching the 'Cortex M4' and 'ARM compiler v6'.

`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex M' -clean`
This cleans all examples matching all the keywords; these are ThreadX (not ThreadX modules) Cortex M (0/3/4/7/23/33/...) for ARM compiler v6.

`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex M' -build`
Like the example above, but it builds the matching examples.

`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','Cortex M7' -StartCLI`
Start CLI environments for all ThreadX for Cortex M7 examples (IAR, ARM compiler v5, ARM compiler v6, ...).
From these you can use the commands 'realclean','clean','build','test' to call these operations and see the output on the console.

Here is a list of commonly used commands that you can directly cut/paste into your command line:
`pwsh -Command Get-Help .\azrtos_cicd.ps1`
`pwsh -Command .\azrtos_cicd.ps1 -clean`
`pwsh -Command .\azrtos_cicd.ps1 -build`
`pwsh -Command .\azrtos_cicd.ps1 -test`
`pwsh -Command .\azrtos_cicd.ps1 -clean -build -test`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex M' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','IAR','Cortex M' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','GCC','Cortex M' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex M' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','IAR','Cortex M' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','GCC','Cortex M' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TXM','ARM compiler v6','Cortex M' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TXM','IAR','Cortex M' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TXM','GCC','Cortex M' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TXM','ARM compiler v6','Cortex M' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TXM','IAR','Cortex M' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TXM','GCC','Cortex M' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','SMP' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','IAR','SMP' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','GCC','SMP' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','SMP' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','IAR','SMP' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','GCC','SMP' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','ARMv8-A' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex-A35' -clean`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex-A35' -build`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'TX ','ARM compiler v6','Cortex-A35' -test`
`pwsh -Command .\azrtos_cicd.ps1 -MatchKeywords 'ARM compiler v6','Cortex-A35' -clean -build -test`

For more examples look at the help embedded in the script.

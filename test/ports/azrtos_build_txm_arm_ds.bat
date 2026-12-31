@ECHO OFF

ECHO INFO: Building %CD%...

SET AZRTOS_IMPORT_ARGS=
SET AZRTOS_BUILD_ARGS=
FOR %%P IN (tx sample_threadx txm sample_threadx_module sample_threadx_module_manager) DO IF EXIST %%P\.project CALL :ADD_PROJECT %%P

IF EXIST workspace GOTO WORKSPACE_EXISTS

ECHO INFO: Initializing the workspace...
%AZRTOS_ARM_DS_IDEC% -nosplash --launcher.suppressErrors -application org.eclipse.cdt.managedbuilder.core.headlessbuild -data .\workspace%AZRTOS_IMPORT_ARGS%
IF %ERRORLEVEL% NEQ 0 (
    ECHO ERROR: failed to initialize the workspace
    EXIT /B 1
) ELSE (
    ECHO INFO: Workspace initialized.
)

:WORKSPACE_EXISTS
%AZRTOS_ARM_DS_IDEC% -nosplash --launcher.suppressErrors -application org.eclipse.cdt.managedbuilder.core.headlessbuild -data .\workspace%AZRTOS_BUILD_ARGS%
IF %ERRORLEVEL% NEQ 0 (
    ECHO ERROR: build failed.
    EXIT /B 1
) 

ECHO INFO: Build completed successfully!
EXIT /B 0

:ADD_PROJECT
SET AZRTOS_IMPORT_ARGS=%AZRTOS_IMPORT_ARGS% -import .\%1
SET AZRTOS_BUILD_ARGS=%AZRTOS_BUILD_ARGS% -build %1
EXIT /B 0

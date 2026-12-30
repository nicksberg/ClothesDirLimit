@echo off
rem Run it in "x86 Native Tools Command Prompt for VS". The result is ClothesDirLimit.asi next to this file.
cd /d "%~dp0"
rc /nologo ClothesDirLimit.rc || exit /b 1
cl /nologo /std:c++20 /O2 /MT /W4 /EHsc /LD ClothesDirLimit.cpp ClothesDirLimit.res /Fe:ClothesDirLimit.asi /link /MACHINE:X86 /RELEASE || exit /b 1
del ClothesDirLimit.obj ClothesDirLimit.res ClothesDirLimit.lib ClothesDirLimit.exp 2>nul
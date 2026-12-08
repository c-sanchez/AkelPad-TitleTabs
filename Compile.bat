@echo off
fbc -dll -gen gcc -w all -x TitleTabs.dll src\main.bas src\win32_helpers.bas src\theme.bas src\tabs.bas src\titlebar_render.bas src\titlebar_menu.bas src\wndproc.bas src\tab_search.bas src\tab_context_menu.bas
if %errorlevel% neq 0 (
  pause
  exit /b 1
)
if exist libTitleTabs.dll.a del /f /q libTitleTabs.dll.a
pause
exit /b 0
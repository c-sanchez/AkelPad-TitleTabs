#include once "common.bi"
#inclib "user32"
#inclib "gdi32"
#inclib "shell32"

dim shared hMainWndGlobal as HWND = NULL
dim shared hInstanceGlobal as HINSTANCE = NULL
dim shared lpMainProcData as WNDPROCDATA ptr = NULL
dim shared is_plugin_active as boolean = false
dim shared saved_main_menu as HMENU = NULL
dim shared is_showing_akel_main_menu as boolean = false
dim shared saved_tab_options as DWORD = 0
dim shared hOptionsMenuGlobal as HMENU = NULL
dim shared hPluginMenuGlobal as HMENU = NULL
dim shared hThemeSubMenuGlobal as HMENU = NULL
dim shared title_bar_hovered_button as CustomTitleBarHoveredButton = CustomTitleBarHoveredButton_None

dim shared tabs(0 to MAX_TABS - 1) as TabItem
dim shared num_tabs as integer = 0
dim shared active_tab as integer = -1
dim shared menu_btn_rect as RECT
dim shared search_btn_rect as RECT
dim shared add_btn_rect as RECT
dim shared add_btn_visual_x as single = 0.0!
dim shared add_btn_has_visual as boolean = false
dim shared tab_scroll_x as integer = 0
dim shared hovered_tab as integer = -1
dim shared hovered_close as integer = -1
dim shared hovered_add as boolean = false
dim shared hovered_menu_btn as boolean = false
dim shared hovered_search_btn as boolean = false
dim shared show_tab_search as boolean = true
dim shared is_dragging_tab as boolean = false
dim shared drag_tab_index as integer = -1
dim shared drag_current_x as integer = 0
dim shared drag_moved as boolean = false
dim shared is_dark_theme as boolean = false
dim shared follow_system_theme as boolean = true
dim shared win_build_number as ULONG = 0
dim shared gdip_token as ULONG_PTR = 0

dim shared GetDpiForWindow_ as function stdcall(byval hwnd as HWND) as UINT
dim shared GetSystemMetricsForDpi_ as function stdcall(byval nIndex as integer, byval dpi as UINT) as integer
dim shared SystemParametersInfoForDpi_ as function stdcall(byval uiAction as UINT, byval uiParam as UINT, byval pvParam as any ptr, byval fWinIni as UINT, byval dpi as UINT) as BOOL
dim shared SetProcessDpiAwarenessContext_ as function stdcall(byval value as any ptr) as BOOL
dim shared RefreshImmersiveColorPolicyState_ as sub stdcall()
dim shared ShouldAppsUseDarkMode_ as function stdcall() as ubyte
dim shared AllowDarkModeForWindow_ as function stdcall(byval hwnd as HWND, byval allow as BOOL) as ubyte
dim shared SetPreferredAppMode_ as function stdcall(byval appMode as integer) as integer
dim shared FlushMenuThemes_ as sub stdcall()
dim shared DwmSetWindowAttribute_ as function stdcall(byval hwnd as HWND, byval dwAttribute as DWORD, byval pvAttribute as any ptr, byval cbAttribute as DWORD) as long
dim shared RegGetValueW_ as function stdcall(byval hkey as HKEY, byval lpSubKey as wstring ptr, byval lpValue as wstring ptr, byval dwFlags as DWORD, byval pdwType as DWORD ptr, byval pvData as any ptr, byval pcbData as DWORD ptr) as long
dim shared RtlGetNtVersionNumbers_ as sub stdcall(byval MajorVersion as ULONG ptr, byval MinorVersion as ULONG ptr, byval BuildNumber as ULONG ptr)
dim shared GdiplusStartup_ as function stdcall(byval token as ULONG_PTR ptr, byval input as WIN32_GDIPLUS_STARTUP_INPUT ptr, byval output as any ptr) as long
dim shared GdiplusShutdown_ as sub stdcall(byval token as ULONG_PTR)
dim shared GdipCreateFromHDC_ as function stdcall(byval hdc as HDC, byval graphics as any ptr ptr) as long
dim shared GdipDeleteGraphics_ as function stdcall(byval graphics as any ptr) as long
dim shared GdipSetSmoothingMode_ as function stdcall(byval graphics as any ptr, byval smoothingMode as long) as long
dim shared GdipSetClipRectI_ as function stdcall(byval graphics as any ptr, byval x as long, byval y as long, byval width as long, byval height as long, byval combineMode as long) as long
dim shared GdipCreatePath_ as function stdcall(byval brushMode as long, byval path as any ptr ptr) as long
dim shared GdipDeletePath_ as function stdcall(byval path as any ptr) as long
dim shared GdipAddPathArc_ as function stdcall(byval path as any ptr, byval x as single, byval y as single, byval width as single, byval height as single, byval startAngle as single, byval sweepAngle as single) as long
dim shared GdipClosePathFigure_ as function stdcall(byval path as any ptr) as long
dim shared GdipCreateSolidFill_ as function stdcall(byval color as ulong, byval brush as any ptr ptr) as long
dim shared GdipDeleteBrush_ as function stdcall(byval brush as any ptr) as long
dim shared GdipFillPath_ as function stdcall(byval graphics as any ptr, byval brush as any ptr, byval path as any ptr) as long
dim shared GdipCreatePen1_ as function stdcall(byval color as ulong, byval width as single, byval unit as long, byval pen as any ptr ptr) as long
dim shared GdipDeletePen_ as function stdcall(byval pen as any ptr) as long
dim shared GdipDrawLine_ as function stdcall(byval graphics as any ptr, byval pen as any ptr, byval x1 as single, byval y1 as single, byval x2 as single, byval y2 as single) as long

sub GetSettingsIniPath(byval out_path as wstring ptr, byval max_chars as integer)
  if out_path = NULL orelse max_chars <= 0 then return
  out_path[0] = 0
  dim mod_path as wstring * 520
  mod_path = ""
  dim length_m as DWORD = GetModuleFileNameW(hInstanceGlobal, @mod_path, 520)
  if length_m > 0 andalso length_m < 520 then
    dim last_sep as integer = -1
    for i as integer = cint(length_m) - 1 to 0 step -1
      if mod_path[i] = asc("\") orelse mod_path[i] = asc("/") then
        last_sep = i
        exit for
      end if
    next
    if last_sep >= 0 then
      mod_path[last_sep + 1] = 0
      lstrcpynW(out_path, @mod_path, max_chars)
      dim cur_len as integer = lstrlenW(out_path)
      if cur_len < max_chars - 1 then
        lstrcpynW(@out_path[cur_len], @wstr("TitleTabs.ini"), max_chars - cur_len)
      end if
      return
    end if
  end if
  lstrcpynW(out_path, @wstr("TitleTabs.ini"), max_chars)
end sub

sub LoadSettings()
  dim ini_path as wstring * 520
  GetSettingsIniPath(@ini_path, 520)
  dim theme_val as UINT = GetPrivateProfileIntW(@wstr("Settings"), @wstr("Theme"), 0, @ini_path)
  if theme_val = 1 then
    follow_system_theme = false
    is_dark_theme = false
  elseif theme_val = 2 then
    follow_system_theme = false
    is_dark_theme = true
  else
    follow_system_theme = true
    is_dark_theme = IsWindowsDarkMode()
  end if
  dim search_val as UINT = GetPrivateProfileIntW(@wstr("Settings"), @wstr("ShowTabSearch"), 1, @ini_path)
  if search_val <> 0 then
    show_tab_search = true
  else
    show_tab_search = false
  end if
end sub

sub SaveSettings()
  dim ini_path as wstring * 520
  GetSettingsIniPath(@ini_path, 520)
  dim theme_str as wstring ptr = @wstr("0")
  if follow_system_theme = false then
    if is_dark_theme = true then
      theme_str = @wstr("2")
    else
      theme_str = @wstr("1")
    end if
  end if
  dim search_str as wstring ptr = @wstr("0")
  if show_tab_search = true then
    search_str = @wstr("1")
  end if
  WritePrivateProfileStringW(@wstr("Settings"), @wstr("Theme"), theme_str, @ini_path)
  WritePrivateProfileStringW(@wstr("Settings"), @wstr("ShowTabSearch"), search_str, @ini_path)
end sub

sub DeactivatePlugin(byval handle as HWND, byval unhook_proc as boolean)
  if is_plugin_active = false then return
  SaveSettings()
  is_plugin_active = false
  ShutdownTabSearch()
  ShutdownTabContextMenu()
  KillTimer(handle, TAB_ANIM_TIMER_ID)
  KillTimer(handle, MOD_POLL_TIMER_ID)
  TabsCancelDrag(handle)
  if GetCapture() = handle then
    ReleaseCapture()
  end if
  if unhook_proc = true andalso lpMainProcData <> NULL then
    SendMessageW(handle, AKD_SETMAINPROC, 0, cast(LPARAM, @lpMainProcData))
    lpMainProcData = NULL
  end if
  UninstallThemeMenu()
  SendMessageW(handle, AKD_SETMAININFO, MIS_TABOPTIONSMDI, cast(LPARAM, saved_tab_options))
  if saved_main_menu <> NULL then
    SetMenu(handle, saved_main_menu)
    dim hMdiClient as HWND = cast(HWND, SendMessageW(handle, AKD_GETMAININFO, MI_WNDMDICLIENT, 0))
    if hMdiClient <> NULL then
      SendMessageW(hMdiClient, WM_MDIREFRESHMENU, 0, 0)
    end if
    DrawMenuBar(handle)
    saved_main_menu = NULL
  end if
  is_showing_akel_main_menu = false
  title_bar_hovered_button = CustomTitleBarHoveredButton_None
  hovered_tab = -1
  hovered_close = -1
  hovered_add = false
  hovered_menu_btn = false
  hovered_search_btn = false
  num_tabs = 0
  active_tab = -1
  add_btn_has_visual = false
  SetWindowPos(handle, NULL, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE)
  SendMessageW(handle, AKD_RESIZE, 0, 0)
  ShutdownGdiPlus()
end sub

extern "C"
sub DllAkelPadID alias "DllAkelPadID" (byval pv as PLUGINVERSION ptr) export
  pv->dwAkelDllVersion = AKELDLL
  pv->dwExeMinVersion3x = MAKE_IDENTIFIER(-1, -1, -1, -1)
  pv->dwExeMinVersion4x = MAKE_IDENTIFIER(4, 9, 7, 0)
  pv->pPluginName = @"TitleTabs"
end sub

sub Main alias "Main" (byval pd as PLUGINDATA ptr) export
  pd->dwSupport or= PDS_NOANSI
  if (pd->dwSupport and PDS_GETSUPPORT) <> 0 then exit sub
  hMainWndGlobal = pd->hMainWnd
  hInstanceGlobal = pd->hInstanceDLL
  if is_plugin_active = true then
    DeactivatePlugin(hMainWndGlobal, true)
    pd->nUnload = 0
  else
    is_plugin_active = true
    InitWin10APIs()
    follow_system_theme = true
    is_dark_theme = IsWindowsDarkMode()
    LoadSettings()
    saved_tab_options = cast(DWORD, SendMessageW(hMainWndGlobal, AKD_GETMAININFO, MI_TABOPTIONSMDI, 0))
    if (saved_tab_options and TAB_VIEW_NONE) = 0 then
      dim new_tab_opts as DWORD = (saved_tab_options and (not (TAB_VIEW_TOP or TAB_VIEW_BOTTOM))) or TAB_VIEW_NONE
      SendMessageW(hMainWndGlobal, AKD_SETMAININFO, MIS_TABOPTIONSMDI, cast(LPARAM, new_tab_opts))
    end if
    saved_main_menu = cast(HMENU, SendMessageW(hMainWndGlobal, AKD_GETMAININFO, MI_MENUMAIN, 0))
    if saved_main_menu = NULL then
      saved_main_menu = GetMenu(hMainWndGlobal)
    end if
    if GetMenu(hMainWndGlobal) <> NULL then
      SetMenu(hMainWndGlobal, NULL)
    end if
    InstallThemeMenu(hMainWndGlobal, saved_main_menu)
    lpMainProcData = NULL
    SendMessageW(hMainWndGlobal, AKD_SETMAINPROC, cast(WPARAM, @win32_custom_title_bar_example_window_callback), cast(LPARAM, @lpMainProcData))
    SyncTabsWithAkelPad(hMainWndGlobal)
    ApplyTheme(hMainWndGlobal, is_dark_theme)
    SetWindowPos(hMainWndGlobal, NULL, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE)
    SendMessageW(hMainWndGlobal, AKD_RESIZE, 0, 0)
    RefreshMdiChildFrames(hMainWndGlobal)
    SetTimer(hMainWndGlobal, MOD_POLL_TIMER_ID, 300, NULL)
    pd->nUnload = UD_NONUNLOAD_ACTIVE
  end if
end sub
end extern
#include once "common.bi"

sub InitWin10APIs()
  dim hNtdll as HMODULE = GetModuleHandleW(@wstr("ntdll.dll"))
  if hNtdll then
    RtlGetNtVersionNumbers_ = cast(any ptr, GetProcAddress(hNtdll, "RtlGetNtVersionNumbers"))
    if RtlGetNtVersionNumbers_ <> NULL then
      dim maj_ver as ULONG = 0
      dim min_ver as ULONG = 0
      dim bld_ver as ULONG = 0
      RtlGetNtVersionNumbers_(@maj_ver, @min_ver, @bld_ver)
      win_build_number = bld_ver and &hFFFF
    end if
  end if
  dim hUser32 as HMODULE = GetModuleHandleW(@wstr("user32.dll"))
  if hUser32 then
    GetDpiForWindow_ = cast(any ptr, GetProcAddress(hUser32, "GetDpiForWindow"))
    GetSystemMetricsForDpi_ = cast(any ptr, GetProcAddress(hUser32, "GetSystemMetricsForDpi"))
    SystemParametersInfoForDpi_ = cast(any ptr, GetProcAddress(hUser32, "SystemParametersInfoForDpi"))
    SetProcessDpiAwarenessContext_ = cast(any ptr, GetProcAddress(hUser32, "SetProcessDpiAwarenessContext"))
  end if
  dim hUxTheme as HMODULE = LoadLibraryW(@wstr("uxtheme.dll"))
  if hUxTheme then
    RefreshImmersiveColorPolicyState_ = cast(any ptr, GetProcAddress(hUxTheme, cast(LPCSTR, 104)))
    ShouldAppsUseDarkMode_ = cast(any ptr, GetProcAddress(hUxTheme, cast(LPCSTR, 132)))
    AllowDarkModeForWindow_ = cast(any ptr, GetProcAddress(hUxTheme, cast(LPCSTR, 133)))
    SetPreferredAppMode_ = cast(any ptr, GetProcAddress(hUxTheme, cast(LPCSTR, 135)))
    FlushMenuThemes_ = cast(any ptr, GetProcAddress(hUxTheme, cast(LPCSTR, 136)))
  end if
  dim hDwmapi as HMODULE = LoadLibraryW(@wstr("dwmapi.dll"))
  if hDwmapi then
    DwmSetWindowAttribute_ = cast(any ptr, GetProcAddress(hDwmapi, "DwmSetWindowAttribute"))
  end if
  dim hAdvapi32 as HMODULE = LoadLibraryW(@wstr("advapi32.dll"))
  if hAdvapi32 then
    RegGetValueW_ = cast(any ptr, GetProcAddress(hAdvapi32, "RegGetValueW"))
  end if
  dim hGdiPlus as HMODULE = LoadLibraryW(@wstr("gdiplus.dll"))
  if hGdiPlus then
    GdiplusStartup_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdiplusStartup"))
    GdiplusShutdown_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdiplusShutdown"))
    GdipCreateFromHDC_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipCreateFromHDC"))
    GdipDeleteGraphics_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipDeleteGraphics"))
    GdipSetSmoothingMode_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipSetSmoothingMode"))
    GdipSetClipRectI_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipSetClipRectI"))
    GdipCreatePath_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipCreatePath"))
    GdipDeletePath_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipDeletePath"))
    GdipAddPathArc_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipAddPathArc"))
    GdipClosePathFigure_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipClosePathFigure"))
    GdipCreateSolidFill_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipCreateSolidFill"))
    GdipDeleteBrush_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipDeleteBrush"))
    GdipFillPath_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipFillPath"))
    GdipCreatePen1_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipCreatePen1"))
    GdipDeletePen_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipDeletePen"))
    GdipDrawLine_ = cast(any ptr, GetProcAddress(hGdiPlus, "GdipDrawLine"))
    if GdiplusStartup_ <> NULL andalso gdip_token = 0 then
      dim gsi as WIN32_GDIPLUS_STARTUP_INPUT
      gsi.GdiplusVersion = 1
      gsi.DebugEventCallback = NULL
      gsi.SuppressBackgroundThread = FALSE
      gsi.SuppressExternalCodecs = FALSE
      GdiplusStartup_(@gdip_token, @gsi, NULL)
    end if
  end if
end sub

sub ShutdownGdiPlus()
  if gdip_token <> 0 andalso GdiplusShutdown_ <> NULL then
    GdiplusShutdown_(gdip_token)
    gdip_token = 0
  end if
end sub

function win32_window_is_maximized(byval handle as HWND) as boolean
  dim placement as WINDOWPLACEMENT
  placement.length = sizeof(WINDOWPLACEMENT)
  if GetWindowPlacement(handle, @placement) <> 0 then
    return (placement.showCmd = SW_SHOWMAXIMIZED)
  end if
  return false
end function

function win32_dpi_scale(byval value as integer, byval dpi as UINT) as integer
  return cint(csng(value) * dpi / 96.0)
end function

sub set_menu_item_state(byval menu as HMENU, byval menuItemInfo as MENUITEMINFO ptr, byval item as UINT, byval enabled as boolean)
  menuItemInfo->fState = iif(enabled = true, MF_ENABLED, MF_DISABLED)
  SetMenuItemInfo(menu, item, FALSE, menuItemInfo)
end sub

function win32_titlebar_rect(byval handle as HWND) as RECT
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim caption_h as integer = GetSystemMetrics(SM_CYCAPTION)
  dim frame_y as integer = GetSystemMetrics(SM_CYFRAME)
  dim padding as integer = GetSystemMetrics(SM_CXPADDEDBORDER)
  if GetSystemMetricsForDpi_ <> NULL then
    caption_h = GetSystemMetricsForDpi_(SM_CYCAPTION, dpi)
    frame_y = GetSystemMetricsForDpi_(SM_CYFRAME, dpi)
    padding = GetSystemMetricsForDpi_(SM_CXPADDEDBORDER, dpi)
  end if
  dim rc as RECT
  GetClientRect(handle, @rc)
  rc.bottom = rc.top + caption_h + frame_y + padding
  return rc
end function

function win32_fake_shadow_rect(byval handle as HWND) as RECT
  dim rc as RECT
  GetClientRect(handle, @rc)
  rc.bottom = rc.top + WIN32_FAKE_SHADOW_HEIGHT
  return rc
end function

function win32_get_title_bar_button_rects(byval handle as HWND, byval title_bar_rect as const RECT ptr) as CustomTitleBarButtonRects
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim button_rects as CustomTitleBarButtonRects
  dim button_width as integer = win32_dpi_scale(46, dpi)
  button_rects.close_rect = *title_bar_rect
  button_rects.close_rect.top += WIN32_FAKE_SHADOW_HEIGHT
  button_rects.close_rect.left = button_rects.close_rect.right - button_width
  button_rects.maximize = button_rects.close_rect
  button_rects.maximize.left -= button_width
  button_rects.maximize.right -= button_width
  button_rects.minimize = button_rects.maximize
  button_rects.minimize.left -= button_width
  button_rects.minimize.right -= button_width
  return button_rects
end function

sub win32_center_rect_in_rect(byval to_center as RECT ptr, byval outer_rect as const RECT ptr)
  dim to_width as integer = to_center->right - to_center->left
  dim to_height as integer = to_center->bottom - to_center->top
  dim outer_width as integer = outer_rect->right - outer_rect->left
  dim outer_height as integer = outer_rect->bottom - outer_rect->top
  dim padding_x as integer = (outer_width - to_width) \ 2
  dim padding_y as integer = (outer_height - to_height) \ 2
  to_center->left = outer_rect->left + padding_x
  to_center->top = outer_rect->top + padding_y
  to_center->right = to_center->left + to_width
  to_center->bottom = to_center->top + to_height
end sub
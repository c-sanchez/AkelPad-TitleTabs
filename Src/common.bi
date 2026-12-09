#pragma once
#define UNICODE
#define _WIN32_WINNT &h0601

#include once "..\Inc\AkelDLL.bi"

#ifndef GET_X_PARAM
  #define GET_X_PARAM(lp) (cint(cshort(LOWORD(lp))))
#endif

#ifndef GET_Y_PARAM
  #define GET_Y_PARAM(lp) (cint(cshort(HIWORD(lp))))
#endif

#ifndef WM_LBUTTONDBLCLK
  #define WM_LBUTTONDBLCLK &h0203
#endif

#ifndef WM_INITMENU
  #define WM_INITMENU &h0116
#endif

#ifndef WM_ENTERMENULOOP
  #define WM_ENTERMENULOOP &h0211
#endif

#ifndef WM_EXITMENULOOP
  #define WM_EXITMENULOOP &h0212
#endif

#ifndef WM_MDIDESTROY
  #define WM_MDIDESTROY &h0221
#endif

#ifndef WM_MDIRESTORE
  #define WM_MDIRESTORE &h0223
#endif

#ifndef WM_MDIMAXIMIZE
  #define WM_MDIMAXIMIZE &h0225
#endif

#ifndef WM_MDIGETACTIVE
  #define WM_MDIGETACTIVE &h0229
#endif

#ifndef WM_MDIREFRESHMENU
  #define WM_MDIREFRESHMENU &h0234
#endif

#ifndef SC_MINIMIZE
  #define SC_MINIMIZE &hF020
#endif

#ifndef SC_MAXIMIZE
  #define SC_MAXIMIZE &hF030
#endif

#ifndef SC_CLOSE
  #define SC_CLOSE &hF060
#endif

#ifndef SC_RESTORE
  #define SC_RESTORE &hF120
#endif

#ifndef WM_NCMOUSELEAVE
  #define WM_NCMOUSELEAVE &h02A2
#endif

#ifndef WM_MOUSELEAVE
  #define WM_MOUSELEAVE &h02A3
#endif

#ifndef WM_CAPTURECHANGED
  #define WM_CAPTURECHANGED &h0215
#endif

#ifndef WM_MOUSEWHEEL
  #define WM_MOUSEWHEEL &h020A
#endif

#ifndef WM_MOUSEHWHEEL
  #define WM_MOUSEHWHEEL &h020E
#endif

#ifndef TME_LEAVE
  #define TME_LEAVE &h00000002
#endif

#ifndef TME_NONCLIENT
  #define TME_NONCLIENT &h00000010
#endif

#ifndef ES_AUTOHSCROLL
  #define ES_AUTOHSCROLL &h0080
#endif

#ifndef EN_CHANGE
  #define EN_CHANGE &h0300
#endif

#ifndef EM_SETCUEBANNER
  #define EM_SETCUEBANNER &h1501
#endif

#ifndef WM_CTLCOLOREDIT
  #define WM_CTLCOLOREDIT &h0133
#endif

#ifndef WA_INACTIVE
  #define WA_INACTIVE 0
#endif

#ifndef WM_DROPFILES
  #define WM_DROPFILES &h0233
#endif

#ifndef WM_CTLCOLORDLG
  #define WM_CTLCOLORDLG &h0136
#endif

#ifndef WM_CTLCOLORSTATIC
  #define WM_CTLCOLORSTATIC &h0138
#endif

#ifndef EM_SETSEL
  #define EM_SETSEL &h00B1
#endif

#ifndef BS_PUSHBUTTON
  #define BS_PUSHBUTTON &h0000
#endif

#ifndef BS_DEFPUSHBUTTON
  #define BS_DEFPUSHBUTTON &h0001
#endif

#ifndef SS_LEFT
  #define SS_LEFT &h0000
#endif

#ifndef WS_TABSTOP
  #define WS_TABSTOP &h00010000
#endif

#ifndef CF_UNICODETEXT
  #define CF_UNICODETEXT 13
#endif

#ifndef GMEM_MOVEABLE
  #define GMEM_MOVEABLE &h0002
#endif

#ifndef GMEM_ZEROINIT
  #define GMEM_ZEROINIT &h0040
#endif

#ifndef INVALID_FILE_ATTRIBUTES
  #define INVALID_FILE_ATTRIBUTES &hFFFFFFFF
#endif

#ifndef WS_EX_DLGMODALFRAME
  #define WS_EX_DLGMODALFRAME &h00000001
#endif

#ifndef TCM_GETITEMCOUNT
  #define TCM_GETITEMCOUNT &h1304
#endif

#ifndef TCM_DELETEITEM
  #define TCM_DELETEITEM &h1308
#endif

#ifndef TCM_GETCURSEL
  #define TCM_GETCURSEL &h130B
#endif

#ifndef TCM_SETCURSEL
  #define TCM_SETCURSEL &h130C
#endif

#ifndef TCM_GETITEMW
  #define TCM_GETITEMW &h133C
#endif

#ifndef TCM_INSERTITEMW
  #define TCM_INSERTITEMW &h133E
#endif

#ifndef TCIF_TEXT
  #define TCIF_TEXT &h0001
#endif

#ifndef TCIF_IMAGE
  #define TCIF_IMAGE &h0002
#endif

#ifndef TCIF_PARAM
  #define TCIF_PARAM &h0008
#endif

#ifndef TCIF_STATE
  #define TCIF_STATE &h0010
#endif

#undef RGB
#define RGB(r, g, b) ((cuint(r) and &hFF) or ((cuint(g) and &hFF) shl 8) or ((cuint(b) and &hFF) shl 16))

#define WIN32_FAKE_SHADOW_HEIGHT 1
#define WIN32_MAXIMIZED_RECTANGLE_OFFSET 2
#define MAX_TABS 128
#define IDM_THEME_SYSTEM 51000
#define IDM_THEME_LIGHT 51001
#define IDM_THEME_DARK 51002
#define IDM_OPT_SHOW_SEARCH 51003
#define IDM_DOC_MINIMIZE 51010
#define IDM_DOC_RESTORE 51011
#define IDM_DOC_MAXIMIZE 51012
#define IDM_DOC_CLOSE 51013
#define IDM_TAB_SAVE 51020
#define IDM_TAB_SAVEAS 51021
#define IDM_TAB_RENAME 51022
#define IDM_TAB_COPY_PATH 51023
#define IDM_TAB_COPY_NAME 51024
#define IDM_TAB_COPY_FULL 51025
#define IDM_TAB_OPEN_CMD 51026
#define IDM_TAB_CLOSE_LEFT 51027
#define IDM_TAB_CLOSE_RIGHT 51028
#define IDM_TAB_CLOSE_OTHERS 51029
#define IDM_TAB_OPEN_EXPLORER 51030
#define TAB_ANIM_TIMER_ID 101
#define MOD_POLL_TIMER_ID 102

type WIN32_TME
  cbSize as DWORD
  dwFlags as DWORD
  hwndTrack as HWND
  dwHoverTime as DWORD
end type

type AKEL_TCITEMW
  mask as UINT
  dwState as DWORD
  dwStateMask as DWORD
  pszText as wstring ptr
  cchTextMax as long
  iImage as long
  lParam as LPARAM
end type

type WIN32_GDIPLUS_STARTUP_INPUT
  GdiplusVersion as ulong
  DebugEventCallback as any ptr
  SuppressBackgroundThread as BOOL
  SuppressExternalCodecs as BOOL
end type

type CustomTitleBarButtonRects
  close_rect as RECT
  maximize as RECT
  minimize as RECT
end type

enum CustomTitleBarHoveredButton
  CustomTitleBarHoveredButton_None = 0
  CustomTitleBarHoveredButton_Minimize
  CustomTitleBarHoveredButton_Maximize
  CustomTitleBarHoveredButton_Close
end enum

type TabItem
  nFrameID as INT_PTR
  lpFrame as FRAMEDATA ptr
  title as wstring * 128
  is_modified as boolean
  rect as RECT
  close_rect as RECT
  visual_x as single
  has_visual as boolean
end type

extern hMainWndGlobal as HWND
extern hInstanceGlobal as HINSTANCE
extern lpMainProcData as WNDPROCDATA ptr
extern is_plugin_active as boolean
extern saved_main_menu as HMENU
extern is_showing_akel_main_menu as boolean
extern saved_tab_options as DWORD
extern hOptionsMenuGlobal as HMENU
extern hPluginMenuGlobal as HMENU
extern hThemeSubMenuGlobal as HMENU
extern title_bar_hovered_button as CustomTitleBarHoveredButton

extern tabs(0 to MAX_TABS - 1) as TabItem
extern num_tabs as integer
extern active_tab as integer
extern menu_btn_rect as RECT
extern search_btn_rect as RECT
extern add_btn_rect as RECT
extern add_btn_visual_x as single
extern add_btn_has_visual as boolean
extern tab_scroll_x as integer
extern hovered_tab as integer
extern hovered_close as integer
extern hovered_add as boolean
extern hovered_menu_btn as boolean
extern hovered_search_btn as boolean
extern show_tab_search as boolean
extern is_dragging_tab as boolean
extern drag_tab_index as integer
extern drag_current_x as integer
extern drag_moved as boolean
extern is_dark_theme as boolean
extern follow_system_theme as boolean
extern win_build_number as ULONG
extern gdip_token as ULONG_PTR

extern GetDpiForWindow_ as function stdcall(byval hwnd as HWND) as UINT
extern GetSystemMetricsForDpi_ as function stdcall(byval nIndex as integer, byval dpi as UINT) as integer
extern SystemParametersInfoForDpi_ as function stdcall(byval uiAction as UINT, byval uiParam as UINT, byval pvParam as any ptr, byval fWinIni as UINT, byval dpi as UINT) as BOOL
extern SetProcessDpiAwarenessContext_ as function stdcall(byval value as any ptr) as BOOL
extern RefreshImmersiveColorPolicyState_ as sub stdcall()
extern ShouldAppsUseDarkMode_ as function stdcall() as ubyte
extern AllowDarkModeForWindow_ as function stdcall(byval hwnd as HWND, byval allow as BOOL) as ubyte
extern SetPreferredAppMode_ as function stdcall(byval appMode as integer) as integer
extern FlushMenuThemes_ as sub stdcall()
extern DwmSetWindowAttribute_ as function stdcall(byval hwnd as HWND, byval dwAttribute as DWORD, byval pvAttribute as any ptr, byval cbAttribute as DWORD) as long
extern RegGetValueW_ as function stdcall(byval hkey as HKEY, byval lpSubKey as wstring ptr, byval lpValue as wstring ptr, byval dwFlags as DWORD, byval pdwType as DWORD ptr, byval pvData as any ptr, byval pcbData as DWORD ptr) as long
extern RtlGetNtVersionNumbers_ as sub stdcall(byval MajorVersion as ULONG ptr, byval MinorVersion as ULONG ptr, byval BuildNumber as ULONG ptr)
extern GdiplusStartup_ as function stdcall(byval token as ULONG_PTR ptr, byval input as WIN32_GDIPLUS_STARTUP_INPUT ptr, byval output as any ptr) as long
extern GdiplusShutdown_ as sub stdcall(byval token as ULONG_PTR)
extern GdipCreateFromHDC_ as function stdcall(byval hdc as HDC, byval graphics as any ptr ptr) as long
extern GdipDeleteGraphics_ as function stdcall(byval graphics as any ptr) as long
extern GdipSetSmoothingMode_ as function stdcall(byval graphics as any ptr, byval smoothingMode as long) as long
extern GdipSetClipRectI_ as function stdcall(byval graphics as any ptr, byval x as long, byval y as long, byval width as long, byval height as long, byval combineMode as long) as long
extern GdipCreatePath_ as function stdcall(byval brushMode as long, byval path as any ptr ptr) as long
extern GdipDeletePath_ as function stdcall(byval path as any ptr) as long
extern GdipAddPathArc_ as function stdcall(byval path as any ptr, byval x as single, byval y as single, byval width as single, byval height as single, byval startAngle as single, byval sweepAngle as single) as long
extern GdipClosePathFigure_ as function stdcall(byval path as any ptr) as long
extern GdipCreateSolidFill_ as function stdcall(byval color as ulong, byval brush as any ptr ptr) as long
extern GdipDeleteBrush_ as function stdcall(byval brush as any ptr) as long
extern GdipFillPath_ as function stdcall(byval graphics as any ptr, byval brush as any ptr, byval path as any ptr) as long
extern GdipCreatePen1_ as function stdcall(byval color as ulong, byval width as single, byval unit as long, byval pen as any ptr ptr) as long
extern GdipDeletePen_ as function stdcall(byval pen as any ptr) as long
extern GdipDrawLine_ as function stdcall(byval graphics as any ptr, byval pen as any ptr, byval x1 as single, byval y1 as single, byval x2 as single, byval y2 as single) as long

declare function TrackMouseEvent_ lib "user32" alias "TrackMouseEvent"(byval lpEventTrack as WIN32_TME ptr) as BOOL
declare function ShellExecuteW lib "shell32" alias "ShellExecuteW"(byval hwnd as HWND, byval lpOperation as wstring ptr, byval lpFile as wstring ptr, byval lpParameters as wstring ptr, byval lpDirectory as wstring ptr, byval nShowCmd as long) as HINSTANCE

declare sub InitWin10APIs()
declare sub ShutdownGdiPlus()
declare function win32_window_is_maximized(byval handle as HWND) as boolean
declare function win32_dpi_scale(byval value as integer, byval dpi as UINT) as integer
declare sub set_menu_item_state(byval menu as HMENU, byval menuItemInfo as MENUITEMINFO ptr, byval item as UINT, byval enabled as boolean)
declare function win32_titlebar_rect(byval handle as HWND) as RECT
declare function win32_fake_shadow_rect(byval handle as HWND) as RECT
declare function win32_get_title_bar_button_rects(byval handle as HWND, byval title_bar_rect as const RECT ptr) as CustomTitleBarButtonRects
declare sub win32_center_rect_in_rect(byval to_center as RECT ptr, byval outer_rect as const RECT ptr)

declare function IsWindowsDarkMode() as boolean
declare sub ApplyTheme(byval handle as HWND, byval dark as boolean)

declare sub RefreshMdiChildFrames(byval handle as HWND)
declare sub SyncTabsWithAkelPad(byval handle as HWND)
declare sub EnsureTabVisible(byval handle as HWND, byval idx as integer)
declare sub MoveAkelTab(byval handle as HWND, byval old_idx as integer, byval new_idx as integer)
declare sub PollTabsModifiedState(byval handle as HWND)
declare sub UpdateLayout(byval handle as HWND)
declare sub TabsHandleResize(byval handle as HWND)
declare sub TabsHandleMouseMove(byval handle as HWND, byval cursor_point as POINT)
declare sub TabsHandleMouseLeave(byval handle as HWND)
declare sub TabsHandleLeftDown(byval handle as HWND, byval cursor_point as POINT)
declare sub TabsHandleLeftUp(byval handle as HWND, byval cursor_point as POINT)
declare function TabsHandleRightUp(byval handle as HWND, byval cursor_point as POINT) as boolean
declare sub TabsHandleMouseWheel(byval handle as HWND, byval delta as integer, byval cursor_point as POINT)
declare sub TabsCancelDrag(byval handle as HWND)
declare sub TabsUpdateAnimation(byval handle as HWND)

declare sub PaintTitleBar(byval handle as HWND)

declare sub InstallThemeMenu(byval handle as HWND, byval main_menu as HMENU)
declare sub UninstallThemeMenu()
declare sub UpdateThemeMenuChecks()
declare sub ShowTitleBarContextMenu(byval handle as HWND, byval screen_x as integer, byval screen_y as integer)
declare sub ShowAkelMainMenu(byval handle as HWND, byval screen_x as integer, byval screen_y as integer)

declare sub ToggleTabSearch(byval handle as HWND)
declare sub CloseTabSearch()
declare function IsTabSearchOpen() as boolean
declare sub RefreshTabSearchList()
declare sub UpdateTabSearchTheme()
declare sub ShutdownTabSearch()
declare function ShouldSuppressSearchReopen() as boolean

declare sub ShowTabContextMenu(byval handle as HWND, byval tab_idx as integer, byval screen_x as integer, byval screen_y as integer)
declare sub ShutdownTabContextMenu()

declare sub LoadSettings()
declare sub SaveSettings()

declare sub DeactivatePlugin(byval handle as HWND, byval unhook_proc as boolean)
declare function win32_custom_title_bar_example_window_callback stdcall(byval handle as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT
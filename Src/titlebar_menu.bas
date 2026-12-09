#include once "common.bi"

function FindAkelOptionsMenu(byval main_menu as HMENU) as HMENU
  if main_menu = NULL then return NULL
  dim count as integer = GetMenuItemCount(main_menu)
  for i as integer = 0 to count - 1
    dim sub_m as HMENU = GetSubMenu(main_menu, i)
    if sub_m <> NULL then
      dim sub_count as integer = GetMenuItemCount(sub_m)
      for j as integer = 0 to sub_count - 1
        dim item_id as UINT = GetMenuItemID(sub_m, j)
        if item_id >= 4250 andalso item_id <= 4265 then
          return sub_m
        end if
      next
    end if
  next
  if count >= 4 then
    return GetSubMenu(main_menu, 3)
  end if
  return main_menu
end function

sub UpdateThemeMenuChecks()
  if hThemeSubMenuGlobal <> NULL then
    CheckMenuItem(hThemeSubMenuGlobal, IDM_THEME_SYSTEM, MF_BYCOMMAND or iif(follow_system_theme = true, MF_CHECKED, MF_UNCHECKED))
    CheckMenuItem(hThemeSubMenuGlobal, IDM_THEME_LIGHT, MF_BYCOMMAND or iif(follow_system_theme = false andalso is_dark_theme = false, MF_CHECKED, MF_UNCHECKED))
    CheckMenuItem(hThemeSubMenuGlobal, IDM_THEME_DARK, MF_BYCOMMAND or iif(follow_system_theme = false andalso is_dark_theme = true, MF_CHECKED, MF_UNCHECKED))
  end if
  if hPluginMenuGlobal <> NULL then
    CheckMenuItem(hPluginMenuGlobal, IDM_OPT_SHOW_SEARCH, MF_BYCOMMAND or iif(show_tab_search = true, MF_CHECKED, MF_UNCHECKED))
  end if
end sub

sub InstallThemeMenu(byval handle as HWND, byval main_menu as HMENU)
  dim sys_menu as HMENU = GetSystemMenu(handle, FALSE)
  if sys_menu <> NULL then
    do while DeleteMenu(sys_menu, IDM_THEME_SYSTEM, MF_BYCOMMAND) <> 0
    loop
    do while DeleteMenu(sys_menu, IDM_THEME_LIGHT, MF_BYCOMMAND) <> 0
    loop
    do while DeleteMenu(sys_menu, IDM_THEME_DARK, MF_BYCOMMAND) <> 0
    loop
    do while DeleteMenu(sys_menu, IDM_OPT_SHOW_SEARCH, MF_BYCOMMAND) <> 0
    loop
  end if
  if hPluginMenuGlobal <> NULL then return
  dim opt_menu as HMENU = FindAkelOptionsMenu(main_menu)
  if opt_menu = NULL then return
  hPluginMenuGlobal = CreatePopupMenu()
  if hPluginMenuGlobal = NULL then return
  hThemeSubMenuGlobal = CreatePopupMenu()
  if hThemeSubMenuGlobal = NULL then
    DestroyMenu(hPluginMenuGlobal)
    hPluginMenuGlobal = NULL
    return
  end if
  AppendMenuW(hThemeSubMenuGlobal, MF_STRING, IDM_THEME_SYSTEM, @wstr("Follow System Theme"))
  AppendMenuW(hThemeSubMenuGlobal, MF_SEPARATOR, 0, NULL)
  AppendMenuW(hThemeSubMenuGlobal, MF_STRING, IDM_THEME_LIGHT, @wstr("Light theme"))
  AppendMenuW(hThemeSubMenuGlobal, MF_STRING, IDM_THEME_DARK, @wstr("Dark theme"))
  AppendMenuW(hPluginMenuGlobal, MF_POPUP or MF_STRING, cast(UINT_PTR, hThemeSubMenuGlobal), @wstr("TitleBar Theme"))
  AppendMenuW(hPluginMenuGlobal, MF_STRING, IDM_OPT_SHOW_SEARCH, @wstr("Tab Search"))
  AppendMenuW(opt_menu, MF_SEPARATOR, 0, NULL)
  AppendMenuW(opt_menu, MF_POPUP or MF_STRING, cast(UINT_PTR, hPluginMenuGlobal), @wstr("TitleTabs"))
  hOptionsMenuGlobal = opt_menu
  UpdateThemeMenuChecks()
end sub

sub UninstallThemeMenu()
  if hOptionsMenuGlobal <> NULL andalso hPluginMenuGlobal <> NULL then
    dim cnt as integer = GetMenuItemCount(hOptionsMenuGlobal)
    for i as integer = cnt - 1 to 0 step -1
      if GetSubMenu(hOptionsMenuGlobal, i) = hPluginMenuGlobal then
        RemoveMenu(hOptionsMenuGlobal, i, MF_BYPOSITION)
        if i > 0 andalso (GetMenuState(hOptionsMenuGlobal, i - 1, MF_BYPOSITION) and MF_SEPARATOR) <> 0 then
          RemoveMenu(hOptionsMenuGlobal, i - 1, MF_BYPOSITION)
        end if
        exit for
      end if
    next
  end if
  if hPluginMenuGlobal <> NULL then
    DestroyMenu(hPluginMenuGlobal)
    hPluginMenuGlobal = NULL
    hThemeSubMenuGlobal = NULL
  elseif hThemeSubMenuGlobal <> NULL then
    DestroyMenu(hThemeSubMenuGlobal)
    hThemeSubMenuGlobal = NULL
  end if
  hOptionsMenuGlobal = NULL
end sub

sub ShowTitleBarContextMenu(byval handle as HWND, byval screen_x as integer, byval screen_y as integer)
  dim sys_menu as HMENU = GetSystemMenu(handle, FALSE)
  if sys_menu = NULL then return
  dim isMaximized as BOOL = IsZoomed(handle)
  dim menu_item_info as MENUITEMINFO
  menu_item_info.cbSize = sizeof(menu_item_info)
  menu_item_info.fMask = MIIM_STATE
  set_menu_item_state(sys_menu, @menu_item_info, SC_RESTORE, isMaximized)
  set_menu_item_state(sys_menu, @menu_item_info, SC_MOVE, not isMaximized)
  set_menu_item_state(sys_menu, @menu_item_info, SC_SIZE, not isMaximized)
  set_menu_item_state(sys_menu, @menu_item_info, SC_MINIMIZE, TRUE)
  set_menu_item_state(sys_menu, @menu_item_info, SC_MAXIMIZE, not isMaximized)
  set_menu_item_state(sys_menu, @menu_item_info, SC_CLOSE, TRUE)
  SetForegroundWindow(handle)
  dim result as BOOL = TrackPopupMenu(sys_menu, TPM_RETURNCMD, screen_x, screen_y, 0, handle, NULL)
  if result <> 0 then
    PostMessageW(handle, WM_SYSCOMMAND, result, 0)
  end if
end sub

sub ShowAkelMainMenu(byval handle as HWND, byval screen_x as integer, byval screen_y as integer)
  if saved_main_menu = NULL then return
  SendMessageW(handle, WM_INITMENU, cast(WPARAM, saved_main_menu), 0)
  UpdateThemeMenuChecks()
  dim hPopup as HMENU = CreatePopupMenu()
  if hPopup = NULL then return
  dim item_count as integer = GetMenuItemCount(saved_main_menu)
  for i as integer = 0 to item_count - 1
    dim text_buf as wstring * 128
    text_buf = ""
    GetMenuStringW(saved_main_menu, i, @text_buf, 128, MF_BYPOSITION)
    if text_buf[0] = 0 then continue for
    dim sub_menu as HMENU = GetSubMenu(saved_main_menu, i)
    if sub_menu <> NULL then
      AppendMenuW(hPopup, MF_POPUP or MF_STRING, cast(UINT_PTR, sub_menu), @text_buf)
    else
      dim item_id as UINT = GetMenuItemID(saved_main_menu, i)
      if item_id <> cast(UINT, -1) then
        AppendMenuW(hPopup, MF_STRING, item_id, @text_buf)
      end if
    end if
  next
  dim nMDI as integer = cast(integer, SendMessageW(handle, AKD_GETMAININFO, MI_MDI, 0))
  dim hMdiClient as HWND = NULL
  dim active_child as HWND = NULL
  dim bMdiMax as BOOL = FALSE
  if nMDI = WMD_MDI then
    hMdiClient = cast(HWND, SendMessageW(handle, AKD_GETMAININFO, MI_WNDMDICLIENT, 0))
    if hMdiClient <> NULL then
      active_child = cast(HWND, SendMessageW(hMdiClient, WM_MDIGETACTIVE, 0, cast(LPARAM, @bMdiMax)))
      if active_child <> NULL then
        AppendMenuW(hPopup, MF_SEPARATOR, 0, NULL)
        if IsIconic(active_child) <> 0 then
          AppendMenuW(hPopup, MF_STRING, IDM_DOC_RESTORE, @wstr("Restore Document"))
          AppendMenuW(hPopup, MF_STRING, IDM_DOC_MAXIMIZE, @wstr("Maximize Document"))
        elseif bMdiMax <> 0 then
          AppendMenuW(hPopup, MF_STRING, IDM_DOC_MINIMIZE, @wstr("Minimize Document"))
          AppendMenuW(hPopup, MF_STRING, IDM_DOC_RESTORE, @wstr("Restore Document"))
        else
          AppendMenuW(hPopup, MF_STRING, IDM_DOC_MINIMIZE, @wstr("Minimize Document"))
          AppendMenuW(hPopup, MF_STRING, IDM_DOC_MAXIMIZE, @wstr("Maximize Document"))
        end if
        AppendMenuW(hPopup, MF_STRING, IDM_DOC_CLOSE, @wstr("Close Document"))
      end if
    end if
  end if
  SetForegroundWindow(handle)
  is_showing_akel_main_menu = true
  dim cmd as UINT = TrackPopupMenu(hPopup, TPM_LEFTALIGN or TPM_TOPALIGN or TPM_RETURNCMD, screen_x, screen_y, 0, handle, NULL)
  is_showing_akel_main_menu = false
  for i as integer = GetMenuItemCount(hPopup) - 1 to 0 step -1
    RemoveMenu(hPopup, i, MF_BYPOSITION)
  next
  DestroyMenu(hPopup)
  if cmd = IDM_DOC_MINIMIZE then
    if active_child <> NULL then
      SendMessageW(active_child, WM_SYSCOMMAND, SC_MINIMIZE, 0)
      RefreshMdiChildFrames(handle)
    end if
  elseif cmd = IDM_DOC_RESTORE then
    if hMdiClient <> NULL andalso active_child <> NULL then
      SendMessageW(hMdiClient, WM_MDIRESTORE, cast(WPARAM, active_child), 0)
      RefreshMdiChildFrames(handle)
    end if
  elseif cmd = IDM_DOC_MAXIMIZE then
    if hMdiClient <> NULL andalso active_child <> NULL then
      SendMessageW(hMdiClient, WM_MDIMAXIMIZE, cast(WPARAM, active_child), 0)
    end if
  elseif cmd = IDM_DOC_CLOSE then
    if active_child <> NULL then
      PostMessageW(active_child, WM_CLOSE, 0, 0)
    end if
  elseif cmd <> 0 then
    PostMessageW(handle, WM_COMMAND, cmd, 0)
  end if
end sub
#include once "common.bi"

dim shared is_rehook_proc as boolean = false
dim shared is_enforcing_bounds as boolean = false

function ChainNextProc(byval handle as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT
  if lpMainProcData <> NULL andalso lpMainProcData->NextProc <> NULL then
    return CallWindowProcW(lpMainProcData->NextProc, handle, message, w_param, l_param)
  end if
  return DefWindowProcW(handle, message, w_param, l_param)
end function

sub EnforceTitleBarChildBounds(byval handle as HWND)
  if is_plugin_active = false orelse is_enforcing_bounds = true then return
  dim tbr as RECT = win32_titlebar_rect(handle)
  dim tbr_h as integer = tbr.bottom - tbr.top
  if tbr_h <= 0 then return
  dim client_rc as RECT
  GetClientRect(handle, @client_rc)
  if client_rc.bottom <= tbr_h then return
  is_enforcing_bounds = true
  dim moved_any as boolean = false
  dim hChild as HWND = GetWindow(handle, GW_CHILD)
  do while hChild <> NULL
    if IsWindowVisible(hChild) <> 0 then
      dim rcChild as RECT
      GetWindowRect(hChild, @rcChild)
      MapWindowPoints(NULL, handle, cast(POINT ptr, @rcChild), 2)
      if rcChild.top < tbr_h andalso rcChild.bottom > rcChild.top then
        dim child_w as integer = rcChild.right - rcChild.left
        dim child_h as integer = rcChild.bottom - rcChild.top
        if not (rcChild.bottom >= client_rc.bottom andalso child_h <= tbr_h * 2) then
          dim avail_h as integer = client_rc.bottom - tbr_h
          dim new_h as integer = rcChild.bottom - tbr_h
          if child_h <= avail_h \ 2 andalso (tbr_h + child_h) <= client_rc.bottom then
            new_h = child_h
          end if
          if new_h < 0 then new_h = 0
          SetWindowPos(hChild, NULL, rcChild.left, tbr_h, child_w, new_h, SWP_NOZORDER or SWP_NOACTIVATE)
          moved_any = true
        end if
      end if
    end if
    hChild = GetWindow(hChild, GW_HWNDNEXT)
  loop
  if moved_any = true then
    InvalidateRect(handle, @tbr, FALSE)
  end if
  is_enforcing_bounds = false
end sub

function win32_custom_title_bar_example_window_callback stdcall(byval handle as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT
  select case message
    case WM_ERASEBKGND
      dim hdc as HDC = cast(HDC, w_param)
      dim tbr as RECT = win32_titlebar_rect(handle)
      if hdc <> NULL then
        ExcludeClipRect(hdc, tbr.left, tbr.top, tbr.right, tbr.bottom)
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_NCCALCSIZE
      if w_param = 0 then return ChainNextProc(handle, message, w_param, l_param)
      dim dpi as UINT = 96
      if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
      dim frame_x as integer = GetSystemMetrics(SM_CXFRAME)
      dim frame_y as integer = GetSystemMetrics(SM_CYFRAME)
      dim padding as integer = GetSystemMetrics(SM_CXPADDEDBORDER)
      if GetSystemMetricsForDpi_ <> NULL then
        frame_x = GetSystemMetricsForDpi_(SM_CXFRAME, dpi)
        frame_y = GetSystemMetricsForDpi_(SM_CYFRAME, dpi)
        padding = GetSystemMetricsForDpi_(SM_CXPADDEDBORDER, dpi)
      end if
      dim params as NCCALCSIZE_PARAMS ptr = cast(NCCALCSIZE_PARAMS ptr, l_param)
      params->rgrc(0).right -= (frame_x + padding)
      params->rgrc(0).left += (frame_x + padding)
      params->rgrc(0).bottom -= (frame_y + padding)
      if win32_window_is_maximized(handle) then
        params->rgrc(0).top += (frame_y + padding)
      end if
      return 0
    case AKD_SETMAINPROC
      if is_plugin_active = true andalso is_rehook_proc = false andalso w_param <> 0 andalso w_param <> cast(WPARAM, @win32_custom_title_bar_example_window_callback) then
        dim res as LRESULT = ChainNextProc(handle, message, w_param, l_param)
        is_rehook_proc = true
        if lpMainProcData <> NULL then
          SendMessageW(handle, AKD_SETMAINPROC, 0, cast(LPARAM, @lpMainProcData))
          lpMainProcData = NULL
        end if
        SendMessageW(handle, AKD_SETMAINPROC, cast(WPARAM, @win32_custom_title_bar_example_window_callback), cast(LPARAM, @lpMainProcData))
        is_rehook_proc = false
        return res
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_COMMAND
      dim cmd_id as WORD = LOWORD(w_param)
      if cmd_id = IDM_THEME_SYSTEM then
        follow_system_theme = true
        ApplyTheme(handle, IsWindowsDarkMode())
        SaveSettings()
        return 0
      elseif cmd_id = IDM_THEME_LIGHT then
        follow_system_theme = false
        ApplyTheme(handle, false)
        SaveSettings()
        return 0
      elseif cmd_id = IDM_THEME_DARK then
        follow_system_theme = false
        ApplyTheme(handle, true)
        SaveSettings()
        return 0
      elseif cmd_id = IDM_OPT_SHOW_SEARCH then
        show_tab_search = not show_tab_search
        if show_tab_search = false then
          CloseTabSearch()
        end if
        UpdateThemeMenuChecks()
        TabsHandleResize(handle)
        SaveSettings()
        return 0
      end if
      dim res as LRESULT = ChainNextProc(handle, message, w_param, l_param)
      if cmd_id >= 4300 andalso cmd_id <= 4330 then
        RefreshMdiChildFrames(handle)
      end if
      EnforceTitleBarChildBounds(handle)
      return res
    case AKDN_MAIN_ONSTART_FINISH
      dim res as LRESULT = ChainNextProc(handle, message, w_param, l_param)
      SyncTabsWithAkelPad(handle)
      EnforceTitleBarChildBounds(handle)
      return res
    case AKDN_FRAME_ACTIVATE, AKDN_FRAME_DEACTIVATE, AKDN_FRAME_DESTROY, AKDN_FRAME_NOWINDOWS, AKDN_OPENDOCUMENT_FINISH, AKDN_SAVEDOCUMENT_FINISH
      dim res as LRESULT = ChainNextProc(handle, message, w_param, l_param)
      SyncTabsWithAkelPad(handle)
      return res
    case AKDN_SIZE_ONSTART
      dim ns as NSIZE ptr = cast(NSIZE ptr, l_param)
      dim tbr as RECT = win32_titlebar_rect(handle)
      dim tbr_h as integer = tbr.bottom - tbr.top
      if ns <> NULL andalso tbr_h > 0 then
        ns->rcCurrent.top += tbr_h
        ns->rcCurrent.bottom -= tbr_h
        if ns->rcCurrent.bottom < 0 then ns->rcCurrent.bottom = 0
      end if
      TabsHandleResize(handle)
      return ChainNextProc(handle, message, w_param, l_param)
    case AKDN_SIZE_ONFINISH
      dim res as LRESULT = ChainNextProc(handle, message, w_param, l_param)
      RefreshMdiChildFrames(handle)
      EnforceTitleBarChildBounds(handle)
      return res
    case AKDN_MAIN_ONFINISH
      dim next_proc as WNDPROC = NULL
      if lpMainProcData <> NULL then
        next_proc = lpMainProcData->NextProc
        SendMessageW(handle, AKD_SETMAINPROC, 0, cast(LPARAM, @lpMainProcData))
        lpMainProcData = NULL
      end if
      DeactivatePlugin(handle, false)
      if next_proc <> NULL then
        return CallWindowProcW(next_proc, handle, message, w_param, l_param)
      end if
      return 0
    case WM_TIMER
      if w_param = TAB_ANIM_TIMER_ID then
        TabsUpdateAnimation(handle)
        return 0
      elseif w_param = MOD_POLL_TIMER_ID then
        PollTabsModifiedState(handle)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_MOUSEWHEEL
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      ScreenToClient(handle, @cursor_point)
      dim tbr as RECT = win32_titlebar_rect(handle)
      if cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom then
        dim delta as integer = cint(cshort(HIWORD(w_param)))
        TabsHandleMouseWheel(handle, -delta, cursor_point)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_MOUSEHWHEEL
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      ScreenToClient(handle, @cursor_point)
      dim tbr as RECT = win32_titlebar_rect(handle)
      if cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom then
        dim delta as integer = cint(cshort(HIWORD(w_param)))
        TabsHandleMouseWheel(handle, delta, cursor_point)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_SETTINGCHANGE
      if follow_system_theme = true andalso l_param <> 0 then
        dim setting as wstring ptr = cast(wstring ptr, l_param)
        if lstrcmpW(setting, @wstr("ImmersiveColorSet")) = 0 then
          ApplyTheme(handle, IsWindowsDarkMode())
        end if
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_ACTIVATE
      if (w_param and &hFFFF) = 0 then
        TabsCancelDrag(handle)
        title_bar_hovered_button = CustomTitleBarHoveredButton_None
        TabsHandleMouseLeave(handle)
      end if
      dim title_bar_rect as RECT = win32_titlebar_rect(handle)
      InvalidateRect(handle, @title_bar_rect, FALSE)
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_ENTERMENULOOP, WM_EXITMENULOOP
      if is_showing_akel_main_menu = true then
        dim res as LRESULT = ChainNextProc(handle, message, FALSE, l_param)
        if GetMenu(handle) <> NULL then
          SetMenu(handle, NULL)
        end if
        return res
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_CAPTURECHANGED
      TabsCancelDrag(handle)
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_NCHITTEST
      dim hit as LRESULT = ChainNextProc(handle, message, w_param, l_param)
      select case hit
        case HTNOWHERE, HTRIGHT, HTLEFT, HTTOPLEFT, HTTOP, HTTOPRIGHT, HTBOTTOMRIGHT, HTBOTTOM, HTBOTTOMLEFT
          return hit
      end select
      dim dpi as UINT = 96
      if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      ScreenToClient(handle, @cursor_point)
      if not win32_window_is_maximized(handle) andalso cursor_point.y >= 0 andalso cursor_point.y < win32_dpi_scale(3, dpi) then
        return HTTOP
      end if
      dim tbr as RECT = win32_titlebar_rect(handle)
      UpdateLayout(handle)
      if cursor_point.y < tbr.bottom then
        dim btn_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @tbr)
        if PtInRect(@btn_rects.maximize, cursor_point) <> 0 then
          return HTMAXBUTTON
        end if
        if PtInRect(@btn_rects.close_rect, cursor_point) <> 0 orelse PtInRect(@btn_rects.minimize, cursor_point) <> 0 then
          return HTCAPTION
        end if
        dim strip_limit as integer = btn_rects.minimize.left - win32_dpi_scale(6, dpi)
        if cursor_point.x < strip_limit then
          if PtInRect(@menu_btn_rect, cursor_point) <> 0 then return HTCLIENT
          if show_tab_search = true andalso PtInRect(@search_btn_rect, cursor_point) <> 0 then return HTCLIENT
          if PtInRect(@add_btn_rect, cursor_point) <> 0 then return HTCLIENT
          dim clip_left as integer = iif(show_tab_search = true, search_btn_rect.right, menu_btn_rect.right) + win32_dpi_scale(2, dpi)
          dim tabs_limit as integer = add_btn_rect.left - win32_dpi_scale(4, dpi)
          if cursor_point.x >= clip_left andalso cursor_point.x < tabs_limit then
            for i as integer = 0 to num_tabs - 1
              if PtInRect(@tabs(i).rect, cursor_point) <> 0 then return HTCLIENT
            next
          end if
        end if
        return HTCAPTION
      end if
      return HTCLIENT
    case WM_PAINT
      PaintTitleBar(handle)
      return 0
    case WM_NCMOUSEMOVE
      dim tme as WIN32_TME
      tme.cbSize = sizeof(WIN32_TME)
      tme.dwFlags = TME_LEAVE or TME_NONCLIENT
      tme.hwndTrack = handle
      tme.dwHoverTime = 0
      TrackMouseEvent_(@tme)
      dim cursor_point as POINT
      GetCursorPos(@cursor_point)
      ScreenToClient(handle, @cursor_point)
      dim title_bar_rect as RECT = win32_titlebar_rect(handle)
      dim button_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @title_bar_rect)
      dim new_hovered_button as CustomTitleBarHoveredButton = CustomTitleBarHoveredButton_None
      if PtInRect(@button_rects.close_rect, cursor_point) <> 0 then
        new_hovered_button = CustomTitleBarHoveredButton_Close
      elseif PtInRect(@button_rects.minimize, cursor_point) <> 0 then
        new_hovered_button = CustomTitleBarHoveredButton_Minimize
      elseif PtInRect(@button_rects.maximize, cursor_point) <> 0 then
        new_hovered_button = CustomTitleBarHoveredButton_Maximize
      end if
      if new_hovered_button <> title_bar_hovered_button then
        InvalidateRect(handle, @button_rects.close_rect, FALSE)
        InvalidateRect(handle, @button_rects.minimize, FALSE)
        InvalidateRect(handle, @button_rects.maximize, FALSE)
        title_bar_hovered_button = new_hovered_button
      end if
      TabsHandleMouseLeave(handle)
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_NCMOUSELEAVE
      dim pt as POINT
      GetCursorPos(@pt)
      dim over_wnd as HWND = WindowFromPoint(pt)
      ScreenToClient(handle, @pt)
      dim tbr as RECT = win32_titlebar_rect(handle)
      dim btn_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @tbr)
      dim still_on_btn as boolean = false
      if over_wnd = handle then
        if PtInRect(@btn_rects.close_rect, pt) <> 0 orelse PtInRect(@btn_rects.maximize, pt) <> 0 orelse PtInRect(@btn_rects.minimize, pt) <> 0 then
          still_on_btn = true
        end if
      end if
      if not still_on_btn andalso title_bar_hovered_button <> CustomTitleBarHoveredButton_None then
        title_bar_hovered_button = CustomTitleBarHoveredButton_None
        InvalidateRect(handle, @btn_rects.close_rect, FALSE)
        InvalidateRect(handle, @btn_rects.minimize, FALSE)
        InvalidateRect(handle, @btn_rects.maximize, FALSE)
      end if
      return 0
    case WM_MOUSEMOVE
      dim tme as WIN32_TME
      tme.cbSize = sizeof(WIN32_TME)
      tme.dwFlags = TME_LEAVE
      tme.hwndTrack = handle
      tme.dwHoverTime = 0
      TrackMouseEvent_(@tme)
      if title_bar_hovered_button <> CustomTitleBarHoveredButton_None then
        dim title_bar_rect as RECT = win32_titlebar_rect(handle)
        InvalidateRect(handle, @title_bar_rect, FALSE)
        title_bar_hovered_button = CustomTitleBarHoveredButton_None
      end if
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      TabsHandleMouseMove(handle, cursor_point)
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_MOUSELEAVE
      TabsHandleMouseLeave(handle)
      return 0
    case WM_LBUTTONDOWN
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      dim tbr as RECT = win32_titlebar_rect(handle)
      if cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom then
        TabsHandleLeftDown(handle, cursor_point)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_LBUTTONDBLCLK
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      dim tbr as RECT = win32_titlebar_rect(handle)
      if cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom then
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_LBUTTONUP
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      if is_dragging_tab = true then
        TabsHandleLeftUp(handle, cursor_point)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_RBUTTONUP
      dim cursor_point as POINT
      cursor_point.x = GET_X_PARAM(l_param)
      cursor_point.y = GET_Y_PARAM(l_param)
      dim tbr as RECT = win32_titlebar_rect(handle)
      if cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom then
        if TabsHandleRightUp(handle, cursor_point) = true then
          return 0
        end if
        ClientToScreen(handle, @cursor_point)
        ShowTitleBarContextMenu(handle, cursor_point.x, cursor_point.y)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_NCLBUTTONDOWN
      if title_bar_hovered_button <> CustomTitleBarHoveredButton_None then
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_NCLBUTTONUP
      if title_bar_hovered_button = CustomTitleBarHoveredButton_Close then
        PostMessageW(handle, WM_CLOSE, 0, 0)
        return 0
      elseif title_bar_hovered_button = CustomTitleBarHoveredButton_Minimize then
        ShowWindow(handle, SW_MINIMIZE)
        return 0
      elseif title_bar_hovered_button = CustomTitleBarHoveredButton_Maximize then
        dim mode as integer = iif(win32_window_is_maximized(handle), SW_NORMAL, SW_MAXIMIZE)
        ShowWindow(handle, mode)
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_NCRBUTTONUP
      if w_param = HTCAPTION then
        ShowTitleBarContextMenu(handle, GET_X_PARAM(l_param), GET_Y_PARAM(l_param))
        return 0
      end if
      return ChainNextProc(handle, message, w_param, l_param)
    case WM_SETCURSOR
      if LOWORD(l_param) = HTCLIENT then
        dim pt as POINT
        GetCursorPos(@pt)
        ScreenToClient(handle, @pt)
        dim tbr as RECT = win32_titlebar_rect(handle)
        if pt.y >= tbr.top andalso pt.y < tbr.bottom then
          SetCursor(LoadCursor(NULL, IDC_ARROW))
          return TRUE
        end if
      end if
      return ChainNextProc(handle, message, w_param, l_param)
  end select
  return ChainNextProc(handle, message, w_param, l_param)
end function
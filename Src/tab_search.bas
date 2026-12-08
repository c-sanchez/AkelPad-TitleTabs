#include once "common.bi"

#define SEARCH_EDIT_ID 101
#define SEARCH_MAX_VISIBLE 8

dim shared hSearchWnd as HWND = NULL
dim shared hSearchEdit as HWND = NULL
dim shared orig_search_edit_proc as WNDPROC = NULL
dim shared hSearchFont as HFONT = NULL
dim shared hSearchEditBrush as HBRUSH = NULL
dim shared search_class_registered as boolean = false
dim shared filtered_indices(0 to MAX_TABS - 1) as integer
dim shared filtered_count as integer = 0
dim shared search_sel_index as integer = 0
dim shared search_hover_index as integer = -1
dim shared search_scroll_idx as integer = 0
dim shared suppress_reopen_tick as DWORD = 0

declare function TabSearchWndProc stdcall(byval hwnd as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT

function ContainsIgnoreCase(byval haystack as wstring ptr, byval needle as wstring ptr) as boolean
  if haystack = NULL orelse needle = NULL then return false
  dim n_len as integer = lstrlenW(needle)
  if n_len <= 0 then return true
  dim h_len as integer = lstrlenW(haystack)
  if h_len < n_len then return false
  dim h_buf as wstring * 260
  dim n_buf as wstring * 260
  lstrcpynW(@h_buf, haystack, 260)
  lstrcpynW(@n_buf, needle, 260)
  CharLowerBuffW(@h_buf, lstrlenW(@h_buf))
  CharLowerBuffW(@n_buf, lstrlenW(@n_buf))
  h_len = lstrlenW(@h_buf)
  n_len = lstrlenW(@n_buf)
  if n_len = 0 then return true
  if h_len < n_len then return false
  for i as integer = 0 to h_len - n_len
    dim matched as boolean = true
    for j as integer = 0 to n_len - 1
      if h_buf[i + j] <> n_buf[j] then
        matched = false
        exit for
      end if
    next
    if matched = true then return true
  next
  return false
end function

function GetSearchDpi() as UINT
  dim dpi as UINT = 96
  if hMainWndGlobal <> NULL andalso GetDpiForWindow_ <> NULL then
    dpi = GetDpiForWindow_(hMainWndGlobal)
  end if
  return dpi
end function

sub EnsureSearchSelectionVisible()
  if search_sel_index < 0 then search_sel_index = 0
  if filtered_count > 0 andalso search_sel_index >= filtered_count then
    search_sel_index = filtered_count - 1
  end if
  if search_sel_index < search_scroll_idx then
    search_scroll_idx = search_sel_index
  elseif search_sel_index >= search_scroll_idx + SEARCH_MAX_VISIBLE then
    search_scroll_idx = search_sel_index - SEARCH_MAX_VISIBLE + 1
  end if
  dim max_scroll as integer = filtered_count - SEARCH_MAX_VISIBLE
  if max_scroll < 0 then max_scroll = 0
  if search_scroll_idx > max_scroll then search_scroll_idx = max_scroll
  if search_scroll_idx < 0 then search_scroll_idx = 0
end sub

sub UpdateSearchPopupSize()
  if hSearchWnd = NULL orelse hMainWndGlobal = NULL then return
  dim dpi as UINT = GetSearchDpi()
  dim pop_w as integer = win32_dpi_scale(280, dpi)
  dim header_h as integer = win32_dpi_scale(40, dpi)
  dim row_h as integer = win32_dpi_scale(28, dpi)
  dim pad_b as integer = win32_dpi_scale(6, dpi)
  dim vis_rows as integer = iif(filtered_count > 0, filtered_count, 1)
  if vis_rows > SEARCH_MAX_VISIBLE then vis_rows = SEARCH_MAX_VISIBLE
  dim pop_h as integer = header_h + (vis_rows * row_h) + pad_b
  dim tbr as RECT = win32_titlebar_rect(hMainWndGlobal)
  dim pt as POINT
  pt.x = search_btn_rect.left
  pt.y = tbr.bottom + win32_dpi_scale(2, dpi)
  ClientToScreen(hMainWndGlobal, @pt)
  dim hMon as HMONITOR = MonitorFromWindow(hMainWndGlobal, MONITOR_DEFAULTTONEAREST)
  if hMon <> NULL then
    dim mi as MONITORINFO
    mi.cbSize = sizeof(MONITORINFO)
    if GetMonitorInfoW(hMon, @mi) <> 0 then
      if pt.x + pop_w > mi.rcWork.right then pt.x = mi.rcWork.right - pop_w
      if pt.x < mi.rcWork.left then pt.x = mi.rcWork.left
      if pt.y + pop_h > mi.rcWork.bottom then pt.y = mi.rcWork.bottom - pop_h
      if pt.y < mi.rcWork.top then pt.y = mi.rcWork.top
    end if
  end if
  SetWindowPos(hSearchWnd, NULL, pt.x, pt.y, pop_w, pop_h, SWP_NOZORDER or SWP_NOACTIVATE)
  if hSearchEdit <> NULL then
    dim ed_x as integer = win32_dpi_scale(10, dpi)
    dim ed_y as integer = win32_dpi_scale(10, dpi)
    dim ed_w as integer = pop_w - (ed_x * 2)
    dim ed_h as integer = win32_dpi_scale(20, dpi)
    SetWindowPos(hSearchEdit, NULL, ed_x, ed_y, ed_w, ed_h, SWP_NOZORDER or SWP_NOACTIVATE)
  end if
end sub

sub RebuildFilteredTabs()
  dim query as wstring * 260
  query = ""
  if hSearchEdit <> NULL then
    GetWindowTextW(hSearchEdit, @query, 260)
  end if
  filtered_count = 0
  for i as integer = 0 to num_tabs - 1
    if query[0] = 0 orelse ContainsIgnoreCase(@tabs(i).title, @query) = true then
      filtered_indices(filtered_count) = i
      filtered_count += 1
    end if
  next
  if filtered_count = 0 then
    search_sel_index = 0
  elseif query[0] = 0 then
    search_sel_index = 0
    for k as integer = 0 to filtered_count - 1
      if filtered_indices(k) = active_tab then
        search_sel_index = k
        exit for
      end if
    next
  else
    search_sel_index = 0
  end if
  search_hover_index = -1
  search_scroll_idx = 0
  EnsureSearchSelectionVisible()
  UpdateSearchPopupSize()
  if hSearchWnd <> NULL then
    InvalidateRect(hSearchWnd, NULL, FALSE)
  end if
end sub

sub ActivateSelectedSearchTab()
  if filtered_count <= 0 orelse search_sel_index < 0 orelse search_sel_index >= filtered_count then
    CloseTabSearch()
    return
  end if
  dim tab_idx as integer = filtered_indices(search_sel_index)
  CloseTabSearch()
  if hMainWndGlobal <> NULL andalso tab_idx >= 0 andalso tab_idx < num_tabs then
    dim target_fr as FRAMEDATA ptr = tabs(tab_idx).lpFrame
    if target_fr <> NULL then
      SendMessageW(hMainWndGlobal, AKD_FRAMEACTIVATE, 0, cast(LPARAM, target_fr))
    end if
    active_tab = tab_idx
    EnsureTabVisible(hMainWndGlobal, tab_idx)
    dim tbr as RECT = win32_titlebar_rect(hMainWndGlobal)
    InvalidateRect(hMainWndGlobal, @tbr, FALSE)
  end if
end sub

function SearchEditSubclassProc stdcall(byval hwnd as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT
  select case message
    case WM_KEYDOWN
      if w_param = VK_ESCAPE then
        CloseTabSearch()
        if hMainWndGlobal <> NULL then
          SetFocus(hMainWndGlobal)
        end if
        return 0
      elseif w_param = VK_RETURN then
        ActivateSelectedSearchTab()
        return 0
      elseif w_param = VK_DOWN then
        if filtered_count > 0 then
          search_sel_index += 1
          if search_sel_index >= filtered_count then search_sel_index = 0
          EnsureSearchSelectionVisible()
          InvalidateRect(hSearchWnd, NULL, FALSE)
        end if
        return 0
      elseif w_param = VK_UP then
        if filtered_count > 0 then
          search_sel_index -= 1
          if search_sel_index < 0 then search_sel_index = filtered_count - 1
          EnsureSearchSelectionVisible()
          InvalidateRect(hSearchWnd, NULL, FALSE)
        end if
        return 0
      elseif w_param = asc("A") andalso (GetKeyState(VK_CONTROL) and &h8000) <> 0 andalso (GetKeyState(VK_MENU) and &h8000) = 0 andalso (GetKeyState(VK_SHIFT) and &h8000) = 0 then
        SendMessageW(hwnd, EM_SETSEL, 0, -1)
        return 0
      end if
    case WM_CHAR
      if w_param = VK_RETURN orelse w_param = VK_ESCAPE orelse w_param = 1 then
        return 0
      end if
    case WM_MOUSEWHEEL
      if hSearchWnd <> NULL then
        SendMessageW(hSearchWnd, WM_MOUSEWHEEL, w_param, l_param)
        return 0
      end if
  end select
  if orig_search_edit_proc <> NULL then
    return CallWindowProcW(orig_search_edit_proc, hwnd, message, w_param, l_param)
  end if
  return DefWindowProcW(hwnd, message, w_param, l_param)
end function

sub PaintSearchPopup(byval hwnd as HWND)
  dim ps as PAINTSTRUCT
  dim hdc as HDC = BeginPaint(hwnd, @ps)
  dim rc as RECT
  GetClientRect(hwnd, @rc)
  dim w as integer = rc.right - rc.left
  dim h as integer = rc.bottom - rc.top
  if w <= 0 orelse h <= 0 then
    EndPaint(hwnd, @ps)
    return
  end if
  dim dpi as UINT = GetSearchDpi()
  dim mem_dc as HDC = CreateCompatibleDC(hdc)
  dim mem_bmp as HBITMAP = CreateCompatibleBitmap(hdc, w, h)
  dim old_bmp as HBITMAP = cast(HBITMAP, SelectObject(mem_dc, mem_bmp))
  dim bg_col as COLORREF = iif(is_dark_theme = true, RGB(34, 34, 34), RGB(248, 248, 248))
  dim border_col as COLORREF = iif(is_dark_theme = true, RGB(68, 68, 68), RGB(200, 200, 200))
  dim edit_bg as COLORREF = iif(is_dark_theme = true, RGB(48, 48, 48), RGB(255, 255, 255))
  dim edit_border as COLORREF = iif(is_dark_theme = true, RGB(88, 88, 88), RGB(180, 180, 180))
  dim row_sel_col as COLORREF = iif(is_dark_theme = true, RGB(58, 58, 64), RGB(228, 232, 238))
  dim row_hover_col as COLORREF = iif(is_dark_theme = true, RGB(46, 46, 50), RGB(238, 240, 244))
  dim text_col as COLORREF = iif(is_dark_theme = true, RGB(240, 240, 240), RGB(25, 25, 25))
  dim muted_col as COLORREF = iif(is_dark_theme = true, RGB(150, 150, 150), RGB(120, 120, 120))
  dim accent_col as COLORREF = iif(is_dark_theme = true, RGB(96, 205, 255), RGB(0, 103, 192))
  dim br_bg as HBRUSH = CreateSolidBrush(bg_col)
  FillRect(mem_dc, @rc, br_bg)
  DeleteObject(br_bg)
  dim ed_box as RECT
  ed_box.left = win32_dpi_scale(6, dpi)
  ed_box.top = win32_dpi_scale(6, dpi)
  ed_box.right = w - win32_dpi_scale(6, dpi)
  ed_box.bottom = win32_dpi_scale(34, dpi)
  dim br_ed as HBRUSH = CreateSolidBrush(edit_bg)
  dim pn_ed as HPEN = CreatePen(PS_SOLID, 1, edit_border)
  SelectObject(mem_dc, br_ed)
  SelectObject(mem_dc, pn_ed)
  RoundRect(mem_dc, ed_box.left, ed_box.top, ed_box.right, ed_box.bottom, win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
  DeleteObject(br_ed)
  DeleteObject(pn_ed)
  dim fnt as HFONT = CreateFontW(win32_dpi_scale(14, dpi), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH or FF_DONTCARE, @wstr("Segoe UI"))
  dim old_fnt as HFONT = cast(HFONT, SelectObject(mem_dc, fnt))
  SetBkMode(mem_dc, TRANSPARENT)
  dim header_h as integer = win32_dpi_scale(40, dpi)
  dim row_h as integer = win32_dpi_scale(28, dpi)
  dim pad_x as integer = win32_dpi_scale(6, dpi)
  if filtered_count = 0 then
    dim msg_rc as RECT
    msg_rc.left = pad_x
    msg_rc.top = header_h
    msg_rc.right = w - pad_x
    msg_rc.bottom = header_h + row_h
    SetTextColor(mem_dc, muted_col)
    DrawTextW(mem_dc, @wstr("No matching tabs"), -1, @msg_rc, DT_CENTER or DT_VCENTER or DT_SINGLELINE)
  else
    dim vis_rows as integer = filtered_count - search_scroll_idx
    if vis_rows > SEARCH_MAX_VISIBLE then vis_rows = SEARCH_MAX_VISIBLE
    dim has_scroll as boolean = (filtered_count > SEARCH_MAX_VISIBLE)
    dim item_right as integer = w - pad_x - iif(has_scroll = true, win32_dpi_scale(6, dpi), 0)
    for v as integer = 0 to vis_rows - 1
      dim list_idx as integer = search_scroll_idx + v
      dim tab_idx as integer = filtered_indices(list_idx)
      dim item_rc as RECT
      item_rc.left = pad_x
      item_rc.top = header_h + (v * row_h)
      item_rc.right = item_right
      item_rc.bottom = item_rc.top + row_h
      if list_idx = search_sel_index orelse list_idx = search_hover_index then
        dim r_col as COLORREF = iif(list_idx = search_sel_index, row_sel_col, row_hover_col)
        dim br_row as HBRUSH = CreateSolidBrush(r_col)
        SelectObject(mem_dc, br_row)
        SelectObject(mem_dc, GetStockObject(NULL_PEN))
        RoundRect(mem_dc, item_rc.left, item_rc.top + 1, item_rc.right, item_rc.bottom - 1, win32_dpi_scale(5, dpi), win32_dpi_scale(5, dpi))
        DeleteObject(br_row)
      end if
      if tab_idx = active_tab then
        dim acc_rc as RECT
        acc_rc.left = item_rc.left + win32_dpi_scale(2, dpi)
        acc_rc.top = item_rc.top + win32_dpi_scale(6, dpi)
        acc_rc.right = acc_rc.left + win32_dpi_scale(3, dpi)
        acc_rc.bottom = item_rc.bottom - win32_dpi_scale(6, dpi)
        dim br_acc as HBRUSH = CreateSolidBrush(accent_col)
        FillRect(mem_dc, @acc_rc, br_acc)
        DeleteObject(br_acc)
      end if
      dim txt_rc as RECT = item_rc
      txt_rc.left += win32_dpi_scale(10, dpi)
      txt_rc.right -= win32_dpi_scale(8, dpi)
      SetTextColor(mem_dc, text_col)
      dim disp_title as wstring * 136
      if tabs(tab_idx).is_modified = true then
        disp_title = "* " & tabs(tab_idx).title
      else
        disp_title = tabs(tab_idx).title
      end if
      DrawTextW(mem_dc, @disp_title, -1, @txt_rc, DT_VCENTER or DT_SINGLELINE or DT_WORD_ELLIPSIS)
    next
    if has_scroll = true then
      dim track_h as integer = SEARCH_MAX_VISIBLE * row_h
      dim thumb_h as integer = (SEARCH_MAX_VISIBLE * track_h) \ filtered_count
      if thumb_h < win32_dpi_scale(16, dpi) then thumb_h = win32_dpi_scale(16, dpi)
      dim max_scroll as integer = filtered_count - SEARCH_MAX_VISIBLE
      dim thumb_y as integer = header_h + ((search_scroll_idx * (track_h - thumb_h)) \ max_scroll)
      dim sb_rc as RECT
      sb_rc.left = w - win32_dpi_scale(6, dpi)
      sb_rc.top = thumb_y
      sb_rc.right = w - win32_dpi_scale(3, dpi)
      sb_rc.bottom = thumb_y + thumb_h
      dim br_sb as HBRUSH = CreateSolidBrush(muted_col)
      FillRect(mem_dc, @sb_rc, br_sb)
      DeleteObject(br_sb)
    end if
  end if
  SelectObject(mem_dc, old_fnt)
  DeleteObject(fnt)
  dim br_border as HBRUSH = CreateSolidBrush(border_col)
  FrameRect(mem_dc, @rc, br_border)
  DeleteObject(br_border)
  BitBlt(hdc, 0, 0, w, h, mem_dc, 0, 0, SRCCOPY)
  SelectObject(mem_dc, old_bmp)
  DeleteObject(mem_bmp)
  DeleteDC(mem_dc)
  EndPaint(hwnd, @ps)
end sub

function TabSearchWndProc stdcall(byval hwnd as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT
  select case message
    case WM_ACTIVATE
      if LOWORD(w_param) = WA_INACTIVE then
        if cast(HWND, l_param) = hMainWndGlobal andalso hMainWndGlobal <> NULL then
          dim pt as POINT
          GetCursorPos(@pt)
          ScreenToClient(hMainWndGlobal, @pt)
          if PtInRect(@search_btn_rect, pt) <> 0 then
            suppress_reopen_tick = GetTickCount()
          end if
        end if
        CloseTabSearch()
        return 0
      end if
    case WM_SETFOCUS
      if hSearchEdit <> NULL then
        SetFocus(hSearchEdit)
      end if
      return 0
    case WM_CTLCOLOREDIT
      if cast(HWND, l_param) = hSearchEdit then
        dim hdc as HDC = cast(HDC, w_param)
        dim edit_bg as COLORREF = iif(is_dark_theme = true, RGB(48, 48, 48), RGB(255, 255, 255))
        dim text_col as COLORREF = iif(is_dark_theme = true, RGB(240, 240, 240), RGB(25, 25, 25))
        SetTextColor(hdc, text_col)
        SetBkColor(hdc, edit_bg)
        if hSearchEditBrush = NULL then
          hSearchEditBrush = CreateSolidBrush(edit_bg)
        end if
        return cast(LRESULT, hSearchEditBrush)
      end if
    case WM_COMMAND
      if LOWORD(w_param) = SEARCH_EDIT_ID andalso HIWORD(w_param) = EN_CHANGE then
        RebuildFilteredTabs()
        return 0
      end if
    case WM_MOUSEMOVE
      dim tme as WIN32_TME
      tme.cbSize = sizeof(WIN32_TME)
      tme.dwFlags = TME_LEAVE
      tme.hwndTrack = hwnd
      tme.dwHoverTime = 0
      TrackMouseEvent_(@tme)
      dim dpi as UINT = GetSearchDpi()
      dim header_h as integer = win32_dpi_scale(40, dpi)
      dim row_h as integer = win32_dpi_scale(28, dpi)
      dim y as integer = GET_Y_PARAM(l_param)
      dim new_hover as integer = -1
      if y >= header_h andalso filtered_count > 0 then
        dim v as integer = (y - header_h) \ row_h
        dim idx as integer = search_scroll_idx + v
        if idx >= 0 andalso idx < filtered_count then
          new_hover = idx
        end if
      end if
      if new_hover <> search_hover_index then
        search_hover_index = new_hover
        InvalidateRect(hwnd, NULL, FALSE)
      end if
      return 0
    case WM_MOUSELEAVE
      if search_hover_index <> -1 then
        search_hover_index = -1
        InvalidateRect(hwnd, NULL, FALSE)
      end if
      return 0
    case WM_LBUTTONDOWN
      dim dpi as UINT = GetSearchDpi()
      dim header_h as integer = win32_dpi_scale(40, dpi)
      dim row_h as integer = win32_dpi_scale(28, dpi)
      dim y as integer = GET_Y_PARAM(l_param)
      if y >= header_h andalso filtered_count > 0 then
        dim v as integer = (y - header_h) \ row_h
        dim idx as integer = search_scroll_idx + v
        if idx >= 0 andalso idx < filtered_count then
          search_sel_index = idx
          ActivateSelectedSearchTab()
          return 0
        end if
      elseif hSearchEdit <> NULL then
        SetFocus(hSearchEdit)
      end if
      return 0
    case WM_MOUSEWHEEL
      if filtered_count > SEARCH_MAX_VISIBLE then
        dim delta as integer = cint(cshort(HIWORD(w_param)))
        dim max_scroll as integer = filtered_count - SEARCH_MAX_VISIBLE
        if delta > 0 then
          search_scroll_idx -= 1
        elseif delta < 0 then
          search_scroll_idx += 1
        end if
        if search_scroll_idx < 0 then search_scroll_idx = 0
        if search_scroll_idx > max_scroll then search_scroll_idx = max_scroll
        InvalidateRect(hwnd, NULL, FALSE)
      end if
      return 0
    case WM_PAINT
      PaintSearchPopup(hwnd)
      return 0
    case WM_DESTROY
      if hSearchEdit <> NULL andalso orig_search_edit_proc <> NULL then
        SetWindowLongPtrW(hSearchEdit, GWLP_WNDPROC, cast(LONG_PTR, orig_search_edit_proc))
      end if
      orig_search_edit_proc = NULL
      hSearchEdit = NULL
      if hSearchFont <> NULL then
        DeleteObject(hSearchFont)
        hSearchFont = NULL
      end if
      if hSearchEditBrush <> NULL then
        DeleteObject(hSearchEditBrush)
        hSearchEditBrush = NULL
      end if
      hSearchWnd = NULL
      if hMainWndGlobal <> NULL then
        dim tbr as RECT = win32_titlebar_rect(hMainWndGlobal)
        InvalidateRect(hMainWndGlobal, @tbr, FALSE)
      end if
      return 0
  end select
  return DefWindowProcW(hwnd, message, w_param, l_param)
end function

sub EnsureSearchClassRegistered()
  if search_class_registered = true then return
  dim wc as WNDCLASSEXW
  wc.cbSize = sizeof(WNDCLASSEXW)
  wc.style = 0
  wc.lpfnWndProc = @TabSearchWndProc
  wc.cbClsExtra = 0
  wc.cbWndExtra = 0
  wc.hInstance = hInstanceGlobal
  wc.hIcon = NULL
  wc.hCursor = LoadCursorW(NULL, cast(wstring ptr, IDC_ARROW))
  wc.hbrBackground = NULL
  wc.lpszMenuName = NULL
  wc.lpszClassName = @wstr("TitleTabsTabSearch")
  wc.hIconSm = NULL
  if RegisterClassExW(@wc) <> 0 then
    search_class_registered = true
  end if
end sub

function IsTabSearchOpen() as boolean
  return (hSearchWnd <> NULL andalso IsWindow(hSearchWnd) <> 0)
end function

function ShouldSuppressSearchReopen() as boolean
  if suppress_reopen_tick = 0 then return false
  dim elapsed as DWORD = GetTickCount() - suppress_reopen_tick
  suppress_reopen_tick = 0
  return (elapsed < 250)
end function

sub CloseTabSearch()
  if hSearchWnd <> NULL then
    dim hwnd_to_close as HWND = hSearchWnd
    hSearchWnd = NULL
    DestroyWindow(hwnd_to_close)
  end if
end sub

sub ToggleTabSearch(byval handle as HWND)
  if IsTabSearchOpen() = true then
    CloseTabSearch()
    return
  end if
  if handle = NULL orelse show_tab_search = false then return
  EnsureSearchClassRegistered()
  if search_class_registered = false then return
  dim dpi as UINT = GetSearchDpi()
  hSearchWnd = CreateWindowExW(WS_EX_TOOLWINDOW, @wstr("TitleTabsTabSearch"), @wstr(""), WS_POPUP, 0, 0, win32_dpi_scale(280, dpi), win32_dpi_scale(70, dpi), handle, NULL, hInstanceGlobal, NULL)
  if hSearchWnd = NULL then return
  hSearchEdit = CreateWindowExW(0, @wstr("EDIT"), @wstr(""), WS_CHILD or WS_VISIBLE or ES_AUTOHSCROLL, 10, 10, 260, 20, hSearchWnd, cast(HMENU, SEARCH_EDIT_ID), hInstanceGlobal, NULL)
  if hSearchEdit <> NULL then
    hSearchFont = CreateFontW(win32_dpi_scale(14, dpi), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH or FF_DONTCARE, @wstr("Segoe UI"))
    if hSearchFont <> NULL then
      SendMessageW(hSearchEdit, WM_SETFONT, cast(WPARAM, hSearchFont), TRUE)
    end if
    SendMessageW(hSearchEdit, EM_SETCUEBANNER, TRUE, cast(LPARAM, @wstr("Filter tabs...")))
    orig_search_edit_proc = cast(WNDPROC, SetWindowLongPtrW(hSearchEdit, GWLP_WNDPROC, cast(LONG_PTR, @SearchEditSubclassProc)))
  end if
  RebuildFilteredTabs()
  ShowWindow(hSearchWnd, SW_SHOW)
  if hSearchEdit <> NULL then
    SetFocus(hSearchEdit)
  end if
  dim tbr as RECT = win32_titlebar_rect(handle)
  InvalidateRect(handle, @tbr, FALSE)
  dim msg as MSG
  dim msg_ret as BOOL
  do while IsTabSearchOpen() = true
    msg_ret = GetMessageW(@msg, NULL, 0, 0)
    if msg_ret <= 0 then
      CloseTabSearch()
      if msg_ret = 0 then
        PostQuitMessage(cint(msg.wParam))
      end if
      exit do
    end if
    TranslateMessage(@msg)
    DispatchMessageW(@msg)
  loop
end sub

sub RefreshTabSearchList()
  if IsTabSearchOpen() = true then
    RebuildFilteredTabs()
  end if
end sub

sub UpdateTabSearchTheme()
  if hSearchEditBrush <> NULL then
    DeleteObject(hSearchEditBrush)
    hSearchEditBrush = NULL
  end if
  if IsTabSearchOpen() = true then
    if hSearchEdit <> NULL then
      InvalidateRect(hSearchEdit, NULL, TRUE)
    end if
    InvalidateRect(hSearchWnd, NULL, FALSE)
  end if
end sub

sub ShutdownTabSearch()
  CloseTabSearch()
  if search_class_registered = true andalso hInstanceGlobal <> NULL then
    UnregisterClassW(@wstr("TitleTabsTabSearch"), hInstanceGlobal)
    search_class_registered = false
  end if
  suppress_reopen_tick = 0
end sub
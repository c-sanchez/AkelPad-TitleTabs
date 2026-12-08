#include once "common.bi"

dim shared drag_start_x as integer = 0
dim shared drag_offset_x as integer = 0
dim shared last_drag_x as integer = 0
dim shared tab_anim_active as boolean = false

sub RefreshMdiChildFrames(byval handle as HWND)
  if is_plugin_active = false then return
  dim nMDI as integer = cast(integer, SendMessageW(handle, AKD_GETMAININFO, MI_MDI, 0))
  if nMDI <> WMD_MDI then return
  dim hMdiClient as HWND = cast(HWND, SendMessageW(handle, AKD_GETMAININFO, MI_WNDMDICLIENT, 0))
  if hMdiClient = NULL then return
  dim hChild as HWND = GetWindow(hMdiClient, GW_CHILD)
  do while hChild <> NULL
    if IsWindowVisible(hChild) <> 0 andalso IsZoomed(hChild) = 0 then
      dim st as LONG_PTR = GetWindowLongPtrW(hChild, GWL_STYLE)
      dim req_style as LONG_PTR = WS_CAPTION or WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX or WS_THICKFRAME
      if (st and req_style) <> req_style then
        SetWindowLongPtrW(hChild, GWL_STYLE, st or req_style)
        SetWindowPos(hChild, NULL, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE)
      end if
      RedrawWindow(hChild, NULL, NULL, RDW_FRAME or RDW_INVALIDATE)
    end if
    hChild = GetWindow(hChild, GW_HWNDNEXT)
  loop
end sub

sub StartTabAnimation(byval handle as HWND)
  if tab_anim_active = false then
    SetTimer(handle, TAB_ANIM_TIMER_ID, 15, NULL)
    tab_anim_active = true
  end if
end sub

sub ExtractTabTitle(byval lpFrame as FRAMEDATA ptr, byval out_buf as wstring ptr, byval max_chars as integer)
  if lpFrame = NULL orelse out_buf = NULL orelse max_chars <= 0 then return
  dim src as const wstring ptr = @lpFrame->wszFile
  if src[0] = 0 andalso lpFrame->ei.wszFile <> NULL then
    src = lpFrame->ei.wszFile
  end if
  if src = NULL orelse src[0] = 0 then
    lstrcpynW(out_buf, @wstr("Untitled"), max_chars)
    return
  end if
  dim length_src as integer = lstrlenW(src)
  dim last_sep as integer = -1
  for i as integer = length_src - 1 to 0 step -1
    if src[i] = asc("\") orelse src[i] = asc("/") then
      last_sep = i
      exit for
    end if
  next
  if last_sep >= 0 andalso last_sep + 1 < length_src then
    lstrcpynW(out_buf, @src[last_sep + 1], max_chars)
  else
    lstrcpynW(out_buf, src, max_chars)
  end if
end sub

function GetTabsStartX(byval dpi as UINT) as integer
  if show_tab_search = true then
    return win32_dpi_scale(6, dpi) + win32_dpi_scale(30, dpi) + win32_dpi_scale(4, dpi) + win32_dpi_scale(24, dpi) + win32_dpi_scale(6, dpi)
  end if
  return win32_dpi_scale(6, dpi) + win32_dpi_scale(30, dpi) + win32_dpi_scale(6, dpi)
end function

function GetMaxTabScroll(byval handle as HWND) as integer
  if num_tabs <= 0 then return 0
  dim tbr as RECT = win32_titlebar_rect(handle)
  dim btn_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @tbr)
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim start_x as integer = GetTabsStartX(dpi)
  dim tab_w as integer = win32_dpi_scale(180, dpi)
  dim tab_gap as integer = win32_dpi_scale(10, dpi)
  dim add_w as integer = win32_dpi_scale(22, dpi)
  dim add_gap as integer = win32_dpi_scale(10, dpi)
  dim add_margin_r as integer = win32_dpi_scale(10, dpi)
  dim max_add_left as integer = btn_rects.minimize.left - add_margin_r - add_w
  dim viewport_right as integer = max_add_left - add_gap
  dim total_end as integer = start_x + (num_tabs * tab_w) + ((num_tabs - 1) * tab_gap) + win32_dpi_scale(6, dpi)
  dim max_s as integer = total_end - viewport_right
  if max_s < 0 then max_s = 0
  return max_s
end function

sub EnsureTabVisible(byval handle as HWND, byval idx as integer)
  if idx < 0 orelse idx >= num_tabs then return
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim start_x as integer = GetTabsStartX(dpi)
  dim add_gap as integer = win32_dpi_scale(10, dpi)
  dim viewport_right as integer = add_btn_rect.left - add_gap
  if tabs(idx).rect.left < start_x then
    tab_scroll_x -= (start_x - tabs(idx).rect.left)
    UpdateLayout(handle)
    StartTabAnimation(handle)
  elseif tabs(idx).rect.right + win32_dpi_scale(6, dpi) > viewport_right then
    tab_scroll_x += (tabs(idx).rect.right + win32_dpi_scale(6, dpi) - viewport_right)
    UpdateLayout(handle)
    StartTabAnimation(handle)
  end if
end sub

sub SyncTabsWithAkelPad(byval handle as HWND)
  dim akel_frames(0 to MAX_TABS - 1) as FRAMEDATA ptr
  dim akel_ids(0 to MAX_TABS - 1) as INT_PTR
  dim akel_count as integer = 0
  for idx as integer = 0 to MAX_TABS - 1
    dim fr as FRAMEDATA ptr = cast(FRAMEDATA ptr, SendMessageW(handle, AKD_FRAMEFINDW, FWF_BYTABINDEX, cast(LPARAM, idx)))
    if fr = NULL then exit for
    akel_frames(akel_count) = fr
    akel_ids(akel_count) = cast(INT_PTR, SendMessageW(handle, AKD_GETFRAMEINFO, FI_FRAMEID, cast(LPARAM, fr)))
    akel_count += 1
  next
  if akel_count = 0 then
    dim cur_fr as FRAMEDATA ptr = cast(FRAMEDATA ptr, SendMessageW(handle, AKD_FRAMEFINDW, FWF_CURRENT, 0))
    if cur_fr <> NULL then
      akel_frames(0) = cur_fr
      akel_ids(0) = cast(INT_PTR, SendMessageW(handle, AKD_GETFRAMEINFO, FI_FRAMEID, cast(LPARAM, cur_fr)))
      akel_count = 1
    end if
  end if
  dim new_tabs(0 to MAX_TABS - 1) as TabItem
  dim new_count as integer = 0
  dim used_old(0 to MAX_TABS - 1) as boolean
  dim added_new as boolean = false
  for j as integer = 0 to akel_count - 1
    if new_count >= MAX_TABS then exit for
    dim found_i as integer = -1
    for i as integer = 0 to num_tabs - 1
      if used_old(i) = false andalso tabs(i).nFrameID = akel_ids(j) then
        found_i = i
        exit for
      end if
    next
    if found_i <> -1 then
      used_old(found_i) = true
      new_tabs(new_count) = tabs(found_i)
      new_tabs(new_count).lpFrame = akel_frames(j)
      ExtractTabTitle(akel_frames(j), @new_tabs(new_count).title, 128)
      new_tabs(new_count).is_modified = (SendMessageW(handle, AKD_GETFRAMEINFO, FI_MODIFIED, cast(LPARAM, akel_frames(j))) <> 0)
    else
      new_tabs(new_count).nFrameID = akel_ids(j)
      new_tabs(new_count).lpFrame = akel_frames(j)
      ExtractTabTitle(akel_frames(j), @new_tabs(new_count).title, 128)
      new_tabs(new_count).is_modified = (SendMessageW(handle, AKD_GETFRAMEINFO, FI_MODIFIED, cast(LPARAM, akel_frames(j))) <> 0)
      new_tabs(new_count).has_visual = false
      added_new = true
    end if
    new_count += 1
  next
  dim prev_count as integer = num_tabs
  num_tabs = new_count
  for i as integer = 0 to num_tabs - 1
    tabs(i) = new_tabs(i)
  next
  dim active_fr as FRAMEDATA ptr = cast(FRAMEDATA ptr, SendMessageW(handle, AKD_FRAMEFINDW, FWF_CURRENT, 0))
  dim active_id as INT_PTR = 0
  if active_fr <> NULL then
    active_id = cast(INT_PTR, SendMessageW(handle, AKD_GETFRAMEINFO, FI_FRAMEID, cast(LPARAM, active_fr)))
  end if
  active_tab = -1
  for i as integer = 0 to num_tabs - 1
    if active_fr <> NULL andalso tabs(i).nFrameID = active_id then
      active_tab = i
      exit for
    end if
  next
  if hovered_tab >= num_tabs then hovered_tab = -1
  if hovered_close >= num_tabs then hovered_close = -1
  UpdateLayout(handle)
  if active_tab >= 0 then
    EnsureTabVisible(handle, active_tab)
  end if
  if added_new = true orelse prev_count <> num_tabs then
    StartTabAnimation(handle)
  end if
  RefreshMdiChildFrames(handle)
  RefreshTabSearchList()
  dim tbr as RECT = win32_titlebar_rect(handle)
  InvalidateRect(handle, @tbr, FALSE)
end sub

sub PollTabsModifiedState(byval handle as HWND)
  if is_plugin_active = false orelse num_tabs <= 0 then return
  dim changed as boolean = false
  for i as integer = 0 to num_tabs - 1
    if tabs(i).lpFrame = NULL then continue for
    if SendMessageW(handle, AKD_FRAMEISVALID, 0, cast(LPARAM, tabs(i).lpFrame)) = 0 then
      SyncTabsWithAkelPad(handle)
      return
    end if
    dim cur_mod as boolean = (SendMessageW(handle, AKD_GETFRAMEINFO, FI_MODIFIED, cast(LPARAM, tabs(i).lpFrame)) <> 0)
    if cur_mod <> tabs(i).is_modified then
      tabs(i).is_modified = cur_mod
      changed = true
    end if
    dim cur_title as wstring * 128
    ExtractTabTitle(tabs(i).lpFrame, @cur_title, 128)
    if lstrcmpW(@cur_title, @tabs(i).title) <> 0 then
      lstrcpynW(@tabs(i).title, @cur_title, 128)
      changed = true
    end if
  next
  if changed = true then
    dim tbr as RECT = win32_titlebar_rect(handle)
    InvalidateRect(handle, @tbr, FALSE)
  end if
end sub

sub UpdateLayout(byval handle as HWND)
  dim tbr as RECT = win32_titlebar_rect(handle)
  dim btn_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @tbr)
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim start_y as integer = win32_dpi_scale(4, dpi)
  dim tab_h as integer = tbr.bottom - start_y
  dim menu_w as integer = win32_dpi_scale(30, dpi)
  dim menu_h as integer = win32_dpi_scale(22, dpi)
  menu_btn_rect.left = win32_dpi_scale(6, dpi)
  menu_btn_rect.top = start_y + (tab_h - menu_h) \ 2
  menu_btn_rect.right = menu_btn_rect.left + menu_w
  menu_btn_rect.bottom = menu_btn_rect.top + menu_h
  if show_tab_search = true then
    dim search_w as integer = win32_dpi_scale(24, dpi)
    search_btn_rect.left = menu_btn_rect.right + win32_dpi_scale(4, dpi)
    search_btn_rect.top = start_y + (tab_h - menu_h) \ 2
    search_btn_rect.right = search_btn_rect.left + search_w
    search_btn_rect.bottom = search_btn_rect.top + menu_h
  else
    search_btn_rect.left = 0
    search_btn_rect.top = 0
    search_btn_rect.right = 0
    search_btn_rect.bottom = 0
  end if
  dim start_x as integer = GetTabsStartX(dpi)
  dim tab_w as integer = win32_dpi_scale(180, dpi)
  dim tab_gap as integer = win32_dpi_scale(10, dpi)
  dim tab_pitch as integer = tab_w + tab_gap
  dim close_btn_size as integer = win32_dpi_scale(16, dpi)
  dim add_w as integer = win32_dpi_scale(22, dpi)
  dim add_gap as integer = win32_dpi_scale(10, dpi)
  dim add_margin_r as integer = win32_dpi_scale(10, dpi)
  dim max_add_left as integer = btn_rects.minimize.left - add_margin_r - add_w
  if max_add_left < start_x then max_add_left = start_x
  dim max_s as integer = GetMaxTabScroll(handle)
  if tab_scroll_x > max_s then tab_scroll_x = max_s
  if tab_scroll_x < 0 then tab_scroll_x = 0
  for i as integer = 0 to num_tabs - 1
    tabs(i).rect.left = start_x + (i * tab_pitch) - tab_scroll_x
    tabs(i).rect.top = start_y
    tabs(i).rect.right = tabs(i).rect.left + tab_w
    tabs(i).rect.bottom = start_y + tab_h
    tabs(i).close_rect.right = tabs(i).rect.right - win32_dpi_scale(8, dpi)
    tabs(i).close_rect.left = tabs(i).close_rect.right - close_btn_size
    tabs(i).close_rect.top = start_y + (tab_h - close_btn_size) \ 2
    tabs(i).close_rect.bottom = tabs(i).close_rect.top + close_btn_size
    if tabs(i).has_visual = false then
      tabs(i).visual_x = csng(tabs(i).rect.left)
      tabs(i).has_visual = true
    end if
  next
  dim total_end as integer = start_x
  if num_tabs > 0 then
    total_end = start_x + (num_tabs * tab_w) + ((num_tabs - 1) * tab_gap) - tab_scroll_x
  end if
  dim nat_add_left as integer = total_end + add_gap
  if nat_add_left > max_add_left then
    add_btn_rect.left = max_add_left
  else
    add_btn_rect.left = nat_add_left
  end if
  add_btn_rect.top = start_y + (tab_h - add_w) \ 2
  add_btn_rect.right = add_btn_rect.left + add_w
  add_btn_rect.bottom = add_btn_rect.top + add_w
  if add_btn_has_visual = false then
    add_btn_visual_x = csng(add_btn_rect.left)
    add_btn_has_visual = true
  end if
end sub

sub TabsHandleResize(byval handle as HWND)
  UpdateLayout(handle)
  for i as integer = 0 to num_tabs - 1
    tabs(i).visual_x = csng(tabs(i).rect.left)
    tabs(i).has_visual = true
  next
  add_btn_visual_x = csng(add_btn_rect.left)
  add_btn_has_visual = true
  if tab_anim_active = true then
    KillTimer(handle, TAB_ANIM_TIMER_ID)
    tab_anim_active = false
  end if
  dim tbr as RECT = win32_titlebar_rect(handle)
  InvalidateRect(handle, @tbr, FALSE)
end sub

sub MoveAkelTab(byval handle as HWND, byval old_idx as integer, byval new_idx as integer)
  if old_idx = new_idx orelse old_idx < 0 orelse new_idx < 0 then return
  dim hTab as HWND = cast(HWND, SendMessageW(handle, AKD_GETMAININFO, MI_WNDTAB, 0))
  if hTab = NULL then return
  dim cnt as integer = cast(integer, SendMessageW(hTab, TCM_GETITEMCOUNT, 0, 0))
  if old_idx >= cnt orelse new_idx >= cnt then return
  dim text_buf as wstring * 512
  text_buf = ""
  dim tci as AKEL_TCITEMW
  tci.mask = TCIF_TEXT or TCIF_IMAGE or TCIF_PARAM or TCIF_STATE
  tci.dwStateMask = &hFFFFFFFF
  tci.pszText = @text_buf
  tci.cchTextMax = 512
  if SendMessageW(hTab, TCM_GETITEMW, cast(WPARAM, old_idx), cast(LPARAM, @tci)) = 0 then return
  dim cur_sel as integer = cast(integer, SendMessageW(hTab, TCM_GETCURSEL, 0, 0))
  if SendMessageW(hTab, TCM_DELETEITEM, cast(WPARAM, old_idx), 0) = 0 then return
  dim inserted_idx as integer = cast(integer, SendMessageW(hTab, TCM_INSERTITEMW, cast(WPARAM, new_idx), cast(LPARAM, @tci)))
  if inserted_idx <> -1 then
    dim next_sel as integer = cur_sel
    if cur_sel = old_idx then
      next_sel = inserted_idx
    elseif old_idx < cur_sel andalso inserted_idx >= cur_sel then
      next_sel = cur_sel - 1
    elseif old_idx > cur_sel andalso inserted_idx <= cur_sel then
      next_sel = cur_sel + 1
    end if
    if next_sel >= 0 then
      SendMessageW(hTab, TCM_SETCURSEL, cast(WPARAM, next_sel), 0)
    end if
  end if
end sub

sub ApplyDragSwaps(byval handle as HWND)
  if is_dragging_tab = false orelse drag_moved = false then return
  if drag_tab_index < 0 orelse drag_tab_index >= num_tabs then return
  dim tab_w as integer = tabs(drag_tab_index).rect.right - tabs(drag_tab_index).rect.left
  dim swapped as boolean = false
  do while drag_tab_index > 0
    dim prev_center as integer = (tabs(drag_tab_index - 1).rect.left + tabs(drag_tab_index - 1).rect.right) \ 2
    if drag_current_x < prev_center then
      dim old_idx as integer = drag_tab_index
      dim tmp as TabItem = tabs(drag_tab_index)
      tabs(drag_tab_index) = tabs(drag_tab_index - 1)
      tabs(drag_tab_index - 1) = tmp
      drag_tab_index -= 1
      MoveAkelTab(handle, old_idx, drag_tab_index)
      active_tab = drag_tab_index
      hovered_tab = drag_tab_index
      UpdateLayout(handle)
      swapped = true
    else
      exit do
    end if
  loop
  do while drag_tab_index < num_tabs - 1
    dim next_center as integer = (tabs(drag_tab_index + 1).rect.left + tabs(drag_tab_index + 1).rect.right) \ 2
    if (drag_current_x + tab_w) > next_center then
      dim old_idx as integer = drag_tab_index
      dim tmp as TabItem = tabs(drag_tab_index)
      tabs(drag_tab_index) = tabs(drag_tab_index + 1)
      tabs(drag_tab_index + 1) = tmp
      drag_tab_index += 1
      MoveAkelTab(handle, old_idx, drag_tab_index)
      active_tab = drag_tab_index
      hovered_tab = drag_tab_index
      UpdateLayout(handle)
      swapped = true
    else
      exit do
    end if
  loop
  if swapped = true then
    StartTabAnimation(handle)
  end if
end sub

sub TabsUpdateAnimation(byval handle as HWND)
  dim still_animating as boolean = false
  if is_dragging_tab = true andalso drag_moved = true andalso drag_tab_index >= 0 andalso drag_tab_index < num_tabs then
    dim dpi as UINT = 96
    if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
    dim start_x as integer = GetTabsStartX(dpi)
    dim tabs_limit as integer = add_btn_rect.left - win32_dpi_scale(6, dpi)
    dim max_s as integer = GetMaxTabScroll(handle)
    dim scrolled as boolean = false
    if last_drag_x < start_x + win32_dpi_scale(18, dpi) andalso tab_scroll_x > 0 then
      tab_scroll_x -= win32_dpi_scale(10, dpi)
      if tab_scroll_x < 0 then tab_scroll_x = 0
      scrolled = true
    elseif last_drag_x > tabs_limit - win32_dpi_scale(18, dpi) andalso tab_scroll_x < max_s then
      tab_scroll_x += win32_dpi_scale(10, dpi)
      if tab_scroll_x > max_s then tab_scroll_x = max_s
      scrolled = true
    end if
    if scrolled = true then
      UpdateLayout(handle)
      ApplyDragSwaps(handle)
      still_animating = true
    end if
  end if
  for i as integer = 0 to num_tabs - 1
    if is_dragging_tab andalso drag_moved andalso cbool(i = drag_tab_index) then
      tabs(i).visual_x = csng(drag_current_x)
    else
      dim target_x as single = csng(tabs(i).rect.left)
      dim diff as single = target_x - tabs(i).visual_x
      if abs(diff) <= 0.75! then
        tabs(i).visual_x = target_x
      else
        tabs(i).visual_x += diff * 0.32!
        still_animating = true
      end if
    end if
  next
  dim add_target as single = csng(add_btn_rect.left)
  dim add_diff as single = add_target - add_btn_visual_x
  if abs(add_diff) <= 0.75! then
    add_btn_visual_x = add_target
  else
    add_btn_visual_x += add_diff * 0.32!
    still_animating = true
  end if
  if still_animating = false then
    KillTimer(handle, TAB_ANIM_TIMER_ID)
    tab_anim_active = false
  end if
  dim tbr as RECT = win32_titlebar_rect(handle)
  InvalidateRect(handle, @tbr, FALSE)
end sub

sub TabsHandleMouseMove(byval handle as HWND, byval cursor_point as POINT)
  dim tbr as RECT = win32_titlebar_rect(handle)
  dim btn_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @tbr)
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim start_x as integer = GetTabsStartX(dpi)
  dim clip_left as integer = start_x - win32_dpi_scale(4, dpi)
  dim strip_limit as integer = btn_rects.minimize.left - win32_dpi_scale(6, dpi)
  dim tabs_limit as integer = add_btn_rect.left - win32_dpi_scale(4, dpi)
  if is_dragging_tab = true andalso drag_tab_index >= 0 andalso drag_tab_index < num_tabs then
    last_drag_x = cursor_point.x
    if drag_moved = false then
      if abs(cursor_point.x - drag_start_x) >= win32_dpi_scale(4, dpi) then
        drag_moved = true
      end if
    end if
    if drag_moved = true then
      dim tab_w as integer = tabs(drag_tab_index).rect.right - tabs(drag_tab_index).rect.left
      dim min_x as integer = start_x
      if num_tabs > 0 andalso tabs(0).rect.left > min_x then min_x = tabs(0).rect.left
      dim max_x as integer = tabs_limit - tab_w - win32_dpi_scale(4, dpi)
      if num_tabs > 0 andalso tabs(num_tabs - 1).rect.left < max_x then max_x = tabs(num_tabs - 1).rect.left
      if max_x < min_x then max_x = min_x
      dim new_x as integer = cursor_point.x - drag_offset_x
      if new_x < min_x then new_x = min_x
      if new_x > max_x then new_x = max_x
      drag_current_x = new_x
      tabs(drag_tab_index).visual_x = csng(drag_current_x)
      ApplyDragSwaps(handle)
      if tab_scroll_x > 0 andalso last_drag_x < start_x + win32_dpi_scale(18, dpi) then
        StartTabAnimation(handle)
      elseif tab_scroll_x < GetMaxTabScroll(handle) andalso last_drag_x > tabs_limit - win32_dpi_scale(18, dpi) then
        StartTabAnimation(handle)
      end if
      InvalidateRect(handle, @tbr, FALSE)
    end if
    return
  end if
  dim new_hovered_tab as integer = -1
  dim new_hovered_close as integer = -1
  dim new_hovered_add as boolean = false
  dim new_hovered_menu as boolean = false
  dim new_hovered_search as boolean = false
  if cursor_point.x < strip_limit andalso cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom then
    if PtInRect(@menu_btn_rect, cursor_point) <> 0 then
      new_hovered_menu = true
    elseif show_tab_search = true andalso PtInRect(@search_btn_rect, cursor_point) <> 0 then
      new_hovered_search = true
    elseif PtInRect(@add_btn_rect, cursor_point) <> 0 then
      new_hovered_add = true
    elseif cursor_point.x >= clip_left andalso cursor_point.x < tabs_limit then
      for i as integer = 0 to num_tabs - 1
        if PtInRect(@tabs(i).close_rect, cursor_point) <> 0 then
          new_hovered_tab = i
          new_hovered_close = i
        elseif PtInRect(@tabs(i).rect, cursor_point) <> 0 then
          new_hovered_tab = i
        end if
      next
    end if
  end if
  dim state_changed as boolean = false
  if new_hovered_tab <> hovered_tab then state_changed = true
  if new_hovered_close <> hovered_close then state_changed = true
  if new_hovered_add <> hovered_add then state_changed = true
  if new_hovered_menu <> hovered_menu_btn then state_changed = true
  if new_hovered_search <> hovered_search_btn then state_changed = true
  if state_changed = true then
    hovered_tab = new_hovered_tab
    hovered_close = new_hovered_close
    hovered_add = new_hovered_add
    hovered_menu_btn = new_hovered_menu
    hovered_search_btn = new_hovered_search
    InvalidateRect(handle, @tbr, FALSE)
  end if
end sub

sub TabsHandleMouseLeave(byval handle as HWND)
  if is_dragging_tab = true then return
  dim state_changed as boolean = false
  if hovered_tab <> -1 then state_changed = true
  if hovered_close <> -1 then state_changed = true
  if hovered_add = true then state_changed = true
  if hovered_menu_btn = true then state_changed = true
  if hovered_search_btn = true then state_changed = true
  if state_changed = true then
    hovered_tab = -1
    hovered_close = -1
    hovered_add = false
    hovered_menu_btn = false
    hovered_search_btn = false
    dim tbr as RECT = win32_titlebar_rect(handle)
    InvalidateRect(handle, @tbr, FALSE)
  end if
end sub

sub TabsHandleLeftDown(byval handle as HWND, byval cursor_point as POINT)
  TabsHandleMouseMove(handle, cursor_point)
  if hovered_menu_btn = true then
    dim tbr as RECT = win32_titlebar_rect(handle)
    dim pt as POINT
    pt.x = menu_btn_rect.left
    pt.y = tbr.bottom
    ClientToScreen(handle, @pt)
    ShowAkelMainMenu(handle, pt.x, pt.y)
    TabsHandleMouseLeave(handle)
  elseif hovered_search_btn = true andalso show_tab_search = true then
    if ShouldSuppressSearchReopen() = false then
      ToggleTabSearch(handle)
    end if
  elseif hovered_close <> -1 then
    dim tc as integer = hovered_close
    dim target_fr as FRAMEDATA ptr = tabs(tc).lpFrame
    if target_fr <> NULL then
      SendMessageW(handle, AKD_FRAMEDESTROY, 0, cast(LPARAM, target_fr))
      SyncTabsWithAkelPad(handle)
    end if
  elseif hovered_tab <> -1 then
    dim target_fr as FRAMEDATA ptr = tabs(hovered_tab).lpFrame
    if hovered_tab <> active_tab andalso target_fr <> NULL then
      SendMessageW(handle, AKD_FRAMEACTIVATE, 0, cast(LPARAM, target_fr))
    end if
    active_tab = hovered_tab
    is_dragging_tab = true
    drag_tab_index = active_tab
    drag_start_x = cursor_point.x
    last_drag_x = cursor_point.x
    drag_offset_x = cursor_point.x - tabs(active_tab).rect.left
    drag_current_x = tabs(active_tab).rect.left
    drag_moved = false
    SetCapture(handle)
    dim tbr as RECT = win32_titlebar_rect(handle)
    InvalidateRect(handle, @tbr, FALSE)
  elseif hovered_add = true then
    SendMessageW(handle, WM_COMMAND, IDM_FILE_NEW, 0)
    SyncTabsWithAkelPad(handle)
  end if
end sub

sub TabsHandleLeftUp(byval handle as HWND, byval cursor_point as POINT)
  if is_dragging_tab = true then
    dim dropped_idx as integer = drag_tab_index
    dim had_moved as boolean = drag_moved
    is_dragging_tab = false
    drag_tab_index = -1
    drag_moved = false
    if GetCapture() = handle then
      ReleaseCapture()
    end if
    if had_moved = true andalso dropped_idx >= 0 andalso dropped_idx < num_tabs then
      tabs(dropped_idx).visual_x = csng(drag_current_x)
      StartTabAnimation(handle)
    elseif dropped_idx >= 0 andalso dropped_idx < num_tabs then
      EnsureTabVisible(handle, dropped_idx)
    end if
    TabsHandleMouseMove(handle, cursor_point)
    dim tbr as RECT = win32_titlebar_rect(handle)
    InvalidateRect(handle, @tbr, FALSE)
  end if
end sub

function TabsHandleRightUp(byval handle as HWND, byval cursor_point as POINT) as boolean
  dim tbr as RECT = win32_titlebar_rect(handle)
  dim btn_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @tbr)
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim start_x as integer = GetTabsStartX(dpi)
  dim clip_left as integer = start_x - win32_dpi_scale(4, dpi)
  dim strip_limit as integer = btn_rects.minimize.left - win32_dpi_scale(6, dpi)
  dim tabs_limit as integer = add_btn_rect.left - win32_dpi_scale(4, dpi)
  if tabs_limit > strip_limit then tabs_limit = strip_limit
  dim hit_tab as integer = -1
  if cursor_point.y >= tbr.top andalso cursor_point.y < tbr.bottom andalso cursor_point.x >= clip_left andalso cursor_point.x < tabs_limit then
    for i as integer = 0 to num_tabs - 1
      if PtInRect(@tabs(i).rect, cursor_point) <> 0 then
        hit_tab = i
        exit for
      end if
    next
  end if
  if hit_tab <> -1 then
    TabsCancelDrag(handle)
    dim pt as POINT = cursor_point
    ClientToScreen(handle, @pt)
    ShowTabContextMenu(handle, hit_tab, pt.x, pt.y)
    return true
  end if
  return false
end function

sub TabsHandleMouseWheel(byval handle as HWND, byval delta as integer, byval cursor_point as POINT)
  dim max_s as integer = GetMaxTabScroll(handle)
  if max_s <= 0 then return
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim step_px as integer = (delta * win32_dpi_scale(80, dpi)) \ 120
  if step_px = 0 then
    step_px = iif(delta > 0, win32_dpi_scale(40, dpi), -win32_dpi_scale(40, dpi))
  end if
  dim new_scroll as integer = tab_scroll_x + step_px
  if new_scroll < 0 then new_scroll = 0
  if new_scroll > max_s then new_scroll = max_s
  if new_scroll <> tab_scroll_x then
    tab_scroll_x = new_scroll
    UpdateLayout(handle)
    StartTabAnimation(handle)
    TabsHandleMouseMove(handle, cursor_point)
    dim tbr as RECT = win32_titlebar_rect(handle)
    InvalidateRect(handle, @tbr, FALSE)
  end if
end sub

sub TabsCancelDrag(byval handle as HWND)
  if is_dragging_tab = true then
    dim dropped_idx as integer = drag_tab_index
    dim had_moved as boolean = drag_moved
    is_dragging_tab = false
    drag_tab_index = -1
    drag_moved = false
    if had_moved = true andalso dropped_idx >= 0 andalso dropped_idx < num_tabs then
      tabs(dropped_idx).visual_x = csng(drag_current_x)
      StartTabAnimation(handle)
    end if
    dim tbr as RECT = win32_titlebar_rect(handle)
    InvalidateRect(handle, @tbr, FALSE)
  end if
end sub
#include once "common.bi"

function ColorRefToArgb(byval c as COLORREF) as ulong
  dim r as ulong = c and &hFF
  dim g as ulong = (c shr 8) and &hFF
  dim b as ulong = (c shr 16) and &hFF
  return culng(&hFF000000) or (r shl 16) or (g shl 8) or b
end function

sub FillWin11TabShape(byval graphics as any ptr, byval rc as RECT, byval radius as single, byval color_ref as COLORREF)
  if graphics = NULL orelse GdipCreatePath_ = NULL orelse GdipAddPathArc_ = NULL orelse GdipClosePathFigure_ = NULL orelse GdipCreateSolidFill_ = NULL orelse GdipFillPath_ = NULL then
    return
  end if
  dim l as single = csng(rc.left)
  dim t as single = csng(rc.top)
  dim r as single = csng(rc.right)
  dim b as single = csng(rc.bottom)
  dim rad as single = radius
  if rad * 2.0! > (b - t) then rad = (b - t) * 0.5!
  dim d as single = rad * 2.0!
  dim path as any ptr = NULL
  if GdipCreatePath_(0, @path) = 0 andalso path <> NULL then
    GdipAddPathArc_(path, l - d, b - d, d, d, 90.0!, -90.0!)
    GdipAddPathArc_(path, l, t, d, d, 180.0!, 90.0!)
    GdipAddPathArc_(path, r - d, t, d, d, 270.0!, 90.0!)
    GdipAddPathArc_(path, r, b - d, d, d, 180.0!, -90.0!)
    GdipClosePathFigure_(path)
    dim brush as any ptr = NULL
    if GdipCreateSolidFill_(ColorRefToArgb(color_ref), @brush) = 0 andalso brush <> NULL then
      GdipFillPath_(graphics, brush, path)
      GdipDeleteBrush_(brush)
    end if
    GdipDeletePath_(path)
  end if
end sub

function GetVisualTabRect(byval idx as integer) as RECT
  dim rc as RECT = tabs(idx).rect
  if is_dragging_tab = true andalso drag_moved = true andalso idx = drag_tab_index then
    dim dx as integer = drag_current_x - rc.left
    rc.left += dx
    rc.right += dx
  elseif tabs(idx).has_visual = true then
    dim vx as integer = cint(tabs(idx).visual_x)
    dim dx as integer = vx - rc.left
    rc.left += dx
    rc.right += dx
  end if
  return rc
end function

function GetVisualCloseRect(byval idx as integer) as RECT
  dim rc as RECT = tabs(idx).close_rect
  if is_dragging_tab = true andalso drag_moved = true andalso idx = drag_tab_index then
    dim dx as integer = drag_current_x - tabs(idx).rect.left
    rc.left += dx
    rc.right += dx
  elseif tabs(idx).has_visual = true then
    dim vx as integer = cint(tabs(idx).visual_x)
    dim dx as integer = vx - tabs(idx).rect.left
    rc.left += dx
    rc.right += dx
  end if
  return rc
end function

sub PaintTitleBar(byval handle as HWND)
  dim has_focus as boolean = iif(GetForegroundWindow() = handle orelse GetActiveWindow() = handle, true, false)
  dim ps as PAINTSTRUCT
  dim hdc as HDC = BeginPaint(handle, @ps)
  dim dpi as UINT = 96
  if GetDpiForWindow_ <> NULL then dpi = GetDpiForWindow_(handle)
  dim dark_title_color as COLORREF = iif(has_focus = true, RGB(0, 0, 0), RGB(20, 20, 20))
  dim title_bar_color as COLORREF = iif(is_dark_theme = true, dark_title_color, RGB(232, 232, 232))
  dim bg_color as COLORREF = iif(is_dark_theme = true, RGB(32, 32, 32), RGB(255, 255, 255))
  dim active_tab_text_color as COLORREF = iif(is_dark_theme = true, RGB(255, 255, 255), RGB(0, 0, 0))
  dim title_bar_item_color as COLORREF = iif(is_dark_theme = true, iif(has_focus = true, RGB(255, 255, 255), RGB(140, 140, 140)), iif(has_focus = true, RGB(0, 0, 0), RGB(115, 115, 115)))
  dim btn_hover_color as COLORREF = iif(is_dark_theme = true, RGB(60, 60, 60), RGB(210, 210, 210))
  dim tab_inactive_color as COLORREF = iif(is_dark_theme = true, iif(has_focus = true, RGB(16, 16, 16), RGB(26, 26, 26)), RGB(242, 242, 242))
  dim tab_hover_color as COLORREF = iif(is_dark_theme = true, iif(has_focus = true, RGB(24, 24, 24), RGB(30, 30, 30)), RGB(248, 248, 248))
  dim tab_inactive_text_color as COLORREF = iif(is_dark_theme = true, RGB(180, 180, 180), RGB(90, 90, 90))
  dim tab_close_hover_color as COLORREF = iif(is_dark_theme = true, RGB(80, 80, 80), RGB(200, 200, 200))
  dim tab_close_pen_color as COLORREF = iif(is_dark_theme = true, RGB(200, 200, 200), RGB(80, 80, 80))
  dim shadow_focused_color as COLORREF = iif(is_dark_theme = true, RGB(60, 60, 60), RGB(200, 200, 200))
  dim shadow_unfocused_color as COLORREF = iif(is_dark_theme = true, RGB(40, 40, 40), RGB(220, 220, 220))
  dim title_bar_rect as RECT = win32_titlebar_rect(handle)
  dim tbr_w as integer = title_bar_rect.right - title_bar_rect.left
  dim tbr_h as integer = title_bar_rect.bottom - title_bar_rect.top
  if tbr_w <= 0 orelse tbr_h <= 0 then
    EndPaint(handle, @ps)
    return
  end if
  dim mem_dc as HDC = CreateCompatibleDC(hdc)
  dim mem_bmp as HBITMAP = CreateCompatibleBitmap(hdc, tbr_w, tbr_h)
  dim old_bmp as HBITMAP = cast(HBITMAP, SelectObject(mem_dc, mem_bmp))
  dim title_bar_brush as HBRUSH = CreateSolidBrush(title_bar_color)
  FillRect(mem_dc, @title_bar_rect, title_bar_brush)
  dim button_icon_brush as HBRUSH = CreateSolidBrush(title_bar_item_color)
  dim button_icon_pen as HPEN = CreatePen(PS_SOLID, 1, title_bar_item_color)
  dim button_rects as CustomTitleBarButtonRects = win32_get_title_bar_button_rects(handle, @title_bar_rect)
  dim icon_dimension as integer = win32_dpi_scale(10, dpi)
  if title_bar_hovered_button = CustomTitleBarHoveredButton_Minimize then
    dim hb as HBRUSH = CreateSolidBrush(btn_hover_color)
    FillRect(mem_dc, @button_rects.minimize, hb)
    DeleteObject(hb)
  end if
  dim icon_rect1 as RECT
  icon_rect1.right = icon_dimension
  icon_rect1.bottom = 1
  win32_center_rect_in_rect(@icon_rect1, @button_rects.minimize)
  FillRect(mem_dc, @icon_rect1, button_icon_brush)
  dim is_hovered as boolean = (title_bar_hovered_button = CustomTitleBarHoveredButton_Maximize)
  if is_hovered = true then
    dim hb as HBRUSH = CreateSolidBrush(btn_hover_color)
    FillRect(mem_dc, @button_rects.maximize, hb)
    DeleteObject(hb)
  end if
  dim icon_rect2 as RECT
  icon_rect2.right = icon_dimension
  icon_rect2.bottom = icon_dimension
  win32_center_rect_in_rect(@icon_rect2, @button_rects.maximize)
  SelectObject(mem_dc, button_icon_pen)
  SelectObject(mem_dc, GetStockObject(HOLLOW_BRUSH))
  if win32_window_is_maximized(handle) then
    Rectangle(mem_dc, icon_rect2.left + WIN32_MAXIMIZED_RECTANGLE_OFFSET, icon_rect2.top - WIN32_MAXIMIZED_RECTANGLE_OFFSET, icon_rect2.right + WIN32_MAXIMIZED_RECTANGLE_OFFSET, icon_rect2.bottom - WIN32_MAXIMIZED_RECTANGLE_OFFSET)
    if is_hovered = true then
      dim hb as HBRUSH = CreateSolidBrush(btn_hover_color)
      FillRect(mem_dc, @icon_rect2, hb)
      DeleteObject(hb)
    else
      FillRect(mem_dc, @icon_rect2, title_bar_brush)
    end if
  end if
  Rectangle(mem_dc, icon_rect2.left, icon_rect2.top, icon_rect2.right, icon_rect2.bottom)
  dim custom_pen as HPEN = NULL
  if title_bar_hovered_button = CustomTitleBarHoveredButton_Close then
    dim fill_brush as HBRUSH = CreateSolidBrush(RGB(&hE8, &h11, &h23))
    FillRect(mem_dc, @button_rects.close_rect, fill_brush)
    DeleteObject(fill_brush)
    custom_pen = CreatePen(PS_SOLID, 1, RGB(&hFF, &hFF, &hFF))
    SelectObject(mem_dc, custom_pen)
  end if
  dim icon_rect3 as RECT
  icon_rect3.right = icon_dimension
  icon_rect3.bottom = icon_dimension
  win32_center_rect_in_rect(@icon_rect3, @button_rects.close_rect)
  MoveToEx(mem_dc, icon_rect3.left, icon_rect3.top, NULL)
  LineTo(mem_dc, icon_rect3.right + 1, icon_rect3.bottom + 1)
  MoveToEx(mem_dc, icon_rect3.left, icon_rect3.bottom, NULL)
  LineTo(mem_dc, icon_rect3.right + 1, icon_rect3.top - 1)
  if custom_pen <> NULL then DeleteObject(custom_pen)
  UpdateLayout(handle)
  dim menu_bg as COLORREF = iif(hovered_menu_btn = true andalso is_dragging_tab = false, btn_hover_color, title_bar_color)
  dim br_menu as HBRUSH = CreateSolidBrush(menu_bg)
  SelectObject(mem_dc, br_menu)
  SelectObject(mem_dc, GetStockObject(NULL_PEN))
  RoundRect(mem_dc, menu_btn_rect.left, menu_btn_rect.top, menu_btn_rect.right, menu_btn_rect.bottom, win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
  DeleteObject(br_menu)
  dim mx as integer = (menu_btn_rect.left + menu_btn_rect.right) \ 2
  dim my as integer = (menu_btn_rect.top + menu_btn_rect.bottom) \ 2
  dim mhw as integer = win32_dpi_scale(5, dpi)
  dim mdy as integer = win32_dpi_scale(3, dpi)
  dim pn_menu as HPEN = CreatePen(PS_SOLID, 1, title_bar_item_color)
  SelectObject(mem_dc, pn_menu)
  MoveToEx(mem_dc, mx - mhw, my - mdy, NULL)
  LineTo(mem_dc, mx + mhw + 1, my - mdy)
  MoveToEx(mem_dc, mx - mhw, my, NULL)
  LineTo(mem_dc, mx + mhw + 1, my)
  MoveToEx(mem_dc, mx - mhw, my + mdy, NULL)
  LineTo(mem_dc, mx + mhw + 1, my + mdy)
  DeleteObject(pn_menu)
  if show_tab_search = true then
    dim search_bg as COLORREF = iif((hovered_search_btn = true andalso is_dragging_tab = false) orelse IsTabSearchOpen() = true, btn_hover_color, title_bar_color)
    dim br_search as HBRUSH = CreateSolidBrush(search_bg)
    SelectObject(mem_dc, br_search)
    SelectObject(mem_dc, GetStockObject(NULL_PEN))
    RoundRect(mem_dc, search_btn_rect.left, search_btn_rect.top, search_btn_rect.right, search_btn_rect.bottom, win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
    DeleteObject(br_search)
    dim sx as integer = (search_btn_rect.left + search_btn_rect.right) \ 2
    dim sy as integer = (search_btn_rect.top + search_btn_rect.bottom) \ 2
    dim sr as integer = win32_dpi_scale(4, dpi)
    dim cx_off as integer = win32_dpi_scale(1, dpi)
    dim pn_search as HPEN = CreatePen(PS_SOLID, 1, title_bar_item_color)
    SelectObject(mem_dc, pn_search)
    SelectObject(mem_dc, GetStockObject(HOLLOW_BRUSH))
    Ellipse(mem_dc, sx - sr - cx_off, sy - sr - cx_off, sx + sr - cx_off + 1, sy + sr - cx_off + 1)
    dim hx1 as integer = sx - cx_off + win32_dpi_scale(3, dpi)
    dim hy1 as integer = sy - cx_off + win32_dpi_scale(3, dpi)
    dim hx2 as integer = sx - cx_off + win32_dpi_scale(6, dpi)
    dim hy2 as integer = sy - cx_off + win32_dpi_scale(6, dpi)
    MoveToEx(mem_dc, hx1, hy1, NULL)
    LineTo(mem_dc, hx2 + 1, hy2 + 1)
    DeleteObject(pn_search)
  end if
  dim add_rc as RECT = add_btn_rect
  if add_btn_has_visual = true then
    dim add_w as integer = add_rc.right - add_rc.left
    add_rc.left = cint(add_btn_visual_x)
    add_rc.right = add_rc.left + add_w
  end if
  dim strip_clip_right as integer = button_rects.minimize.left - win32_dpi_scale(4, dpi)
  if strip_clip_right < title_bar_rect.left then strip_clip_right = title_bar_rect.left
  dim tabs_clip_left as integer = iif(show_tab_search = true, search_btn_rect.right, menu_btn_rect.right) + win32_dpi_scale(2, dpi)
  dim tabs_clip_right as integer = add_rc.left - win32_dpi_scale(4, dpi)
  if tabs_clip_right > strip_clip_right then tabs_clip_right = strip_clip_right
  if tabs_clip_right < tabs_clip_left then tabs_clip_right = tabs_clip_left
  dim active_rc as RECT
  dim active_close_rc as RECT
  if active_tab >= 0 andalso active_tab < num_tabs then
    active_rc = GetVisualTabRect(active_tab)
    active_close_rc = GetVisualCloseRect(active_tab)
  end if
  dim tab_radius as single = csng(win32_dpi_scale(5, dpi))
  dim gdip_ok as boolean = false
  if gdip_token <> 0 andalso GdipCreateFromHDC_ <> NULL andalso GdipDeleteGraphics_ <> NULL then
    dim graphics as any ptr = NULL
    if GdipCreateFromHDC_(mem_dc, @graphics) = 0 andalso graphics <> NULL then
      gdip_ok = true
      if GdipSetSmoothingMode_ <> NULL then GdipSetSmoothingMode_(graphics, 4)
      if GdipSetClipRectI_ <> NULL then
        GdipSetClipRectI_(graphics, tabs_clip_left, title_bar_rect.top, tabs_clip_right - tabs_clip_left, title_bar_rect.bottom - title_bar_rect.top, 0)
      end if
      for i as integer = 0 to num_tabs - 1
        if i = active_tab then continue for
        dim inact_col as COLORREF = iif(i = hovered_tab andalso is_dragging_tab = false, tab_hover_color, tab_inactive_color)
        FillWin11TabShape(graphics, GetVisualTabRect(i), tab_radius, inact_col)
      next
      if active_tab >= 0 andalso active_tab < num_tabs then
        FillWin11TabShape(graphics, active_rc, tab_radius, bg_color)
      end if
      GdipDeleteGraphics_(graphics)
    end if
  end if
  dim font as HFONT = CreateFontW(win32_dpi_scale(13, dpi), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH or FF_DONTCARE, @wstr("Segoe UI"))
  dim old_font as HFONT = cast(HFONT, SelectObject(mem_dc, font))
  SetBkMode(mem_dc, TRANSPARENT)
  dim hrgn_tabs as HRGN = CreateRectRgn(tabs_clip_left, title_bar_rect.top, tabs_clip_right, title_bar_rect.bottom)
  SelectClipRgn(mem_dc, hrgn_tabs)
  for i as integer = 0 to num_tabs - 1
    if i = active_tab then continue for
    dim tab_rc as RECT = GetVisualTabRect(i)
    dim close_rc as RECT = GetVisualCloseRect(i)
    dim is_hovered_tab as boolean = (i = hovered_tab andalso is_dragging_tab = false)
    if gdip_ok = false then
      dim inact_col as COLORREF = iif(is_hovered_tab = true, tab_hover_color, tab_inactive_color)
      dim br_fb as HBRUSH = CreateSolidBrush(inact_col)
      SelectObject(mem_dc, br_fb)
      SelectObject(mem_dc, GetStockObject(NULL_PEN))
      RoundRect(mem_dc, tab_rc.left, tab_rc.top, tab_rc.right, tab_rc.bottom + win32_dpi_scale(8, dpi), win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
      DeleteObject(br_fb)
    end if
    SetTextColor(mem_dc, tab_inactive_text_color)
    dim text_rect as RECT = tab_rc
    text_rect.left += win32_dpi_scale(10, dpi)
    text_rect.right = close_rc.left
    if text_rect.right < text_rect.left then text_rect.right = text_rect.left
    dim disp_title as wstring * 136
    if tabs(i).is_modified = true then
      disp_title = "* " & tabs(i).title
    else
      disp_title = tabs(i).title
    end if
    DrawTextW(mem_dc, @disp_title, -1, @text_rect, DT_VCENTER or DT_SINGLELINE or DT_WORD_ELLIPSIS)
    if is_hovered_tab = true andalso close_rc.right > close_rc.left then
      if hovered_close = i then
        dim br as HBRUSH = CreateSolidBrush(tab_close_hover_color)
        SelectObject(mem_dc, br)
        SelectObject(mem_dc, GetStockObject(NULL_PEN))
        RoundRect(mem_dc, close_rc.left, close_rc.top, close_rc.right, close_rc.bottom, win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
        DeleteObject(br)
      end if
      dim cx as integer = (close_rc.left + close_rc.right) \ 2
      dim cy as integer = (close_rc.top + close_rc.bottom) \ 2
      dim c_sz as integer = win32_dpi_scale(3, dpi)
      dim pn as HPEN = CreatePen(PS_SOLID, 1, tab_close_pen_color)
      SelectObject(mem_dc, pn)
      MoveToEx(mem_dc, cx - c_sz, cy - c_sz, NULL)
      LineTo(mem_dc, cx + c_sz + 1, cy + c_sz + 1)
      MoveToEx(mem_dc, cx - c_sz, cy + c_sz, NULL)
      LineTo(mem_dc, cx + c_sz + 1, cy - c_sz - 1)
      DeleteObject(pn)
    end if
  next
  if active_tab >= 0 andalso active_tab < num_tabs then
    dim i as integer = active_tab
    if gdip_ok = false then
      dim br_fb as HBRUSH = CreateSolidBrush(bg_color)
      SelectObject(mem_dc, br_fb)
      SelectObject(mem_dc, GetStockObject(NULL_PEN))
      RoundRect(mem_dc, active_rc.left, active_rc.top, active_rc.right, active_rc.bottom + win32_dpi_scale(8, dpi), win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
      DeleteObject(br_fb)
    end if
    SetTextColor(mem_dc, active_tab_text_color)
    dim text_rect as RECT = active_rc
    text_rect.left += win32_dpi_scale(10, dpi)
    text_rect.right = active_close_rc.left
    if text_rect.right < text_rect.left then text_rect.right = text_rect.left
    dim disp_title as wstring * 136
    if tabs(i).is_modified = true then
      disp_title = "* " & tabs(i).title
    else
      disp_title = tabs(i).title
    end if
    DrawTextW(mem_dc, @disp_title, -1, @text_rect, DT_VCENTER or DT_SINGLELINE or DT_WORD_ELLIPSIS)
    if active_close_rc.right > active_close_rc.left then
      if hovered_close = i andalso is_dragging_tab = false then
        dim br as HBRUSH = CreateSolidBrush(tab_close_hover_color)
        SelectObject(mem_dc, br)
        SelectObject(mem_dc, GetStockObject(NULL_PEN))
        RoundRect(mem_dc, active_close_rc.left, active_close_rc.top, active_close_rc.right, active_close_rc.bottom, win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
        DeleteObject(br)
      end if
      dim cx as integer = (active_close_rc.left + active_close_rc.right) \ 2
      dim cy as integer = (active_close_rc.top + active_close_rc.bottom) \ 2
      dim c_sz as integer = win32_dpi_scale(3, dpi)
      dim pn as HPEN = CreatePen(PS_SOLID, 1, tab_close_pen_color)
      SelectObject(mem_dc, pn)
      MoveToEx(mem_dc, cx - c_sz, cy - c_sz, NULL)
      LineTo(mem_dc, cx + c_sz + 1, cy + c_sz + 1)
      MoveToEx(mem_dc, cx - c_sz, cy + c_sz, NULL)
      LineTo(mem_dc, cx + c_sz + 1, cy - c_sz - 1)
      DeleteObject(pn)
    end if
  end if
  SelectClipRgn(mem_dc, NULL)
  DeleteObject(hrgn_tabs)
  dim hrgn_add as HRGN = CreateRectRgn(title_bar_rect.left, title_bar_rect.top, strip_clip_right, title_bar_rect.bottom)
  SelectClipRgn(mem_dc, hrgn_add)
  dim add_bg as COLORREF = iif(hovered_add = true andalso is_dragging_tab = false, btn_hover_color, title_bar_color)
  dim br_add as HBRUSH = CreateSolidBrush(add_bg)
  SelectObject(mem_dc, br_add)
  SelectObject(mem_dc, GetStockObject(NULL_PEN))
  RoundRect(mem_dc, add_rc.left, add_rc.top, add_rc.right, add_rc.bottom, win32_dpi_scale(6, dpi), win32_dpi_scale(6, dpi))
  DeleteObject(br_add)
  dim ax as integer = (add_rc.left + add_rc.right) \ 2
  dim ay as integer = (add_rc.top + add_rc.bottom) \ 2
  dim asz as integer = win32_dpi_scale(4, dpi)
  dim pn_add as HPEN = CreatePen(PS_SOLID, 1, title_bar_item_color)
  SelectObject(mem_dc, pn_add)
  MoveToEx(mem_dc, ax - asz, ay, NULL)
  LineTo(mem_dc, ax + asz + 1, ay)
  MoveToEx(mem_dc, ax, ay - asz, NULL)
  LineTo(mem_dc, ax, ay + asz + 1)
  DeleteObject(pn_add)
  SelectClipRgn(mem_dc, NULL)
  DeleteObject(hrgn_add)
  SelectObject(mem_dc, old_font)
  DeleteObject(font)
  DeleteObject(button_icon_brush)
  DeleteObject(button_icon_pen)
  DeleteObject(title_bar_brush)
  dim shadow_color as COLORREF = shadow_focused_color
  if not has_focus then
    shadow_color = shadow_unfocused_color
  end if
  dim fake_top_shadow_brush as HBRUSH = CreateSolidBrush(shadow_color)
  dim fake_top_shadow_rect as RECT = win32_fake_shadow_rect(handle)
  FillRect(mem_dc, @fake_top_shadow_rect, fake_top_shadow_brush)
  DeleteObject(fake_top_shadow_brush)
  BitBlt(hdc, 0, 0, tbr_w, tbr_h, mem_dc, 0, 0, SRCCOPY)
  SelectObject(mem_dc, old_bmp)
  DeleteObject(mem_bmp)
  DeleteDC(mem_dc)
  EndPaint(handle, @ps)
end sub
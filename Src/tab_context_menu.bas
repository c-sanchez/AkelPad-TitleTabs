#include once "common.bi"

#define IDC_RENAME_LABEL 101
#define IDC_RENAME_EDIT 102
#define IDC_RENAME_OK 1
#define IDC_RENAME_CANCEL 2

type WIN32_DROPFILES
  pFiles as DWORD
  pt as POINT
  fNC as BOOL
  fWide as BOOL
end type

type RENAME_DLG_STATE
  folder_path as wstring ptr
  old_name as wstring ptr
  out_name as wstring ptr
  accepted as boolean
  closed as boolean
  hFont as HFONT
  hBgBrush as HBRUSH
  hEditBrush as HBRUSH
  hEdit as HWND
end type

dim shared rename_class_registered as boolean = false

function GetFrameFilePathPtr(byval fr as FRAMEDATA ptr) as wstring ptr
  if fr = NULL then return NULL
  if fr->wszFile[0] <> 0 then return @fr->wszFile
  if fr->ei.wszFile <> NULL andalso fr->ei.wszFile[0] <> 0 then return cast(wstring ptr, fr->ei.wszFile)
  return NULL
end function

sub SplitFilePath(byval full_path as wstring ptr, byval out_folder as wstring ptr, byval out_name as wstring ptr, byval max_chars as integer)
  if out_folder <> NULL andalso max_chars > 0 then out_folder[0] = 0
  if out_name <> NULL andalso max_chars > 0 then out_name[0] = 0
  if full_path = NULL orelse full_path[0] = 0 then return
  dim length_p as integer = lstrlenW(full_path)
  dim last_sep as integer = -1
  for i as integer = length_p - 1 to 0 step -1
    if full_path[i] = asc("\") orelse full_path[i] = asc("/") then
      last_sep = i
      exit for
    end if
  next
  if last_sep >= 0 then
    if out_name <> NULL andalso last_sep + 1 < length_p then
      lstrcpynW(out_name, @full_path[last_sep + 1], max_chars)
    end if
    if out_folder <> NULL then
      dim copy_len as integer = last_sep
      if last_sep = 2 andalso full_path[1] = asc(":") then
        copy_len = 3
      elseif last_sep = 0 then
        copy_len = 1
      end if
      if copy_len >= max_chars then copy_len = max_chars - 1
      for i as integer = 0 to copy_len - 1
        out_folder[i] = full_path[i]
      next
      out_folder[copy_len] = 0
    end if
  else
    if out_name <> NULL then
      lstrcpynW(out_name, full_path, max_chars)
    end if
  end if
end sub

sub BuildPathWithFile(byval folder_path as wstring ptr, byval file_name as wstring ptr, byval out_path as wstring ptr, byval max_chars as integer)
  if out_path = NULL orelse max_chars <= 0 then return
  out_path[0] = 0
  if folder_path = NULL orelse file_name = NULL then return
  lstrcpynW(out_path, folder_path, max_chars)
  dim flen as integer = lstrlenW(out_path)
  if flen > 0 andalso flen + 1 < max_chars then
    if out_path[flen - 1] <> asc("\") andalso out_path[flen - 1] <> asc("/") then
      out_path[flen] = asc("\")
      out_path[flen + 1] = 0
      flen += 1
    end if
  end if
  if flen < max_chars - 1 then
    lstrcpynW(@out_path[flen], file_name, max_chars - flen)
  end if
end sub

sub CopyTextToClipboard(byval handle as HWND, byval text_ptr as wstring ptr)
  if text_ptr = NULL then return
  if OpenClipboard(handle) = 0 then return
  EmptyClipboard()
  dim ch_len as integer = lstrlenW(text_ptr)
  dim bytes as SIZE_T = culng(ch_len + 1) * 2
  dim hMem as HGLOBAL = GlobalAlloc(GMEM_MOVEABLE, bytes)
  if hMem <> NULL then
    dim pMem as any ptr = GlobalLock(hMem)
    if pMem <> NULL then
      lstrcpyW(cast(wstring ptr, pMem), text_ptr)
      GlobalUnlock(hMem)
      if SetClipboardData(CF_UNICODETEXT, hMem) = NULL then
        GlobalFree(hMem)
      end if
    else
      GlobalFree(hMem)
    end if
  end if
  CloseClipboard()
end sub

sub OpenFolderInCmd(byval handle as HWND, byval folder_path as wstring ptr)
  if folder_path = NULL orelse folder_path[0] = 0 then return
  ShellExecuteW(handle, @wstr("open"), @wstr("cmd.exe"), NULL, folder_path, SW_SHOWNORMAL)
end sub

sub OpenFolderInExplorer(byval handle as HWND, byval full_path as wstring ptr, byval folder_path as wstring ptr)
  if full_path <> NULL andalso full_path[0] <> 0 then
    dim params as wstring * 540
    lstrcpyW(@params, @wstr("/select,"""))
    lstrcpynW(@params[9], full_path, 520)
    lstrcatW(@params, @wstr(""""))
    ShellExecuteW(handle, @wstr("open"), @wstr("explorer.exe"), @params, NULL, SW_SHOWNORMAL)
  elseif folder_path <> NULL andalso folder_path[0] <> 0 then
    ShellExecuteW(handle, @wstr("open"), @wstr("explorer.exe"), folder_path, NULL, SW_SHOWNORMAL)
  end if
end sub

sub CloseTabGroup(byval handle as HWND, byval tab_idx as integer, byval mode as integer)
  if tab_idx < 0 orelse tab_idx >= num_tabs then return
  dim keep_fr as FRAMEDATA ptr = tabs(tab_idx).lpFrame
  dim targets(0 to MAX_TABS - 1) as FRAMEDATA ptr
  dim target_count as integer = 0
  dim active_will_close as boolean = false
  for i as integer = 0 to num_tabs - 1
    dim should_close as boolean = false
    if mode = 1 andalso i < tab_idx then
      should_close = true
    elseif mode = 2 andalso i > tab_idx then
      should_close = true
    elseif mode = 3 andalso i <> tab_idx then
      should_close = true
    end if
    if should_close = true andalso tabs(i).lpFrame <> NULL then
      targets(target_count) = tabs(i).lpFrame
      target_count += 1
      if i = active_tab then active_will_close = true
    end if
  next
  if target_count <= 0 then return
  if active_will_close = true andalso keep_fr <> NULL then
    SendMessageW(handle, AKD_FRAMEACTIVATE, 0, cast(LPARAM, keep_fr))
  end if
  for i as integer = 0 to target_count - 1
    if SendMessageW(handle, AKD_FRAMEISVALID, 0, cast(LPARAM, targets(i))) <> 0 then
      SendMessageW(handle, AKD_FRAMEDESTROY, 0, cast(LPARAM, targets(i)))
    end if
  next
  SyncTabsWithAkelPad(handle)
end sub

sub SaveTabDocument(byval handle as HWND, byval tab_idx as integer, byval save_as as boolean)
  if tab_idx < 0 orelse tab_idx >= num_tabs then return
  dim target_fr as FRAMEDATA ptr = tabs(tab_idx).lpFrame
  if target_fr = NULL then return
  if tab_idx <> active_tab then
    SendMessageW(handle, AKD_FRAMEACTIVATE, 0, cast(LPARAM, target_fr))
  end if
  dim cmd_id as WPARAM = iif(save_as = true, IDM_FILE_SAVEAS, IDM_FILE_SAVE)
  SendMessageW(handle, WM_COMMAND, cmd_id, 0)
  SyncTabsWithAkelPad(handle)
end sub

function HasInvalidFileNameChars(byval name_ptr as wstring ptr) as boolean
  if name_ptr = NULL then return true
  dim length_n as integer = lstrlenW(name_ptr)
  if length_n <= 0 then return true
  for i as integer = 0 to length_n - 1
    dim ch as ushort = name_ptr[i]
    if ch < 32 then return true
    select case ch
      case asc("\"), asc("/"), asc(":"), asc("*"), asc("?"), asc(""""), asc("<"), asc(">"), asc("|")
        return true
    end select
  next
  if lstrcmpW(name_ptr, @wstr(".")) = 0 orelse lstrcmpW(name_ptr, @wstr("..")) = 0 then return true
  return false
end function

sub TrimWhitespace(byval buf as wstring ptr)
  if buf = NULL then return
  dim length_b as integer = lstrlenW(buf)
  dim start_i as integer = 0
  do while start_i < length_b andalso (buf[start_i] = 32 orelse buf[start_i] = 9)
    start_i += 1
  loop
  dim end_i as integer = length_b - 1
  do while end_i >= start_i andalso (buf[end_i] = 32 orelse buf[end_i] = 9)
    end_i -= 1
  loop
  dim out_i as integer = 0
  for i as integer = start_i to end_i
    buf[out_i] = buf[i]
    out_i += 1
  next
  buf[out_i] = 0
end sub

function RenameDialogWndProc stdcall(byval hwnd as HWND, byval message as UINT, byval w_param as WPARAM, byval l_param as LPARAM) as LRESULT
  dim st as RENAME_DLG_STATE ptr = cast(RENAME_DLG_STATE ptr, GetWindowLongPtrW(hwnd, GWLP_USERDATA))
  select case message
    case WM_CREATE
      dim cs as CREATESTRUCTW ptr = cast(CREATESTRUCTW ptr, l_param)
      if cs <> NULL then
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, cast(LONG_PTR, cs->lpCreateParams))
      end if
      return 0
    case WM_CTLCOLORDLG
      if st <> NULL andalso st->hBgBrush <> NULL then
        return cast(LRESULT, st->hBgBrush)
      end if
    case WM_CTLCOLORSTATIC
      if st <> NULL andalso st->hBgBrush <> NULL then
        dim hdc as HDC = cast(HDC, w_param)
        dim txt_col as COLORREF = iif(is_dark_theme = true, RGB(240, 240, 240), RGB(25, 25, 25))
        dim bg_col as COLORREF = iif(is_dark_theme = true, RGB(34, 34, 34), RGB(248, 248, 248))
        SetTextColor(hdc, txt_col)
        SetBkColor(hdc, bg_col)
        return cast(LRESULT, st->hBgBrush)
      end if
    case WM_CTLCOLOREDIT
      if st <> NULL andalso st->hEditBrush <> NULL then
        dim hdc as HDC = cast(HDC, w_param)
        dim txt_col as COLORREF = iif(is_dark_theme = true, RGB(240, 240, 240), RGB(25, 25, 25))
        dim ed_col as COLORREF = iif(is_dark_theme = true, RGB(48, 48, 48), RGB(255, 255, 255))
        SetTextColor(hdc, txt_col)
        SetBkColor(hdc, ed_col)
        return cast(LRESULT, st->hEditBrush)
      end if
    case WM_COMMAND
      dim cmd_id as WORD = LOWORD(w_param)
      if cmd_id = IDC_RENAME_OK andalso st <> NULL then
        dim buf as wstring * 260
        buf = ""
        if st->hEdit <> NULL then
          GetWindowTextW(st->hEdit, @buf, 260)
        end if
        TrimWhitespace(@buf)
        if HasInvalidFileNameChars(@buf) = true then
          MessageBoxW(hwnd, @wstr("Invalid file name."), @wstr("Rename"), MB_OK or MB_ICONWARNING)
          if st->hEdit <> NULL then SetFocus(st->hEdit)
          return 0
        end if
        if lstrcmpW(@buf, st->old_name) = 0 then
          st->accepted = false
          st->closed = true
          return 0
        end if
        dim old_full as wstring * 520
        dim new_full as wstring * 520
        BuildPathWithFile(st->folder_path, st->old_name, @old_full, 520)
        BuildPathWithFile(st->folder_path, @buf, @new_full, 520)
        if lstrcmpiW(@old_full, @new_full) <> 0 then
          if GetFileAttributesW(@new_full) <> INVALID_FILE_ATTRIBUTES then
            MessageBoxW(hwnd, @wstr("A file with that name already exists."), @wstr("Rename"), MB_OK or MB_ICONWARNING)
            if st->hEdit <> NULL then SetFocus(st->hEdit)
            return 0
          end if
        end if
        lstrcpynW(st->out_name, @buf, 260)
        st->accepted = true
        st->closed = true
        return 0
      elseif cmd_id = IDC_RENAME_CANCEL andalso st <> NULL then
        st->accepted = false
        st->closed = true
        return 0
      end if
    case WM_CLOSE
      if st <> NULL then
        st->accepted = false
        st->closed = true
      end if
      return 0
  end select
  return DefWindowProcW(hwnd, message, w_param, l_param)
end function

sub EnsureRenameClassRegistered()
  if rename_class_registered = true then return
  dim wc as WNDCLASSEXW
  wc.cbSize = sizeof(WNDCLASSEXW)
  wc.style = 0
  wc.lpfnWndProc = @RenameDialogWndProc
  wc.cbClsExtra = 0
  wc.cbWndExtra = 0
  wc.hInstance = hInstanceGlobal
  wc.hIcon = NULL
  wc.hCursor = LoadCursorW(NULL, cast(wstring ptr, IDC_ARROW))
  wc.hbrBackground = NULL
  wc.lpszMenuName = NULL
  wc.lpszClassName = @wstr("TitleTabsRenameDlg")
  wc.hIconSm = NULL
  if RegisterClassExW(@wc) <> 0 then
    rename_class_registered = true
  end if
end sub

function ShowRenameDialog(byval owner as HWND, byval folder_path as wstring ptr, byval old_name as wstring ptr, byval out_name as wstring ptr) as boolean
  EnsureRenameClassRegistered()
  if rename_class_registered = false then return false
  dim dpi as UINT = 96
  if owner <> NULL andalso GetDpiForWindow_ <> NULL then
    dpi = GetDpiForWindow_(owner)
  end if
  dim dlg_w as integer = win32_dpi_scale(420, dpi)
  dim dlg_h as integer = win32_dpi_scale(144, dpi)
  dim pos_x as integer = 100
  dim pos_y as integer = 100
  if owner <> NULL then
    dim rc_owner as RECT
    GetWindowRect(owner, @rc_owner)
    pos_x = rc_owner.left + ((rc_owner.right - rc_owner.left - dlg_w) \ 2)
    pos_y = rc_owner.top + ((rc_owner.bottom - rc_owner.top - dlg_h) \ 2)
  end if
  dim st as RENAME_DLG_STATE
  st.folder_path = folder_path
  st.old_name = old_name
  st.out_name = out_name
  st.accepted = false
  st.closed = false
  dim bg_col as COLORREF = iif(is_dark_theme = true, RGB(34, 34, 34), RGB(248, 248, 248))
  dim ed_col as COLORREF = iif(is_dark_theme = true, RGB(48, 48, 48), RGB(255, 255, 255))
  st.hBgBrush = CreateSolidBrush(bg_col)
  st.hEditBrush = CreateSolidBrush(ed_col)
  st.hFont = CreateFontW(win32_dpi_scale(14, dpi), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH or FF_DONTCARE, @wstr("Segoe UI"))
  st.hEdit = NULL
  dim hDlg as HWND = CreateWindowExW(WS_EX_DLGMODALFRAME, @wstr("TitleTabsRenameDlg"), @wstr("Rename File"), WS_POPUP or WS_CAPTION or WS_SYSMENU, pos_x, pos_y, dlg_w, dlg_h, owner, NULL, hInstanceGlobal, @st)
  if hDlg = NULL then
    if st.hFont <> NULL then DeleteObject(st.hFont)
    if st.hBgBrush <> NULL then DeleteObject(st.hBgBrush)
    if st.hEditBrush <> NULL then DeleteObject(st.hEditBrush)
    return false
  end if
  if is_dark_theme = true andalso DwmSetWindowAttribute_ <> NULL then
    dim dark_val as BOOL = TRUE
    DwmSetWindowAttribute_(hDlg, 20, @dark_val, sizeof(dark_val))
    DwmSetWindowAttribute_(hDlg, 19, @dark_val, sizeof(dark_val))
  end if
  dim rc_cl as RECT
  GetClientRect(hDlg, @rc_cl)
  dim cl_w as integer = rc_cl.right - rc_cl.left
  dim cl_h as integer = rc_cl.bottom - rc_cl.top
  dim pad as integer = win32_dpi_scale(14, dpi)
  dim hLbl as HWND = CreateWindowExW(0, @wstr("STATIC"), @wstr("New file name (with extension):"), WS_CHILD or WS_VISIBLE or SS_LEFT, pad, win32_dpi_scale(12, dpi), cl_w - (pad * 2), win32_dpi_scale(18, dpi), hDlg, cast(HMENU, IDC_RENAME_LABEL), hInstanceGlobal, NULL)
  st.hEdit = CreateWindowExW(WS_EX_CLIENTEDGE, @wstr("EDIT"), @wstr(""), WS_CHILD or WS_VISIBLE or WS_TABSTOP or ES_AUTOHSCROLL, pad, win32_dpi_scale(34, dpi), cl_w - (pad * 2), win32_dpi_scale(24, dpi), hDlg, cast(HMENU, IDC_RENAME_EDIT), hInstanceGlobal, NULL)
  dim btn_w as integer = win32_dpi_scale(82, dpi)
  dim btn_h as integer = win32_dpi_scale(26, dpi)
  dim btn_y as integer = cl_h - pad - btn_h
  dim hCancel as HWND = CreateWindowExW(0, @wstr("BUTTON"), @wstr("Cancel"), WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON, cl_w - pad - btn_w, btn_y, btn_w, btn_h, hDlg, cast(HMENU, IDC_RENAME_CANCEL), hInstanceGlobal, NULL)
  dim hOk as HWND = CreateWindowExW(0, @wstr("BUTTON"), @wstr("OK"), WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_DEFPUSHBUTTON, cl_w - pad - (btn_w * 2) - win32_dpi_scale(8, dpi), btn_y, btn_w, btn_h, hDlg, cast(HMENU, IDC_RENAME_OK), hInstanceGlobal, NULL)
  if st.hFont <> NULL then
    if hLbl <> NULL then SendMessageW(hLbl, WM_SETFONT, cast(WPARAM, st.hFont), TRUE)
    if st.hEdit <> NULL then SendMessageW(st.hEdit, WM_SETFONT, cast(WPARAM, st.hFont), TRUE)
    if hOk <> NULL then SendMessageW(hOk, WM_SETFONT, cast(WPARAM, st.hFont), TRUE)
    if hCancel <> NULL then SendMessageW(hCancel, WM_SETFONT, cast(WPARAM, st.hFont), TRUE)
  end if
  if st.hEdit <> NULL andalso old_name <> NULL then
    SetWindowTextW(st.hEdit, old_name)
  end if
  if owner <> NULL then EnableWindow(owner, FALSE)
  ShowWindow(hDlg, SW_SHOW)
  if st.hEdit <> NULL then
    SetFocus(st.hEdit)
    SendMessageW(st.hEdit, EM_SETSEL, 0, -1)
  end if
  dim msg as MSG
  do while st.closed = false andalso GetMessageW(@msg, NULL, 0, 0) > 0
    if IsDialogMessageW(hDlg, @msg) = 0 then
      TranslateMessage(@msg)
      DispatchMessageW(@msg)
    end if
  loop
  if owner <> NULL then
    EnableWindow(owner, TRUE)
    SetForegroundWindow(owner)
  end if
  DestroyWindow(hDlg)
  if st.hFont <> NULL then DeleteObject(st.hFont)
  if st.hBgBrush <> NULL then DeleteObject(st.hBgBrush)
  if st.hEditBrush <> NULL then DeleteObject(st.hEditBrush)
  return st.accepted
end function

sub OpenFileViaDropFiles(byval handle as HWND, byval file_path as wstring ptr)
  if handle = NULL orelse file_path = NULL then return
  dim path_len as integer = lstrlenW(file_path)
  if path_len <= 0 then return
  dim hdr_sz as integer = sizeof(WIN32_DROPFILES)
  dim total_bytes as SIZE_T = culng(hdr_sz) + culng(path_len + 2) * 2
  dim hDrop as HGLOBAL = GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, total_bytes)
  if hDrop = NULL then return
  dim pMem as any ptr = GlobalLock(hDrop)
  if pMem = NULL then
    GlobalFree(hDrop)
    return
  end if
  dim df as WIN32_DROPFILES ptr = cast(WIN32_DROPFILES ptr, pMem)
  df->pFiles = hdr_sz
  df->pt.x = 0
  df->pt.y = 0
  df->fNC = FALSE
  df->fWide = TRUE
  dim dst as wstring ptr = cast(wstring ptr, cast(ubyte ptr, pMem) + hdr_sz)
  lstrcpyW(dst, file_path)
  GlobalUnlock(hDrop)
  SendMessageW(handle, WM_DROPFILES, cast(WPARAM, hDrop), 0)
end sub

sub RenameTabDocument(byval handle as HWND, byval tab_idx as integer)
  if tab_idx < 0 orelse tab_idx >= num_tabs then return
  dim target_fr as FRAMEDATA ptr = tabs(tab_idx).lpFrame
  if target_fr = NULL then return
  dim full_ptr as wstring ptr = GetFrameFilePathPtr(target_fr)
  if full_ptr = NULL then return
  dim old_path as wstring * 520
  lstrcpynW(@old_path, full_ptr, 520)
  dim folder_path as wstring * 520
  dim old_name as wstring * 260
  SplitFilePath(@old_path, @folder_path, @old_name, 260)
  if folder_path[0] = 0 orelse old_name[0] = 0 then return
  dim orig_idx as integer = tab_idx
  dim new_name as wstring * 260
  new_name = ""
  if ShowRenameDialog(handle, @folder_path, @old_name, @new_name) = false then return
  dim new_path as wstring * 520
  BuildPathWithFile(@folder_path, @new_name, @new_path, 520)
  if SendMessageW(handle, AKD_FRAMEISVALID, 0, cast(LPARAM, target_fr)) = 0 then return
  if SendMessageW(handle, AKD_GETFRAMEINFO, FI_MODIFIED, cast(LPARAM, target_fr)) <> 0 then
    dim ans as integer = MessageBoxW(handle, @wstr("The document has unsaved changes. Save before renaming?"), @wstr("Rename"), MB_OKCANCEL or MB_ICONQUESTION)
    if ans <> IDOK then return
    SendMessageW(handle, AKD_FRAMEACTIVATE, 0, cast(LPARAM, target_fr))
    SendMessageW(handle, WM_COMMAND, IDM_FILE_SAVE, 0)
    if SendMessageW(handle, AKD_FRAMEISVALID, 0, cast(LPARAM, target_fr)) = 0 then return
    if SendMessageW(handle, AKD_GETFRAMEINFO, FI_MODIFIED, cast(LPARAM, target_fr)) <> 0 then return
  end if
  if MoveFileW(@old_path, @new_path) = 0 then
    MessageBoxW(handle, @wstr("Could not rename the file. It may be in use by another program."), @wstr("Rename"), MB_OK or MB_ICONERROR)
    return
  end if
  dim nMDI as integer = cast(integer, SendMessageW(handle, AKD_GETMAININFO, MI_MDI, 0))
  if nMDI <> WMD_SDI then
    SendMessageW(handle, AKD_FRAMEDESTROY, 0, cast(LPARAM, target_fr))
  end if
  OpenFileViaDropFiles(handle, @new_path)
  dim new_fr as FRAMEDATA ptr = cast(FRAMEDATA ptr, SendMessageW(handle, AKD_FRAMEFINDW, FWF_BYFILENAME, cast(LPARAM, @new_path)))
  if new_fr <> NULL andalso nMDI <> WMD_SDI then
    dim new_idx as integer = cast(integer, SendMessageW(handle, AKD_FRAMEINDEX, 0, cast(LPARAM, new_fr)))
    if new_idx >= 0 andalso orig_idx >= 0 andalso new_idx <> orig_idx then
      MoveAkelTab(handle, new_idx, orig_idx)
    end if
    SendMessageW(handle, AKD_FRAMEACTIVATE, 0, cast(LPARAM, new_fr))
  end if
  SyncTabsWithAkelPad(handle)
end sub

sub ShowTabContextMenu(byval handle as HWND, byval tab_idx as integer, byval screen_x as integer, byval screen_y as integer)
  if tab_idx < 0 orelse tab_idx >= num_tabs then return
  dim fr as FRAMEDATA ptr = tabs(tab_idx).lpFrame
  if fr = NULL then return
  dim full_ptr as wstring ptr = GetFrameFilePathPtr(fr)
  dim has_file as boolean = (full_ptr <> NULL andalso full_ptr[0] <> 0)
  dim full_path as wstring * 520
  dim folder_path as wstring * 520
  dim file_name as wstring * 260
  full_path = ""
  folder_path = ""
  file_name = ""
  if has_file = true then
    lstrcpynW(@full_path, full_ptr, 520)
    SplitFilePath(@full_path, @folder_path, @file_name, 260)
  else
    lstrcpynW(@file_name, @tabs(tab_idx).title, 260)
  end if
  dim hMenu as HMENU = CreatePopupMenu()
  if hMenu = NULL then return
  dim hCopyMenu as HMENU = CreatePopupMenu()
  if hCopyMenu = NULL then
    DestroyMenu(hMenu)
    return
  end if
  dim path_flag as UINT = iif(has_file = true andalso folder_path[0] <> 0, MF_STRING, MF_STRING or MF_GRAYED)
  dim file_flag as UINT = iif(has_file = true, MF_STRING, MF_STRING or MF_GRAYED)
  AppendMenuW(hMenu, MF_STRING, IDM_TAB_SAVE, @wstr("Save"))
  AppendMenuW(hMenu, MF_STRING, IDM_TAB_SAVEAS, @wstr("Save As..."))
  AppendMenuW(hMenu, file_flag, IDM_TAB_RENAME, @wstr("Rename..."))
  AppendMenuW(hMenu, MF_SEPARATOR, 0, NULL)
  AppendMenuW(hCopyMenu, MF_STRING, IDM_TAB_COPY_NAME, @wstr("Copy File Name"))
  AppendMenuW(hCopyMenu, path_flag, IDM_TAB_COPY_PATH, @wstr("Copy Folder Path"))
  AppendMenuW(hCopyMenu, file_flag, IDM_TAB_COPY_FULL, @wstr("Copy Full Path"))
  AppendMenuW(hMenu, MF_POPUP or MF_STRING, cast(UINT_PTR, hCopyMenu), @wstr("Copy"))
  AppendMenuW(hMenu, path_flag, IDM_TAB_OPEN_EXPLORER, @wstr("Open Folder in Explorer"))
  AppendMenuW(hMenu, path_flag, IDM_TAB_OPEN_CMD, @wstr("Open Folder in CMD"))
  AppendMenuW(hMenu, MF_SEPARATOR, 0, NULL)
  AppendMenuW(hMenu, iif(tab_idx > 0, MF_STRING, MF_STRING or MF_GRAYED), IDM_TAB_CLOSE_LEFT, @wstr("Close Tabs to the Left"))
  AppendMenuW(hMenu, iif(tab_idx < num_tabs - 1, MF_STRING, MF_STRING or MF_GRAYED), IDM_TAB_CLOSE_RIGHT, @wstr("Close Tabs to the Right"))
  AppendMenuW(hMenu, iif(num_tabs > 1, MF_STRING, MF_STRING or MF_GRAYED), IDM_TAB_CLOSE_OTHERS, @wstr("Close Others"))
  SetForegroundWindow(handle)
  dim cmd as UINT = TrackPopupMenu(hMenu, TPM_LEFTALIGN or TPM_TOPALIGN or TPM_RETURNCMD, screen_x, screen_y, 0, handle, NULL)
  DestroyMenu(hMenu)
  select case cmd
    case IDM_TAB_SAVE
      SaveTabDocument(handle, tab_idx, false)
    case IDM_TAB_SAVEAS
      SaveTabDocument(handle, tab_idx, true)
    case IDM_TAB_RENAME
      RenameTabDocument(handle, tab_idx)
    case IDM_TAB_COPY_NAME
      CopyTextToClipboard(handle, @file_name)
    case IDM_TAB_COPY_PATH
      CopyTextToClipboard(handle, @folder_path)
    case IDM_TAB_COPY_FULL
      CopyTextToClipboard(handle, @full_path)
    case IDM_TAB_OPEN_EXPLORER
      OpenFolderInExplorer(handle, @full_path, @folder_path)
    case IDM_TAB_OPEN_CMD
      OpenFolderInCmd(handle, @folder_path)
    case IDM_TAB_CLOSE_LEFT
      CloseTabGroup(handle, tab_idx, 1)
    case IDM_TAB_CLOSE_RIGHT
      CloseTabGroup(handle, tab_idx, 2)
    case IDM_TAB_CLOSE_OTHERS
      CloseTabGroup(handle, tab_idx, 3)
  end select
end sub

sub ShutdownTabContextMenu()
  if rename_class_registered = true andalso hInstanceGlobal <> NULL then
    UnregisterClassW(@wstr("TitleTabsRenameDlg"), hInstanceGlobal)
    rename_class_registered = false
  end if
end sub
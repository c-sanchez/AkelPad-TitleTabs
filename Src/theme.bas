#include once "common.bi"

function IsWindowsDarkMode() as boolean
  dim val_data as DWORD = 1
  dim val_size as DWORD = sizeof(DWORD)
  if RegGetValueW_ <> NULL then
    if RegGetValueW_(HKEY_CURRENT_USER, @wstr("Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"), @wstr("AppsUseLightTheme"), &h00000010, NULL, @val_data, @val_size) = 0 then
      return (val_data = 0)
    end if
  end if
  if ShouldAppsUseDarkMode_ <> NULL then
    return ((ShouldAppsUseDarkMode_() and 1) <> 0)
  end if
  return false
end function

sub ApplyTheme(byval handle as HWND, byval dark as boolean)
  is_dark_theme = dark
  UpdateThemeMenuChecks()
  UpdateTabSearchTheme()
  dim tbr as RECT = win32_titlebar_rect(handle)
  InvalidateRect(handle, @tbr, FALSE)
end sub
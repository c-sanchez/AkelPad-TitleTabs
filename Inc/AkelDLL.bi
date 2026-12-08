#ifndef __AKELDLL_BI__
#define __AKELDLL_BI__

#include once "windows.bi"

#ifndef MAKE_IDENTIFIER
  #define MAKE_IDENTIFIER(a, b, c, d) cast(DWORD, MAKELONG(MAKEWORD(a, b), MAKEWORD(c, d)))
#endif

const AKELDLL = MAKE_IDENTIFIER(2, 2, 0, 4)

#define PDS_NOANSI &h00000002
#define PDS_GETSUPPORT &h10000000
#define UD_NONUNLOAD_ACTIVE 1

#define WMD_SDI 0
#define WMD_MDI 1
#define WMD_PMDI 2

#define MI_WNDMDICLIENT 12
#define MI_WNDTAB 13
#define MI_MENUMAIN 21
#define MI_MDI 45
#define MI_TABOPTIONSMDI 157
#define MIS_TABOPTIONSMDI 157

#define FI_MODIFIED 15
#define FI_FRAMEID 151

#define TAB_VIEW_NONE &h00000001
#define TAB_VIEW_TOP &h00000002
#define TAB_VIEW_BOTTOM &h00000004

#define FWF_CURRENT 1
#define FWF_NEXT 2
#define FWF_PREV 3
#define FWF_BYINDEX 4
#define FWF_BYFILENAME 5
#define FWF_BYEDITWINDOW 6
#define FWF_BYEDITDOCUMENT 7
#define FWF_BYTABINDEX 8
#define FWF_TABNEXT 9
#define FWF_TABPREV 10

#define IDM_FILE_NEW 4101
#define IDM_FILE_SAVE 4105
#define IDM_FILE_SAVEAS 4106

#define AKDN_MAIN_ONSTART_PRESHOW (WM_USER + 2)
#define AKDN_MAIN_ONSTART_FINISH (WM_USER + 4)
#define AKDN_MAIN_ONFINISH (WM_USER + 6)
#define AKDN_FRAME_NOWINDOWS (WM_USER + 21)
#define AKDN_FRAME_ACTIVATE (WM_USER + 22)
#define AKDN_FRAME_DEACTIVATE (WM_USER + 23)
#define AKDN_FRAME_DESTROY (WM_USER + 24)
#define AKDN_SIZE_ONSTART (WM_USER + 51)
#define AKDN_SIZE_ONFINISH (WM_USER + 52)
#define AKDN_OPENDOCUMENT_FINISH (WM_USER + 54)
#define AKDN_SAVEDOCUMENT_FINISH (WM_USER + 56)

#define AKD_SETMAINPROC (WM_USER + 102)
#define AKD_SETMAININFO (WM_USER + 195)
#define AKD_GETMAININFO (WM_USER + 198)
#define AKD_GETFRAMEINFO (WM_USER + 199)
#define AKD_GETMODELESS (WM_USER + 251)
#define AKD_SETMODELESS (WM_USER + 252)
#define AKD_RESIZE (WM_USER + 253)
#define AKD_FRAMEACTIVATE (WM_USER + 261)
#define AKD_FRAMEDESTROY (WM_USER + 263)
#define AKD_FRAMEFINDW (WM_USER + 266)
#define AKD_FRAMEISVALID (WM_USER + 269)
#define AKD_FRAMEINDEX (WM_USER + 270)

type PLUGINVERSION
  cb as DWORD
  hMainWnd as HWND
  dwAkelDllVersion as DWORD
  dwExeMinVersion3x as DWORD
  dwExeMinVersion4x as DWORD
  pPluginName as ZString ptr
end type

type PLUGINDATA
  cb as DWORD
  pcs as any ptr
  dwSupport as DWORD
  pFunction as UBYTE ptr
  szFunction as ZString ptr
  wszFunction as WString ptr
  lParam as LPARAM
  hInstanceDLL as HINSTANCE
  lpPluginFunction as any ptr
  nUnload as long
  bInMemory as WINBOOL
  bOnStart as WINBOOL
  pAkelDir as UBYTE ptr
  szAkelDir as ZString ptr
  wszAkelDir as WString ptr
  hInstanceEXE as HINSTANCE
  hPluginsStack as any ptr
  nSaveSettings as long
  hMainWnd as HWND
end type

type WNDPROCDATA
  nextItem as WNDPROCDATA ptr
  prevItem as WNDPROCDATA ptr
  CurProc as WNDPROC
  NextProc as WNDPROC
  PrevProc as WNDPROC
end type

type NSIZE
  rcInitial as RECT
  rcCurrent as RECT
end type

type EDITINFO
  hWndEdit as HWND
  hDocEdit as any ptr
  pFile as const ubyte ptr
  szFile as const zstring ptr
  wszFile as const wstring ptr
  nCodePage as long
  bBOM as long
  nNewLine as long
  bModified as long
  bReadOnly as long
  bWordWrap as long
  bOvertypeMode as long
  hWndMaster as HWND
  hDocMaster as any ptr
  hWndClone1 as HWND
  hWndClone2 as HWND
  hWndClone3 as HWND
  hDocClone1 as any ptr
  hDocClone2 as any ptr
  hDocClone3 as any ptr
end type

type FRAMEDATA
  nextFrame as FRAMEDATA ptr
  prevFrame as FRAMEDATA ptr
  cb as DWORD
  nFrameID as INT_PTR
  hWndEditParent as HWND
  ei as EDITINFO
  szFile as zstring * 260
  wszFile as wstring * 260
end type

#endif
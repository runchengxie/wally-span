#define UNICODE
#define _UNICODE
#define COBJMACROS
#include <windows.h>
#include <initguid.h>
#include <shobjidl.h>
#include <shlobj.h>
#include <strsafe.h>

#define STOP_NAME L"Local\\WallySpan.Stop.v1"
#define CACHE L"\\Packages\\27605ArsySoftware.Wally-UnsplashWallpapers_hxfeqw8cgp3s4\\LocalState\\Unsplash\\"
static WCHAR folder[MAX_PATH];

static BOOL from_wally(PCWSTR path) {
    size_t n = wcslen(folder);
    if (!path || !n || _wcsnicmp(path, folder, n)) return FALSE;
    PCWSTR file = path + n;
    return *file && !wcspbrk(file, L"\\/:") && *file != L'.';
}

enum action { KEEP, SPAN, UNIFY };
static enum action decide(BOOL different, DESKTOP_WALLPAPER_POSITION pos) {

    if (different) return UNIFY;
    return pos == DWPOS_SPAN ? KEEP : SPAN;
}

// With per-monitor images, keep the primary monitor's image.
static int inspect(IDesktopWallpaper *wall, BOOL apply) {
    UINT count;
    DESKTOP_WALLPAPER_POSITION pos;
    WCHAR first[MAX_PATH] = {0}, primary[MAX_PATH] = {0};
    BOOL different = FALSE;
    if (FAILED(IDesktopWallpaper_GetMonitorDevicePathCount(wall, &count)) ||
        FAILED(IDesktopWallpaper_GetPosition(wall, &pos))) return 1;
    for (UINT i = 0; i < count; ++i) {
        PWSTR id = NULL, path = NULL;
        RECT r;
        if (FAILED(IDesktopWallpaper_GetMonitorDevicePathAt(wall, i, &id))) return 1;
        HRESULT hr = IDesktopWallpaper_GetMonitorRECT(wall, id, &r);
        if (hr == S_FALSE) { CoTaskMemFree(id); continue; }
        if (SUCCEEDED(hr)) hr = IDesktopWallpaper_GetWallpaper(wall, id, &path);
        CoTaskMemFree(id);
        if (hr != S_OK || !from_wally(path) || wcslen(path) >= MAX_PATH ||
            GetFileAttributesW(path) == INVALID_FILE_ATTRIBUTES) {
            CoTaskMemFree(path);
            return FAILED(hr) ? 1 : 2;
        }
        if (!first[0]) StringCchCopyW(first, MAX_PATH, path);
        if (_wcsicmp(first, path)) different = TRUE;
        if (!r.left && !r.top) StringCchCopyW(primary, MAX_PATH, path);
        CoTaskMemFree(path);
    }
    if (!primary[0]) return 2;
    enum action a = decide(different, pos);
    if (a == KEEP) return 0;
    if (!apply) return a == UNIFY ? 4 : 3;
    if (a == UNIFY && FAILED(IDesktopWallpaper_SetWallpaper(wall, NULL, primary))) return 1;
    if (FAILED(IDesktopWallpaper_SetPosition(wall, DWPOS_SPAN))) return 1;
    return inspect(wall, FALSE);
}

static int check(BOOL apply) {
    IDesktopWallpaper *wall = NULL;
    if (FAILED(CoCreateInstance(&CLSID_DesktopWallpaper, NULL, CLSCTX_ALL,
                                &IID_IDesktopWallpaper, (void **)&wall))) return 1;
    int result = inspect(wall, apply);
    IDesktopWallpaper_Release(wall);
    return result;
}

static int watch(void) {
    HANDLE stop = CreateEventW(NULL, TRUE, FALSE, STOP_NAME);
    if (!stop || GetLastError() == ERROR_ALREADY_EXISTS) return 5;
    HANDLE events[] = {stop, CreateEventW(NULL, FALSE, FALSE, NULL)};
    HKEY key;
    if (!events[1] || RegOpenKeyExW(HKEY_CURRENT_USER, L"Control Panel\\Desktop",
                                    0, KEY_NOTIFY, &key)) return 1;
    DWORD delay = 2000;
    for (;;) {
        if (RegNotifyChangeKeyValue(key, FALSE, REG_NOTIFY_CHANGE_LAST_SET,
                                    events[1], TRUE)) return 1;
        for (;;) {
            DWORD state = WaitForMultipleObjects(2, events, FALSE, delay);
            if (state == WAIT_OBJECT_0) return 0;
            if (state == WAIT_OBJECT_0 + 1) { delay = 2000; break; }
            if (state != WAIT_TIMEOUT) return 1;
            check(TRUE);
            delay = INFINITE;
        }
    }
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE prev, PWSTR cmd, int show) {
    (void)instance; (void)prev; (void)show;
    if (!wcscmp(cmd, L"--stop")) {
        HANDLE e = OpenEventW(EVENT_MODIFY_STATE, FALSE, STOP_NAME);
        return e && SetEvent(e) ? 0 : 1;
    }
    if (FAILED(SHGetFolderPathW(NULL, CSIDL_LOCAL_APPDATA, NULL, 0, folder)) ||
        FAILED(StringCchCatW(folder, MAX_PATH, CACHE))) return 1;
    if (!wcscmp(cmd, L"--self-test")) {
        WCHAR sample[MAX_PATH];
        if (FAILED(StringCchPrintfW(sample, MAX_PATH, L"%lsphoto.jpeg", folder))) return 1;
        return !(from_wally(sample) && !from_wally(L"other.jpeg") &&
                 !from_wally(folder) && !from_wally(NULL) &&
                 decide(FALSE, DWPOS_SPAN) == KEEP &&
                 decide(FALSE, DWPOS_FILL) == SPAN &&
                 decide(TRUE, DWPOS_SPAN) == UNIFY);
    }
    if (FAILED(CoInitializeEx(NULL, COINIT_MULTITHREADED))) return 1;
    int result = !*cmd ? watch() : !wcscmp(cmd, L"--check") ? check(FALSE) : 6;
    CoUninitialize();
    return result;
}

using System;
using System.Runtime.InteropServices;

public static class WebbDesktop
{
    [ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"),
     InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IDesktopWallpaper
    {
        void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string id,
                          [MarshalAs(UnmanagedType.LPWStr)] string file);
        [return: MarshalAs(UnmanagedType.LPWStr)]
        string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string id);
        [return: MarshalAs(UnmanagedType.LPWStr)]
        string GetMonitorDevicePathAt(uint index);
        uint GetMonitorDevicePathCount();
        void GetMonitorRECT();
        void SetBackgroundColor();
        void GetBackgroundColor();
        void SetPosition(int position);
        int GetPosition();
    }

    public static void Apply(string file)
    {
        const int span = 5;
        var clsid = new Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD");
        var desktop = (IDesktopWallpaper)Activator.CreateInstance(Type.GetTypeFromCLSID(clsid));
        try
        {
            desktop.SetWallpaper(null, file);
            desktop.SetPosition(span);
            if (desktop.GetPosition() != span ||
                !String.Equals(file, desktop.GetWallpaper(null), StringComparison.OrdinalIgnoreCase))
                throw new InvalidOperationException("Windows did not confirm a shared Span wallpaper");
        }
        finally { Marshal.ReleaseComObject(desktop); }
    }
}

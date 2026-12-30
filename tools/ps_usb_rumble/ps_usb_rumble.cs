// Vibration für PlayStation-Controller (DualShock 4 / DualSense) am USB-Kabel unter Windows.
// Godot 4.4 kann auf Windows nur Xbox-kompatible Controller (XInput) vibrieren lassen.
// Dieses Programm schickt die Vibrations-Berichte der Controller deshalb direkt per HID.
//
// Eingabe (stdin), eine Zeile je Befehl: "<stark 0-255> <schwach 0-255> <Dauer in ms>"
// Es beendet sich, sobald das Spiel die Leitung schliesst.
//
// Bauen (im Projektordner, mit dem C#-Compiler von Windows):
//   C:/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -optimize+ -target:winexe ^
//     -out:bin/windows/ps_usb_rumble.exe tools/ps_usb_rumble/ps_usb_rumble.cs
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;

class PsUsbRumble {
	const int GENERIC_WRITE = 0x40000000;
	const int FILE_SHARE_READ = 1;
	const int FILE_SHARE_WRITE = 2;
	const int OPEN_EXISTING = 3;
	const int DIGCF_PRESENT = 0x02;
	const int DIGCF_DEVICEINTERFACE = 0x10;
	const int INVALID_HANDLE_VALUE = -1;

	[DllImport("hid.dll")]
	static extern void HidD_GetHidGuid(out Guid guid);
	[DllImport("hid.dll", SetLastError = true)]
	static extern bool HidD_GetAttributes(IntPtr device, out HIDD_ATTRIBUTES attributes);
	[DllImport("hid.dll", SetLastError = true)]
	static extern bool HidD_GetPreparsedData(IntPtr device, out IntPtr data);
	[DllImport("hid.dll", SetLastError = true)]
	static extern bool HidD_FreePreparsedData(IntPtr data);
	[DllImport("hid.dll")]
	static extern int HidP_GetCaps(IntPtr data, out HIDP_CAPS caps);
	[DllImport("hid.dll", SetLastError = true)]
	static extern bool HidD_SetOutputReport(IntPtr device, byte[] report, int length);

	[DllImport("setupapi.dll", SetLastError = true)]
	static extern IntPtr SetupDiGetClassDevs(ref Guid guid, IntPtr enumerator, IntPtr parent, int flags);
	[DllImport("setupapi.dll", SetLastError = true)]
	static extern bool SetupDiEnumDeviceInterfaces(IntPtr set, IntPtr info, ref Guid guid, int index, ref SP_DEVICE_INTERFACE_DATA data);
	[DllImport("setupapi.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern bool SetupDiGetDeviceInterfaceDetail(IntPtr set, ref SP_DEVICE_INTERFACE_DATA data, IntPtr detail, int size, out int needed, IntPtr info);
	[DllImport("setupapi.dll", SetLastError = true)]
	static extern bool SetupDiGetDeviceInstanceId(IntPtr set, ref SP_DEVINFO_DATA info, System.Text.StringBuilder id, int size, out int needed);
	[DllImport("setupapi.dll")]
	static extern bool SetupDiDestroyDeviceInfoList(IntPtr set);

	[DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern IntPtr CreateFile(string path, int access, int share, IntPtr security, int disposition, int flags, IntPtr template);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool WriteFile(IntPtr file, byte[] data, int length, out int written, IntPtr overlapped);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool CloseHandle(IntPtr handle);
	[DllImport("cfgmgr32.dll")]
	static extern int CM_Get_Parent(out int parent, int devInst, int flags);
	[DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
	static extern int CM_Get_Device_ID(int devInst, System.Text.StringBuilder id, int size, int flags);

	[StructLayout(LayoutKind.Sequential, Pack = 4)]
	struct HIDD_ATTRIBUTES {
		public int Size;
		public ushort VendorID;
		public ushort ProductID;
		public ushort VersionNumber;
	}

	[StructLayout(LayoutKind.Sequential)]
	struct HIDP_CAPS {
		public ushort Usage;
		public ushort UsagePage;
		public ushort InputReportByteLength;
		public ushort OutputReportByteLength;
		public ushort FeatureReportByteLength;
		[MarshalAs(UnmanagedType.ByValArray, SizeConst = 17)]
		public ushort[] Reserved;
	}

	[StructLayout(LayoutKind.Sequential)]
	struct SP_DEVICE_INTERFACE_DATA {
		public int Size;
		public Guid InterfaceClassGuid;
		public int Flags;
		public IntPtr Reserved;
	}

	[StructLayout(LayoutKind.Sequential)]
	struct SP_DEVINFO_DATA {
		public int Size;
		public Guid ClassGuid;
		public int DevInst;
		public IntPtr Reserved;
	}

	class Pad {
		public IntPtr handle;
		public int outLength;
		public bool dualsense;
	}

	static readonly object padLock = new object();
	static List<Pad> pads = new List<Pad>();
	static bool debug = Environment.GetEnvironmentVariable("PS_RUMBLE_DEBUG") != null;

	static void Log(string text) {
		if (!debug)
			return;
		try {
			System.IO.File.AppendAllText(System.IO.Path.Combine(System.IO.Path.GetTempPath(), "ps_usb_rumble.log"), DateTime.Now.ToString("HH:mm:ss.fff") + " " + text + "\r\n");
		} catch {
		}
	}

	static volatile int wantStrong = 0;
	static volatile int wantWeak = 0;
	static volatile int deadline = 0; // Environment.TickCount, 0 = aus

	static bool IsSonyPad(ushort pid) {
		// DualShock 4 v1/v2, DualSense, DualSense Edge
		return pid == 0x05C4 || pid == 0x09CC || pid == 0x0CE6 || pid == 0x0DF2;
	}

	static List<Pad> FindPads() {
		var found = new List<Pad>();
		Log("search");
		Guid hidGuid;
		HidD_GetHidGuid(out hidGuid);
		IntPtr set = SetupDiGetClassDevs(ref hidGuid, IntPtr.Zero, IntPtr.Zero, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
		if (set == IntPtr.Zero || set == new IntPtr(INVALID_HANDLE_VALUE))
			return found;
		try {
			SP_DEVICE_INTERFACE_DATA data = new SP_DEVICE_INTERFACE_DATA();
			data.Size = Marshal.SizeOf(typeof(SP_DEVICE_INTERFACE_DATA));
			for (int i = 0; SetupDiEnumDeviceInterfaces(set, IntPtr.Zero, ref hidGuid, i, ref data); i++) {
				int needed;
				SetupDiGetDeviceInterfaceDetail(set, ref data, IntPtr.Zero, 0, out needed, IntPtr.Zero);
				if (needed <= 0)
					continue;
				IntPtr detail = Marshal.AllocHGlobal(needed);
				SP_DEVINFO_DATA info = new SP_DEVINFO_DATA();
				info.Size = Marshal.SizeOf(typeof(SP_DEVINFO_DATA));
				IntPtr infoPtr = Marshal.AllocHGlobal(info.Size);
				Marshal.StructureToPtr(info, infoPtr, false);
				bool usb = false;
				string path = "";
				try {
					// cbSize des Detail-Structs: 8 auf 64 Bit, 6 auf 32 Bit
					Marshal.WriteInt32(detail, IntPtr.Size == 8 ? 8 : 6);
					if (!SetupDiGetDeviceInterfaceDetail(set, ref data, detail, needed, out needed, infoPtr))
						continue;
					path = Marshal.PtrToStringUni(new IntPtr(detail.ToInt64() + 4));
					info = (SP_DEVINFO_DATA)Marshal.PtrToStructure(infoPtr, typeof(SP_DEVINFO_DATA));
					// Übergeordnetes Gerät holen: HID\... hängt an USB\... oder BTHENUM\...
					int parent;
					int cr = CM_Get_Parent(out parent, info.DevInst, 0);
					Log("devinst=" + info.DevInst + " cr=" + cr);
					if (cr == 0) {
						System.Text.StringBuilder parentId = new System.Text.StringBuilder(512);
						if (CM_Get_Device_ID(parent, parentId, parentId.Capacity, 0) == 0) {
							usb = parentId.ToString().StartsWith("USB\\", StringComparison.OrdinalIgnoreCase);
							Log("parent " + parentId.ToString());
						}
					}
				} finally {
					Marshal.FreeHGlobal(detail);
					Marshal.FreeHGlobal(infoPtr);
				}
				Log("hid " + path + " usb=" + usb);
				if (!usb || string.IsNullOrEmpty(path))
					continue;
				IntPtr h = CreateFile(path, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, IntPtr.Zero, OPEN_EXISTING, 0, IntPtr.Zero);
				if (h == IntPtr.Zero || h == new IntPtr(INVALID_HANDLE_VALUE)) {
					Log("open failed " + Marshal.GetLastWin32Error() + " " + path);
					continue;
				}
				HIDD_ATTRIBUTES attr = new HIDD_ATTRIBUTES();
				attr.Size = Marshal.SizeOf(typeof(HIDD_ATTRIBUTES));
				if (!HidD_GetAttributes(h, out attr) || attr.VendorID != 0x054C || !IsSonyPad(attr.ProductID)) {
					CloseHandle(h);
					continue;
				}
				int outLen = 0;
				int usagePage = 0, usage = 0;
				IntPtr ppd;
				if (HidD_GetPreparsedData(h, out ppd)) {
					HIDP_CAPS caps;
					if (HidP_GetCaps(ppd, out caps) == 0x00110000) { // HIDP_STATUS_SUCCESS
						outLen = caps.OutputReportByteLength;
						usagePage = caps.UsagePage;
						usage = caps.Usage;
					}
					HidD_FreePreparsedData(ppd);
				}
				Log("found " + path + " usagePage=" + usagePage + " usage=" + usage + " outLen=" + outLen);
				// Nur die Gamecontroller-Sammlung nehmen (nicht Touchpad, Mikrofon, LEDs)
				if (usagePage != 0x01 || usage != 0x05) {
					CloseHandle(h);
					continue;
				}
				bool ds = attr.ProductID == 0x0CE6 || attr.ProductID == 0x0DF2;
				int minLen = ds ? 48 : 32;
				if (outLen < minLen)
					outLen = minLen;
				Pad pad = new Pad();
				pad.handle = h;
				pad.outLength = outLen;
				pad.dualsense = ds;
				found.Add(pad);
				Log("using pid=" + attr.ProductID.ToString("x") + " ds=" + ds + " outLen=" + outLen);
			}
		} finally {
			SetupDiDestroyDeviceInfoList(set);
		}
		return found;
	}

	static bool Send(Pad p, int strong, int weak) {
		byte[] buf = new byte[p.outLength];
		if (p.dualsense) {
			buf[0] = 0x02; // Bericht: USB DualSense
			buf[1] = 0x03; // klassische Vibration an, Haptik wählen
			buf[3] = (byte)weak;   // rechter, kleiner Motor
			buf[4] = (byte)strong; // linker, grosser Motor
		} else {
			buf[0] = 0x05; // Bericht: USB DualShock 4
			buf[1] = 0x01; // nur Motoren setzen, LEDs nicht anfassen
			buf[4] = (byte)weak;
			buf[5] = (byte)strong;
		}
		int written;
		if (WriteFile(p.handle, buf, buf.Length, out written, IntPtr.Zero)) {
			Log("write ok " + buf.Length + " strong=" + strong + " weak=" + weak);
			return true;
		}
		int err = Marshal.GetLastWin32Error();
		bool ok = HidD_SetOutputReport(p.handle, buf, buf.Length);
		Log("write failed " + err + " len=" + buf.Length + " setReport=" + ok);
		return ok;
	}

	static int Clamp(int v) {
		return v < 0 ? 0 : (v > 255 ? 255 : v);
	}

	static void ReadLoop() {
		try {
			string line;
			while ((line = Console.In.ReadLine()) != null) {
				string[] parts = line.Trim().Split(' ');
				int strong, weak, ms;
				if (parts.Length >= 3 && int.TryParse(parts[0], out strong) && int.TryParse(parts[1], out weak) && int.TryParse(parts[2], out ms)) {
					wantStrong = Clamp(strong);
					wantWeak = Clamp(weak);
					deadline = ms > 0 ? unchecked(Environment.TickCount + ms) : 0;
				}
			}
		} catch {
		}
		// Spiel hat die Leitung geschlossen
		wantStrong = 0;
		wantWeak = 0;
		deadline = 0;
		Thread.Sleep(250);
		Environment.Exit(0);
	}

	static int Main() {
		Thread reader = new Thread(ReadLoop);
		reader.IsBackground = true;
		reader.Start();

		int lastStrong = -1;
		int lastWeak = -1;
		int lastRefresh = 0;
		int nextOpen = 0;
		while (true) {
			int now = Environment.TickCount;
			bool on = deadline != 0 && unchecked(now - deadline) < 0;
			int strong = on ? wantStrong : 0;
			int weak = on ? wantWeak : 0;

			lock (padLock) {
				if (pads.Count == 0) {
					if (on && unchecked(now - nextOpen) >= 0) {
						pads = FindPads();
						nextOpen = unchecked(now + 500);
					}
					lastStrong = strong;
					lastWeak = weak;
				} else {
					bool changed = strong != lastStrong || weak != lastWeak;
					bool refresh = on && unchecked(now - lastRefresh) >= 250;
					if (changed || refresh) {
						bool failed = false;
						for (int i = pads.Count - 1; i >= 0; i--) {
							if (Send(pads[i], strong, weak))
								continue;
							// Kabel abgezogen oder Controller aus: neu suchen
							CloseHandle(pads[i].handle);
							pads.RemoveAt(i);
							failed = true;
						}
						if (failed)
							nextOpen = 0;
						lastStrong = strong;
						lastWeak = weak;
						lastRefresh = now;
					}
				}
			}
			Thread.Sleep(10);
		}
	}
}

// Vibration für Xbox-Controller am USB-Kabel unter macOS.
// Apples Treiber nimmt die Vibration dort an, gibt sie aber nicht an den Controller weiter.
// Dieses Programm schickt das GIP-Vibrationspaket deshalb direkt per HID.
//
// Eingabe (stdin), eine Zeile je Befehl: "<stark 0-100> <schwach 0-100> <Dauer in ms>"
// Es beendet sich, sobald das Spiel die Leitung schliesst.
//
// Bauen (im Projektordner):
//   clang -O2 -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 -framework IOKit -framework CoreFoundation \
//     -o bin/macos/xbox_usb_rumble tools/xbox_usb_rumble/xbox_usb_rumble.c
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/hid/IOHIDManager.h>
#include <stdio.h>

static const int PRODUCTS[] = {0x02D1, 0x02DD, 0x02E3, 0x02EA, 0x0B00, 0x0B12};

static int is_wired_xbox(IOHIDDeviceRef d) {
	CFTypeRef transport = IOHIDDeviceGetProperty(d, CFSTR(kIOHIDTransportKey));
	if (!transport || CFGetTypeID(transport) != CFStringGetTypeID() || !CFEqual(transport, CFSTR("USB")))
		return 0;
	int product = 0;
	CFTypeRef num = IOHIDDeviceGetProperty(d, CFSTR(kIOHIDProductIDKey));
	if (!num || CFGetTypeID(num) != CFNumberGetTypeID())
		return 0;
	CFNumberGetValue((CFNumberRef)num, kCFNumberIntType, &product);
	for (size_t i = 0; i < sizeof(PRODUCTS) / sizeof(PRODUCTS[0]); i++)
		if (PRODUCTS[i] == product)
			return 1;
	return 0;
}

static void send_rumble(IOHIDManagerRef manager, int strong, int weak, int ms) {
	// An- und Abstecken mitbekommen
	while (CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0, true) == kCFRunLoopRunHandledSource) {
	}
	CFSetRef set = IOHIDManagerCopyDevices(manager);
	if (!set)
		return;
	CFIndex count = CFSetGetCount(set);
	const void *devices[16];
	if (count > 0 && count <= 16) {
		CFSetGetValues(set, devices);
		int on = (ms + 9) / 10; // Einheit des Controllers: 10 ms
		if (on > 255)
			on = 255;
		uint8_t packet[13] = {0x09, 0x00, 0x00, 0x09, 0x00, 0x0F, 0, 0,
				(uint8_t)strong, (uint8_t)weak, (uint8_t)on, 0x00, 0x00};
		for (CFIndex i = 0; i < count; i++) {
			IOHIDDeviceRef d = (IOHIDDeviceRef)devices[i];
			if (is_wired_xbox(d))
				IOHIDDeviceSetReport(d, kIOHIDReportTypeOutput, 1, packet, sizeof(packet));
		}
	}
	CFRelease(set);
}

static int clamp(int v, int hi) {
	return v < 0 ? 0 : (v > hi ? hi : v);
}

int main(void) {
	IOHIDManagerRef manager = IOHIDManagerCreate(kCFAllocatorDefault, kIOHIDOptionsTypeNone);
	int vendor = 0x045E;
	CFNumberRef number = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &vendor);
	const void *keys[] = {CFSTR(kIOHIDVendorIDKey)};
	const void *values[] = {number};
	CFDictionaryRef match = CFDictionaryCreate(kCFAllocatorDefault, keys, values, 1,
			&kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
	IOHIDManagerSetDeviceMatching(manager, match);
	IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetCurrent(), kCFRunLoopDefaultMode);
	IOHIDManagerOpen(manager, kIOHIDOptionsTypeNone);

	char line[64];
	while (fgets(line, sizeof(line), stdin)) {
		int strong, weak, ms;
		if (sscanf(line, "%d %d %d", &strong, &weak, &ms) == 3)
			send_rumble(manager, clamp(strong, 100), clamp(weak, 100), clamp(ms, 2550));
	}
	send_rumble(manager, 0, 0, 0);
	return 0;
}

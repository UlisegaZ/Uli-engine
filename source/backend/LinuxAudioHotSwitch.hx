package backend;

#if (linux && cpp)
@:cppFileCode('
#include <dlfcn.h>
#include <link.h>
#include <string.h>
#include <unistd.h>

#define ULI_ALC_CONNECTED 0x313

typedef void* (*PFN_alcGetCurrentContext)();
typedef void* (*PFN_alcGetContextsDevice)(void*);
typedef void* (*PFN_alcGetProcAddress)(void*, const char*);
typedef void  (*PFN_alcGetIntegerv)(void*, int, int, int*);
typedef char  (*PFN_alcReopenDeviceSOFT)(void*, const char*, const int*);
typedef char  (*PFN_alcResetDeviceSOFT)(void*, const int*);
typedef void  (*PFN_alcDevicePauseSOFT)(void*);
typedef void  (*PFN_alcDeviceResumeSOFT)(void*);

static PFN_alcGetCurrentContext sUliLinCurCtx = NULL;
static PFN_alcGetContextsDevice sUliLinCtxDev = NULL;
static PFN_alcGetProcAddress    sUliLinGetProc = NULL;
static PFN_alcGetIntegerv       sUliLinGetInt = NULL;
static PFN_alcDevicePauseSOFT   sUliLinPause = NULL;
static PFN_alcDeviceResumeSOFT  sUliLinResume = NULL;
static PFN_alcResetDeviceSOFT   sUliLinReset = NULL;
static int sUliLinAlResolved = 0;

struct UliPhdrFindCtx {
	const char* foundPath;
};

static int uliFindLimeCallback(struct dl_phdr_info* info, size_t, void* data) {
	if (!info || !info->dlpi_name || !info->dlpi_name[0]) return 0;
	const char* name = info->dlpi_name;
	size_t len = strlen(name);
	const char* target = "lime.ndll";
	size_t tlen = strlen(target);
	if (len >= tlen && strcmp(name + (len - tlen), target) == 0) {
		if (len == tlen || name[len - tlen - 1] == \'/\') {
			((UliPhdrFindCtx*)data)->foundPath = name;
			return 1;
		}
	}
	return 0;
}

static void* uliOpenLimeHandle() {
	UliPhdrFindCtx ctx = { NULL };
	dl_iterate_phdr(uliFindLimeCallback, &ctx);
	if (ctx.foundPath) {
		void* h = dlopen(ctx.foundPath, RTLD_NOLOAD | RTLD_LAZY);
		if (h) return h;
	}
	void* h = dlopen("lime.ndll", RTLD_NOLOAD | RTLD_LAZY);
	if (h) return h;
	return RTLD_DEFAULT;
}

static void uliResolveLinuxOpenAL() {
	if (sUliLinAlResolved) return;
	void* h = uliOpenLimeHandle();
	sUliLinCurCtx = (PFN_alcGetCurrentContext)dlsym(h, "alcGetCurrentContext");
	sUliLinCtxDev = (PFN_alcGetContextsDevice)dlsym(h, "alcGetContextsDevice");
	sUliLinGetProc = (PFN_alcGetProcAddress)dlsym(h, "alcGetProcAddress");
	sUliLinGetInt = (PFN_alcGetIntegerv)dlsym(h, "alcGetIntegerv");
	sUliLinPause = (PFN_alcDevicePauseSOFT)dlsym(h, "alcDevicePauseSOFT");
	sUliLinResume = (PFN_alcDeviceResumeSOFT)dlsym(h, "alcDeviceResumeSOFT");
	sUliLinReset = (PFN_alcResetDeviceSOFT)dlsym(h, "alcResetDeviceSOFT");

	if (!sUliLinCurCtx || !sUliLinCtxDev) {
		sUliLinCurCtx = (PFN_alcGetCurrentContext)dlsym(RTLD_DEFAULT, "alcGetCurrentContext");
		sUliLinCtxDev = (PFN_alcGetContextsDevice)dlsym(RTLD_DEFAULT, "alcGetContextsDevice");
		sUliLinGetProc = (PFN_alcGetProcAddress)dlsym(RTLD_DEFAULT, "alcGetProcAddress");
		sUliLinGetInt = (PFN_alcGetIntegerv)dlsym(RTLD_DEFAULT, "alcGetIntegerv");
		sUliLinPause = (PFN_alcDevicePauseSOFT)dlsym(RTLD_DEFAULT, "alcDevicePauseSOFT");
		sUliLinResume = (PFN_alcDeviceResumeSOFT)dlsym(RTLD_DEFAULT, "alcDeviceResumeSOFT");
		sUliLinReset = (PFN_alcResetDeviceSOFT)dlsym(RTLD_DEFAULT, "alcResetDeviceSOFT");
	}
	if (sUliLinCurCtx && sUliLinCtxDev && sUliLinGetInt) {
		sUliLinAlResolved = 1;
	}
}

static int uliRecoverLinuxAudioIfDisconnected() {
	uliResolveLinuxOpenAL();
	if (!sUliLinAlResolved) return 0;

	void* ctx = sUliLinCurCtx();
	if (!ctx) return 0;
	void* dev = sUliLinCtxDev(ctx);
	if (!dev) return 0;

	int connected = 1;
	sUliLinGetInt(dev, ULI_ALC_CONNECTED, 1, &connected);
	if (connected != 0) return 0;

	// Give PipeWire/PulseAudio/ALSA a moment to finish promoting the fallback output sink.
	usleep(150000);

	PFN_alcReopenDeviceSOFT fnReopen = sUliLinGetProc ? (PFN_alcReopenDeviceSOFT)sUliLinGetProc(dev, "alcReopenDeviceSOFT") : NULL;
	if (fnReopen && fnReopen(dev, NULL, NULL)) {
		return 1;
	}

	PFN_alcResetDeviceSOFT fnReset = sUliLinReset ? sUliLinReset : (sUliLinGetProc ? (PFN_alcResetDeviceSOFT)sUliLinGetProc(dev, "alcResetDeviceSOFT") : NULL);
	if (!fnReset) return 0;

	PFN_alcDevicePauseSOFT fnPause = sUliLinPause ? sUliLinPause : (sUliLinGetProc ? (PFN_alcDevicePauseSOFT)sUliLinGetProc(dev, "alcDevicePauseSOFT") : NULL);
	PFN_alcDeviceResumeSOFT fnResume = sUliLinResume ? sUliLinResume : (sUliLinGetProc ? (PFN_alcDeviceResumeSOFT)sUliLinGetProc(dev, "alcDeviceResumeSOFT") : NULL);

	if (fnPause) fnPause(dev);
	int ok = (fnReset(dev, NULL) != 0) ? 1 : 0;
	if (fnResume) fnResume(dev);
	return ok;
}
')
#end
class LinuxAudioHotSwitch
{
	static var _started:Bool = false;

	public static function start()
	{
		#if (linux && cpp)
		if (_started) return;
		_started = true;
		sys.thread.Thread.create(function()
		{
			Sys.sleep(1.5);
			while (true)
			{
				try
				{
					if (recoverIfDisconnectedNative())
						trace('[AudioHotSwitch] Linux OpenAL device disconnected -> reset/reopened on default output.');
				}
				catch (_:Dynamic) {}
				Sys.sleep(1.0);
			}
		});
		#end
	}

	#if (linux && cpp)
	@:functionCode('return uliRecoverLinuxAudioIfDisconnected() != 0;')
	static function recoverIfDisconnectedNative():Bool { return false; }
	#end
}

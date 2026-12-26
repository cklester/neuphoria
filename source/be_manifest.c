/* The manifest of a program made by neuc.

   It asks Windows (10 version 1903 and later) for UTF-8 as the program's code
   page: file names, arguments and environment variables then have every
   character, not only those of the computer's own code page.

   It also asks for version 6 of Windows' controls (buttons, tables and so on).
   Without that a program gets version 5, which knows nothing of themes: when
   the program follows dark mode, some of the text cannot be read.

   Last, it says that the program draws at the screen's own resolution. Without
   that, Windows stretches its windows on a scaled screen, and they are blurry.

   neu and neuc have the same settings in eu.manifest.

   This is a resource, written out as an object file has it, so that neuc needs
   no resource compiler. Its language is 0, neutral: the linker then drops it
   when the program brings a manifest of its own (neuc -rc-file). */

#ifdef _WIN32

#define PROGRAM_MANIFEST \
	"<assembly xmlns='urn:schemas-microsoft-com:asm.v1' manifestVersion='1.0'>" \
	"<assemblyIdentity type='win32' name='neuphoria.program' version='1.0.0.0'/>" \
	"<dependency><dependentAssembly>" \
	"<assemblyIdentity type='win32' name='Microsoft.Windows.Common-Controls' version='6.0.0.0'" \
	" processorArchitecture='*' publicKeyToken='6595b64144ccf1df' language='*'/>" \
	"</dependentAssembly></dependency>" \
	"<application><windowsSettings>" \
	"<activeCodePage xmlns='http://schemas.microsoft.com/SMI/2019/WindowsSettings'>UTF-8</activeCodePage>" \
	"<dpiAwareness xmlns='http://schemas.microsoft.com/SMI/2016/WindowsSettings'>PerMonitorV2, PerMonitor</dpiAwareness>" \
	"</windowsSettings></application></assembly>"

__asm__(
	".section .rsrc$01,\"dr\"\n"
	".balign 4\n"
	/* three levels: type 24 (a manifest), number 1 (of a program), language 0 */
	".long 0, 0, 0\n .short 0, 1\n .long 24, 0x80000018\n"
	".long 0, 0, 0\n .short 0, 1\n .long 1, 0x80000030\n"
	".long 0, 0, 0\n .short 0, 1\n .long 0, 0x48\n"
	".rva neu_manifest_text\n .long neu_manifest_end - neu_manifest_text, 0, 0\n"
	".section .rsrc$02,\"dr\"\n"
	".balign 8\n"
	"neu_manifest_text:\n"
	".ascii \"" PROGRAM_MANIFEST "\"\n"
	"neu_manifest_end:\n"
	".balign 8\n"
	".text\n"
);

/* WinMain calls this, so that the linker takes this file from the library. */
void neu_manifest()
{
}

#else

typedef int be_manifest_is_for_windows; /* a C file may not be empty */

#endif

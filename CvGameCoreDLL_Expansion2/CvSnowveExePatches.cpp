/*	-------------------------------------------------------------------------------------------------------
	CvSnowveExePatches.cpp

	Guards in the game executable for crashes that are the EXE's own and that no DLL or Lua code reaches.
	Installed once from DllMain (SnowveInstallExePatches), before any game is running.

	Occlusion query guard (CivilizationV.exe, the DirectX 9 build, Steam's final build only)
	---------------------------------------------------------------------------------------------------
	The DX9 renderer keeps 255 occlusion query slots (4 IDirect3DQuery9 per slot, used in turn by frame);
	the scene renderer that owns the bloom and ZPrime targets holds one. It begins and ends its query around
	a draw (Issue at exe+0x448984 and +0x448a83) and reads the result back (GetData at +0x447dc3), and none
	of the three checks the query for NULL. On a lost device (TestCooperativeLevel = D3DERR_DEVICENOTRESET,
	exe+0x449fc0) or a display reset (+0x44a0a2) every query is released and zeroed (+0x449210) while the
	slots stay marked in use, and the rebuild (+0x4494a0) never checks CreateQuery's result, so a slot can
	keep a NULL query. Sentry: "Native crash at CivilizationV.exe+0x448986" (the query is NULL) and
	"+0x44898b" (its vtable is NULL: a freed query), SNOWVE-15 / -JA / -JR / -JS / -JW and others, turns
	90-115, since 9.3.0.

	Each site becomes a 5-byte jmp to a stub that makes the same call when the query and its vtable are
	there and otherwise skips it: no Issue, or for GetData "not ready" (S_FALSE) with 0 pixels, so the
	EXE's loop goes on to the next older query. A skip counts in g_pBlock->lSkipped; CvGame::setGameTurn
	reports the count on each turn change (SnowveReportOcclusionQuerySkips): a breadcrumb, the
	render.occlusion_query_skipped counter on the game-over event, and once per DLL load a Sentry log. A freed query whose vtable is garbage still crashes:
	nothing can tell that pointer from a live one.

	- Patched only when every byte of all three sites matches this build (and the instructions around
	  them), all or nothing: the DX11 and Tablet EXEs, or another build, are left as they are.
	- The EXE uses ASLR, so every address is its load address plus an RVA.
	- The stubs and the counter live in a VirtualAlloc'd page that is never freed, not in the DLL: the
	  game unloads and reloads this DLL on a content switch, and the EXE must not jump into a DLL that is
	  gone. On a reload the sites already hold our jmp; the page is found from it (magic at its start).
	- Written at DLL load, in the front end: the world renderer is not drawing, so no thread is inside
	  the 12 or 17 bytes being replaced. No other code jumps into the middle of them (checked: every rel8
	  and rel32 branch in .text).
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "CvSentry.h"
#include <sstream>

// must be included after all other headers
#include "LintFree.h"

namespace
{
	const char SNOWVE_EXE_PATCH_MAGIC[8] = { 'S', 'N', 'V', 'Q', 'G', 'R', 'D', '1' };

	// The page holding the stubs. Layout fixed, so a reloaded DLL can read a page an earlier load made.
	struct SnowveExePatchBlock
	{
		char szMagic[8];
		volatile LONG lSkipped;		// calls skipped since the last SnowveTakeOcclusionQuerySkips
		LONG lReserved;
		unsigned char abStubs[256];
	};

	struct SnowveExePatchSite
	{
		const char* pszName;
		DWORD dwRva;					// first byte replaced
		unsigned int uLen;				// bytes replaced (a 5-byte jmp, then NOPs)
		const unsigned char* pOriginal;	// the bytes there in this build
		unsigned int uContextBefore;	// bytes before dwRva that must match too (not changed)
		const unsigned char* pBefore;
		unsigned int uContextAfter;		// bytes after the replaced ones that must match too (not changed)
		const unsigned char* pAfter;
	};

	// Issue(D3DISSUE_BEGIN): mov eax,[eax] / mov edx,[eax] / push 2 / push eax / mov eax,[edx+18h] / call eax
	const unsigned char s_abBegin[] = { 0x8B, 0x00, 0x8B, 0x10, 0x6A, 0x02, 0x50, 0x8B, 0x42, 0x18, 0xFF, 0xD0 };
	const unsigned char s_abBeginBefore[] = { 0xE0, 0x03, 0x8D, 0x04, 0x81 };		// and eax,3 / lea eax,[ecx+eax*4]
	const unsigned char s_abBeginAfter[] = { 0x8B, 0x47, 0x58 };					// mov eax,[edi+58h]
	// Issue(D3DISSUE_END): mov eax,[eax] / mov ecx,[eax] / mov edx,[ecx+18h] / push 1 / push eax / call edx
	const unsigned char s_abEnd[] = { 0x8B, 0x00, 0x8B, 0x08, 0x8B, 0x51, 0x18, 0x6A, 0x01, 0x50, 0xFF, 0xD2 };
	const unsigned char s_abEndBefore[] = { 0xE2, 0x03, 0x8D, 0x04, 0x90 };			// and edx,3 / lea eax,[eax+edx*4]
	const unsigned char s_abEndAfter[] = { 0x8B, 0x54, 0x24, 0x20 };				// mov edx,[esp+20h]
	// GetData(pData = &[esp+14h], 4, 0), the 0 already pushed: mov eax,[eax] / mov ecx,[eax] / push 4 /
	// lea edx,[esp+1Ch] / push edx / push eax / mov eax,[ecx+1Ch] / call eax
	const unsigned char s_abGetData[] = { 0x8B, 0x00, 0x8B, 0x08, 0x6A, 0x04, 0x8D, 0x54, 0x24, 0x1C, 0x52, 0x50,
	                                      0x8B, 0x41, 0x1C, 0xFF, 0xD0 };
	const unsigned char s_abGetDataBefore[] = { 0x6A, 0x00, 0x8D, 0x04, 0x86 };		// push 0 / lea eax,[esi+eax*4]
	const unsigned char s_abGetDataAfter[] = { 0x8B, 0x4C, 0x24, 0x14 };			// mov ecx,[esp+14h]

	const SnowveExePatchSite s_aSites[] =
	{
		{ "Issue begin", 0x448984, sizeof(s_abBegin), s_abBegin, sizeof(s_abBeginBefore), s_abBeginBefore, sizeof(s_abBeginAfter), s_abBeginAfter },
		{ "Issue end", 0x448A83, sizeof(s_abEnd), s_abEnd, sizeof(s_abEndBefore), s_abEndBefore, sizeof(s_abEndAfter), s_abEndAfter },
		{ "GetData", 0x447DC3, sizeof(s_abGetData), s_abGetData, sizeof(s_abGetDataBefore), s_abGetDataBefore, sizeof(s_abGetDataAfter), s_abGetDataAfter },
	};
	const int NUM_SITES = sizeof(s_aSites) / sizeof(s_aSites[0]);

	SnowveExePatchBlock* g_pBlock = NULL;
	std::string g_strStatus;

	void PutDword(unsigned char*& p, DWORD dw)
	{
		memcpy(p, &dw, 4);
		p += 4;
	}

	// jmp rel32 to dwTarget, written at p for a jmp that will run at address dwAt (p itself for a stub)
	void PutJmpAt(unsigned char*& p, DWORD dwAt, DWORD dwTarget)
	{
		*p++ = 0xE9;
		PutDword(p, dwTarget - (dwAt + 5));
	}

	void PutJmp(unsigned char*& p, DWORD dwTarget)
	{
		PutJmpAt(p, (DWORD)p, dwTarget);
	}

	// lock inc dword ptr [counter]
	void PutCountSkip(unsigned char*& p)
	{
		*p++ = 0xF0;
		*p++ = 0xFF;
		*p++ = 0x05;
		PutDword(p, (DWORD)&g_pBlock->lSkipped);
	}

	void PutBytes(unsigned char*& p, const unsigned char* pBytes, unsigned int uLen)
	{
		memcpy(p, pBytes, uLen);
		p += uLen;
	}

	// The stub for one site; returns its start. Both Issue stubs: offset 4 jz +13h and offset 10 jz +0Dh
	// land on "skip" at 25. The GetData stub: jz +18h and jz +12h land on "skip" at 30.
	unsigned char* WriteStub(unsigned char*& p, int iSite, DWORD dwExeBase)
	{
		const SnowveExePatchSite& kSite = s_aSites[iSite];
		const DWORD dwReturn = dwExeBase + kSite.dwRva + kSite.uLen;
		unsigned char* pStart = p;
		if(iSite == 0)
		{
			// mov eax,[eax] / test eax,eax / jz skip / mov edx,[eax] / test edx,edx / jz skip
			const unsigned char abCheck[] = { 0x8B, 0x00, 0x85, 0xC0, 0x74, 0x13, 0x8B, 0x10, 0x85, 0xD2, 0x74, 0x0D };
			// push 2 / push eax / mov eax,[edx+18h] / call eax
			const unsigned char abCall[] = { 0x6A, 0x02, 0x50, 0x8B, 0x42, 0x18, 0xFF, 0xD0 };
			PutBytes(p, abCheck, sizeof(abCheck));
			PutBytes(p, abCall, sizeof(abCall));
			PutJmp(p, dwReturn);
			PutCountSkip(p);	// skip:
			PutJmp(p, dwReturn);
		}
		else if(iSite == 1)
		{
			// mov eax,[eax] / test eax,eax / jz skip / mov ecx,[eax] / test ecx,ecx / jz skip
			const unsigned char abCheck[] = { 0x8B, 0x00, 0x85, 0xC0, 0x74, 0x13, 0x8B, 0x08, 0x85, 0xC9, 0x74, 0x0D };
			// mov edx,[ecx+18h] / push 1 / push eax / call edx
			const unsigned char abCall[] = { 0x8B, 0x51, 0x18, 0x6A, 0x01, 0x50, 0xFF, 0xD2 };
			PutBytes(p, abCheck, sizeof(abCheck));
			PutBytes(p, abCall, sizeof(abCall));
			PutJmp(p, dwReturn);
			PutCountSkip(p);	// skip:
			PutJmp(p, dwReturn);
		}
		else
		{
			// mov eax,[eax] / test eax,eax / jz skip / mov ecx,[eax] / test ecx,ecx / jz skip
			const unsigned char abCheck[] = { 0x8B, 0x00, 0x85, 0xC0, 0x74, 0x18, 0x8B, 0x08, 0x85, 0xC9, 0x74, 0x12 };
			// push 4 / lea edx,[esp+1Ch] / push edx / push eax / mov eax,[ecx+1Ch] / call eax
			const unsigned char abCall[] = { 0x6A, 0x04, 0x8D, 0x54, 0x24, 0x1C, 0x52, 0x50, 0x8B, 0x41, 0x1C, 0xFF, 0xD0 };
			// skip: add esp,4 (the pushed 0 the call would have popped) / mov dword ptr [esp+14h],0 (no pixels,
			// where GetData writes) / mov eax,1 (S_FALSE: not ready, so the loop tries the next older query)
			const unsigned char abSkip[] = { 0x83, 0xC4, 0x04, 0xC7, 0x44, 0x24, 0x14, 0x00, 0x00, 0x00, 0x00,
			                                 0xB8, 0x01, 0x00, 0x00, 0x00 };
			PutBytes(p, abCheck, sizeof(abCheck));
			PutBytes(p, abCall, sizeof(abCall));
			PutJmp(p, dwReturn);
			PutBytes(p, abSkip, sizeof(abSkip));	// skip:
			PutCountSkip(p);
			PutJmp(p, dwReturn);
		}
		return pStart;
	}

	bool BytesMatch(const unsigned char* pAt, const unsigned char* pExpected, unsigned int uLen)
	{
		return memcmp(pAt, pExpected, uLen) == 0;
	}

	// The page an earlier load of this DLL made, from the jmp it left at the first site, or NULL
	SnowveExePatchBlock* FindExistingBlock(const unsigned char* pSite)
	{
		if(pSite[0] != 0xE9)
		{
			return NULL;
		}
		DWORD dwRel = 0;
		memcpy(&dwRel, pSite + 1, 4);
		const DWORD dwTarget = (DWORD)(pSite + 5) + dwRel;
		SnowveExePatchBlock* pBlock = (SnowveExePatchBlock*)(dwTarget & ~(DWORD)0xFFF);
		MEMORY_BASIC_INFORMATION kInfo;
		if(VirtualQuery(pBlock, &kInfo, sizeof(kInfo)) == 0 || kInfo.State != MEM_COMMIT)
		{
			return NULL;
		}
		return memcmp(pBlock->szMagic, SNOWVE_EXE_PATCH_MAGIC, sizeof(SNOWVE_EXE_PATCH_MAGIC)) == 0 ? pBlock : NULL;
	}

	void InstallOcclusionQueryGuard()
	{
		char szExe[MAX_PATH] = { 0 };
		GetModuleFileNameA(NULL, szExe, MAX_PATH);
		const char* pszExeName = strrchr(szExe, '\\');
		pszExeName = pszExeName ? pszExeName + 1 : szExe;

		HMODULE hExe = GetModuleHandleA(NULL);
		const unsigned char* pBase = (const unsigned char*)hExe;
		const IMAGE_DOS_HEADER* pDos = (const IMAGE_DOS_HEADER*)pBase;
		if(pDos == NULL || pDos->e_magic != IMAGE_DOS_SIGNATURE)
		{
			g_strStatus = "occlusion query guard: off (no exe image)";
			return;
		}
		const IMAGE_NT_HEADERS* pNt = (const IMAGE_NT_HEADERS*)(pBase + pDos->e_lfanew);
		const DWORD dwImageSize = pNt->OptionalHeader.SizeOfImage;

		// Already patched by an earlier load of this DLL in this process?
		const unsigned char* pFirst = pBase + s_aSites[0].dwRva;
		if(s_aSites[0].dwRva + s_aSites[0].uLen < dwImageSize)
		{
			SnowveExePatchBlock* pExisting = FindExistingBlock(pFirst);
			if(pExisting != NULL)
			{
				g_pBlock = pExisting;
				g_strStatus = "occlusion query guard: on (installed by an earlier load)";
				return;
			}
		}

		// Every byte of every site, all or nothing
		for(int iSite = 0; iSite < NUM_SITES; iSite++)
		{
			const SnowveExePatchSite& kSite = s_aSites[iSite];
			if(kSite.dwRva < kSite.uContextBefore || kSite.dwRva + kSite.uLen + kSite.uContextAfter > dwImageSize)
			{
				g_strStatus = std::string("occlusion query guard: off (not this build: ") + pszExeName + ")";
				return;
			}
			const unsigned char* pAt = pBase + kSite.dwRva;
			if(!BytesMatch(pAt - kSite.uContextBefore, kSite.pBefore, kSite.uContextBefore) ||
			   !BytesMatch(pAt, kSite.pOriginal, kSite.uLen) ||
			   !BytesMatch(pAt + kSite.uLen, kSite.pAfter, kSite.uContextAfter))
			{
				g_strStatus = std::string("occlusion query guard: off (not this build: ") + pszExeName + ", " + kSite.pszName + ")";
				return;
			}
		}

		g_pBlock = (SnowveExePatchBlock*)VirtualAlloc(NULL, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
		if(g_pBlock == NULL)
		{
			g_strStatus = "occlusion query guard: off (VirtualAlloc failed)";
			return;
		}
		memcpy(g_pBlock->szMagic, SNOWVE_EXE_PATCH_MAGIC, sizeof(SNOWVE_EXE_PATCH_MAGIC));
		g_pBlock->lSkipped = 0;
		g_pBlock->lReserved = 0;

		const DWORD dwExeBase = (DWORD)pBase;
		unsigned char* aStubs[NUM_SITES];
		unsigned char* p = g_pBlock->abStubs;
		for(int iSite = 0; iSite < NUM_SITES; iSite++)
		{
			aStubs[iSite] = WriteStub(p, iSite, dwExeBase);
		}
		FlushInstructionCache(GetCurrentProcess(), g_pBlock, 4096);

		int iPatched = 0;
		for(int iSite = 0; iSite < NUM_SITES; iSite++)
		{
			const SnowveExePatchSite& kSite = s_aSites[iSite];
			unsigned char* pAt = (unsigned char*)pBase + kSite.dwRva;
			DWORD dwOldProtect = 0;
			if(!VirtualProtect(pAt, kSite.uLen, PAGE_EXECUTE_READWRITE, &dwOldProtect))
			{
				continue;
			}
			unsigned char abNew[32];
			unsigned char* q = abNew;
			PutJmpAt(q, (DWORD)pAt, (DWORD)aStubs[iSite]);
			while((unsigned int)(q - abNew) < kSite.uLen)
			{
				*q++ = 0x90;
			}
			memcpy(pAt, abNew, kSite.uLen);
			DWORD dwIgnored = 0;
			VirtualProtect(pAt, kSite.uLen, dwOldProtect, &dwIgnored);
			FlushInstructionCache(GetCurrentProcess(), pAt, kSite.uLen);
			iPatched++;
		}

		std::ostringstream oss;
		oss << "occlusion query guard: on (" << iPatched << " of " << NUM_SITES << " sites, " << pszExeName << ")";
		g_strStatus = oss.str();
	}
}

/// Called from DllMain(DLL_PROCESS_ATTACH), after CvSentry::Init.
void SnowveInstallExePatches()
{
	InstallOcclusionQueryGuard();
	CvSentry::AddBreadcrumb("exe.patch", g_strStatus.c_str());
}

/// What SnowveInstallExePatches did, for xml.log.
const char* SnowveExePatchStatus()
{
	return g_strStatus.c_str();
}

/// Called from CvGame::setGameTurn (game core thread). Reports the calls the occlusion query guard skipped
/// since the last turn change; the stubs count them on the render thread, hence the interlocked take.
void SnowveReportOcclusionQuerySkips(int iTurn)
{
	const long lSkipped = g_pBlock != NULL ? InterlockedExchange(&g_pBlock->lSkipped, 0) : 0;
	if(lSkipped <= 0)
	{
		return;
	}

	std::ostringstream oss;
	oss << "occlusion query guard skipped " << lSkipped << " call(s) with no query, before turn " << iTurn;
	CvSentry::AddBreadcrumb("render", oss.str().c_str());
	// A query left NULL is skipped every frame, so the counter stops at 1000 a turn; the breadcrumb has the count
	for(long l = 0; l < lSkipped && l < 1000; l++)
	{
		CvSentry::IncrementCounter("render.occlusion_query_skipped");
	}
	static bool s_bLogSent = false;
	if(!s_bLogSent)
	{
		s_bLogSent = true;
		CvSentry::CaptureLog("warning", oss.str().c_str());
	}
}

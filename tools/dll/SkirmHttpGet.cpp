// See SkirmHttpGet.h. Visual Studio 2008 (C++03), WinINet like the snapshot upload.
#include "CvGameCoreDLLPCH.h"
#include "SkirmHttpGet.h"

#include <windows.h>
#include <wininet.h>
#include <stdio.h>
#include <map>

#pragma comment(lib, "wininet.lib")

namespace
{
const DWORD SKIRM_HTTP_TIMEOUT_MS = 20000;
const size_t SKIRM_HTTP_MAX_BYTES = 32 * 1024 * 1024;

enum SkirmHttpState
{
	SKIRM_HTTP_PENDING,
	SKIRM_HTTP_DONE,
	SKIRM_HTTP_FAILED
};

struct SkirmHttpSlot
{
	SkirmHttpSlot() : iRequestId(0), eState(SKIRM_HTTP_PENDING) {}

	int iRequestId;
	SkirmHttpState eState;
	std::string strPayload; // response body when done, error message when failed
};

struct SkirmHttpJob
{
	std::string strUrl;
	int iRequestId;
	HMODULE hModule;
};

class SkirmHttpLock
{
public:
	SkirmHttpLock() { InitializeCriticalSection(&m_kSection); }
	~SkirmHttpLock() { DeleteCriticalSection(&m_kSection); }
	void Enter() { EnterCriticalSection(&m_kSection); }
	void Leave() { LeaveCriticalSection(&m_kSection); }

private:
	CRITICAL_SECTION m_kSection;
};

class SkirmHttpScopedLock
{
public:
	explicit SkirmHttpScopedLock(SkirmHttpLock& kLock) : m_kLock(kLock) { m_kLock.Enter(); }
	~SkirmHttpScopedLock() { m_kLock.Leave(); }

private:
	SkirmHttpLock& m_kLock;
};

// Guards s_kSlots and s_iLastRequestId, shared by the Lua thread and the download threads.
SkirmHttpLock s_kLock;
std::map<std::string, SkirmHttpSlot> s_kSlots;
int s_iLastRequestId = 0;

void SetError(std::string& strOut, const char* szWhat, DWORD dwCode)
{
	char szBuffer[128];
	sprintf_s(szBuffer, "%s (%lu).", szWhat, dwCode);
	strOut = szBuffer;
}

// Downloads strUrl into strOut, which must be empty. On failure strOut holds the error message.
bool Download(const std::string& strUrl, std::string& strOut)
{
	HINTERNET hInternet = InternetOpenA("MalrosSkirmRatings/1.0", INTERNET_OPEN_TYPE_PRECONFIG, NULL, NULL, 0);
	if(hInternet == NULL)
	{
		SetError(strOut, "InternetOpen failed", GetLastError());
		return false;
	}

	DWORD dwTimeout = SKIRM_HTTP_TIMEOUT_MS;
	InternetSetOptionA(hInternet, INTERNET_OPTION_CONNECT_TIMEOUT, &dwTimeout, sizeof(dwTimeout));
	InternetSetOptionA(hInternet, INTERNET_OPTION_SEND_TIMEOUT, &dwTimeout, sizeof(dwTimeout));
	InternetSetOptionA(hInternet, INTERNET_OPTION_RECEIVE_TIMEOUT, &dwTimeout, sizeof(dwTimeout));

	const DWORD dwFlags = INTERNET_FLAG_RELOAD | INTERNET_FLAG_NO_CACHE_WRITE | INTERNET_FLAG_NO_COOKIES | INTERNET_FLAG_NO_UI;
	HINTERNET hRequest = InternetOpenUrlA(hInternet, strUrl.c_str(), "Accept: application/json\r\n", (DWORD)-1, dwFlags, 0);
	if(hRequest == NULL)
	{
		SetError(strOut, "Connection failed", GetLastError());
		InternetCloseHandle(hInternet);
		return false;
	}

	bool bOk = true;
	DWORD dwStatus = 0;
	DWORD dwSize = sizeof(dwStatus);
	if(!HttpQueryInfoA(hRequest, HTTP_QUERY_STATUS_CODE | HTTP_QUERY_FLAG_NUMBER, &dwStatus, &dwSize, NULL))
	{
		SetError(strOut, "No HTTP status", GetLastError());
		bOk = false;
	}
	else if(dwStatus != 200)
	{
		SetError(strOut, "HTTP status", dwStatus);
		bOk = false;
	}

	char aBuffer[16384];
	while(bOk)
	{
		DWORD dwRead = 0;
		if(!InternetReadFile(hRequest, aBuffer, sizeof(aBuffer), &dwRead))
		{
			SetError(strOut, "Download interrupted", GetLastError());
			bOk = false;
		}
		else if(dwRead == 0)
		{
			break;
		}
		else if(strOut.size() + dwRead > SKIRM_HTTP_MAX_BYTES)
		{
			SetError(strOut, "Response too large, bytes", (DWORD)(strOut.size() + dwRead));
			bOk = false;
		}
		else
		{
			strOut.append(aBuffer, dwRead);
		}
	}

	InternetCloseHandle(hRequest);
	InternetCloseHandle(hInternet);
	return bOk;
}

DWORD WINAPI DownloadThread(LPVOID pParam)
{
	SkirmHttpJob* pJob = static_cast<SkirmHttpJob*>(pParam);
	std::string strPayload;
	const bool bOk = Download(pJob->strUrl, strPayload);
	{
		SkirmHttpScopedLock kLock(s_kLock);
		std::map<std::string, SkirmHttpSlot>::iterator it = s_kSlots.find(pJob->strUrl);
		if(it != s_kSlots.end() && it->second.iRequestId == pJob->iRequestId)
		{
			it->second.eState = bOk ? SKIRM_HTTP_DONE : SKIRM_HTTP_FAILED;
			it->second.strPayload.swap(strPayload);
		}
	}

	HMODULE hModule = pJob->hModule;
	delete pJob;
	// Drops the reference taken in Start: the game can unload or swap the DLL (Modding.ActivateDLC)
	// while the download runs, and this thread must not return into unloaded code.
	FreeLibraryAndExitThread(hModule, 0);
	return 0;
}
}

int SkirmHttpGet::Start(const std::string& strUrl)
{
	if(strUrl.compare(0, 8, "https://") != 0)
		return 0;

	SkirmHttpScopedLock kLock(s_kLock);
	SkirmHttpSlot& kSlot = s_kSlots[strUrl];
	if(kSlot.iRequestId != 0 && kSlot.eState == SKIRM_HTTP_PENDING)
		return kSlot.iRequestId;

	HMODULE hModule = NULL;
	if(!GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast<LPCSTR>(&DownloadThread), &hModule))
		return 0;

	SkirmHttpJob* pJob = new SkirmHttpJob;
	pJob->strUrl = strUrl;
	pJob->iRequestId = ++s_iLastRequestId;
	pJob->hModule = hModule;

	kSlot.iRequestId = pJob->iRequestId;
	kSlot.eState = SKIRM_HTTP_PENDING;
	kSlot.strPayload.clear();

	HANDLE hThread = CreateThread(NULL, 0, DownloadThread, pJob, 0, NULL);
	if(hThread == NULL)
	{
		kSlot.eState = SKIRM_HTTP_FAILED;
		SetError(kSlot.strPayload, "Could not start the download thread", GetLastError());
		delete pJob;
		FreeLibrary(hModule);
		return 0;
	}
	CloseHandle(hThread);
	return kSlot.iRequestId;
}

const char* SkirmHttpGet::GetResult(const std::string& strUrl, std::string& strPayload, int& iRequestId)
{
	SkirmHttpScopedLock kLock(s_kLock);
	std::map<std::string, SkirmHttpSlot>::const_iterator it = s_kSlots.find(strUrl);
	if(it == s_kSlots.end() || it->second.iRequestId == 0)
	{
		strPayload.clear();
		iRequestId = 0;
		return "none";
	}

	strPayload = it->second.strPayload;
	iRequestId = it->second.iRequestId;
	switch(it->second.eState)
	{
	case SKIRM_HTTP_DONE:
		return "done";
	case SKIRM_HTTP_FAILED:
		return "failed";
	default:
		return "pending";
	}
}

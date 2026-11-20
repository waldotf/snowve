/*	-------------------------------------------------------------------------------------------------------
	CvSentry.h

	Crash and multiplayer-resync reporting to Sentry (https://sentry.io), talking directly to Sentry's
	HTTP ingest API rather than linking sentry-native. See docs/sentry-monitoring.md for why, and for the
	one-time setup (DSN, PDB symbol upload).

	Guarded entirely by SNOWVE_SENTRY_MONITORING (see _Defines.h). When that flag is off, every function
	here compiles to nothing and callers pay zero cost.
	------------------------------------------------------------------------------------------------------- */
#pragma once
#ifndef CVSENTRY_H
#define CVSENTRY_H

#include "_Defines.h"
#include <string>

#ifdef SNOWVE_SENTRY_MONITORING

namespace CvSentry
{
	// Call once, from DllMain(DLL_PROCESS_ATTACH). Installs the crash handler and kicks off a background
	// upload of any crash report left on disk by a previous run that crashed before it could phone home.
	void Init();

	// Call once, from DllMain(DLL_PROCESS_DETACH). Uninstalls the crash handler.
	void Shutdown();

	// Cheap, local-only, thread-safe. Appends to an in-memory ring buffer (last ~40 entries) that gets
	// attached to the next CaptureMessage() and to any crash report. Does NOT touch the network -- safe
	// to call every turn from calculateSyncChecksum().
	void AddBreadcrumb(const char* pszCategory, const char* pszMessage);

	// Sends a message event to Sentry on a short-lived background thread (fire and forget; never blocks
	// the caller and never throws). Attaches the current breadcrumb ring buffer and the given tags.
	// pszLevel is one of "debug" | "info" | "warning" | "error" | "fatal".
	// pTags may be NULL. When present it is a NULL-terminated array of alternating key, value C strings,
	// e.g. { "turn", "142", "player", "3", NULL }.
	// pszExtraJson may be NULL. When present it must be a complete, valid JSON object (e.g. "{...}") and
	// is embedded verbatim as the event's "extra" field -- for structured payloads too large or too
	// high-cardinality to sensibly express as tags (e.g. a full per-turn dataset dump). The caller is
	// responsible for producing valid JSON; use JsonEscape() below for any string field inside it.
	void CaptureMessage(const char* pszLevel, const char* pszMessage, const char* const* pTags = NULL,
	                     const char* pszExtraJson = NULL);

	// Escapes a string for safe embedding inside a JSON string literal (quotes, backslashes, control
	// chars). Exposed so callers building their own pszExtraJson blobs (see CaptureMessage above) don't
	// have to reimplement this.
	std::string JsonEscape(const std::string& s);

	// Local tallies for things too frequent to be worth an event each (Sync* was ~1600/day per source).
	// Totals ship once, on the game-over event.
	void IncrementCounter(const char* pszName);

	// Tallies as a JSON object for an event's extra, e.g. {"SyncUnits":412,...}.
	std::string CountersJson();

	// Call at game start so totals are per-game, not per-process.
	void ResetCounters();

	// Identifies the game an event belongs to. Pass CvPreGame::syncRandomSeed(): it is synced across
	// clients and survives save/reload, so every client in one game agrees on it. Every event also
	// carries a `session` tag generated once per DLL load, so "same game_id, different session" reads
	// as a reload or a player takeover rather than a duplicate report.
	void SetGameId(unsigned int uiSeed);

	// The current turn and this client's player slot, put on crash reports only (message events pass
	// their own turn tag). Call when the turn changes and when a game starts or loads.
	void SetGameContext(int iTurn, int iLocalPlayer);

	// Call at the end of CvGame::Read. Counts games loaded in this process (an MP resync is a full
	// reload) and records a memory sample with a breadcrumb. Turn changes record one too, via
	// SetGameContext; crash reports and events carry the current figures as vm_* tags and crash reports
	// the recent samples as extra.memory_history.
	void NoteGameLoaded();

	// Call at the start and end of CvGame::update (game core thread). Times the gap between updates and
	// each update's length: per-turn maxima go into the memory history, a gap or update of 1 s or more
	// leaves a "timing" breadcrumb, and events carry ms_since_core_update.
	void NoteCoreUpdateBegin();
	void NoteCoreUpdateEnd();

	// Sets the Sentry release from the SNOWVE_VERSION XML define. Until this is called, or if the
	// value is empty, events fall back to CIV5_XP2_DLL_VERSION; the version_source tag says which.
	void SetModVersion(const char* pszVersion);

	// CaptureMessage plus an envelope attachment. Use for anything large: Sentry trims oversized "extra"
	// during normalization and rejects events past its size limit, while attachments are stored as-is.
	// Keep a small summary in pszExtraJson so the event still reads in the UI.
	void CaptureMessageWithAttachment(const char* pszLevel, const char* pszMessage, const char* const* pTags,
	                                   const char* pszExtraJson, const char* pszAttachmentFilename,
	                                   const char* pszAttachmentContentType, const std::string& attachmentBody);

	// Sends a Sentry Logs entry (a `log` envelope item) instead of an error event: for telemetry, which
	// must not use up the error quota that crash reports need. Logs have their own quota; they show
	// under Explore > Logs, not Issues. Fire and forget, like CaptureMessage. pszLevel takes the same
	// names as CaptureMessage ("warning" is sent as Logs' "warn"). pAttributes is NULL or a
	// NULL-terminated key, value array like CaptureMessage's tags; session, game_id, release and the
	// other identity fields are added. pszExtraJson, if given, goes in as the string attribute "extra".
	// Also leaves a breadcrumb, so the next crash report shows it.
	void CaptureLog(const char* pszLevel, const char* pszBody, const char* const* pAttributes = NULL,
	                const char* pszExtraJson = NULL);

}	// namespace CvSentry

#else	// !SNOWVE_SENTRY_MONITORING

namespace CvSentry
{
	inline void Init() {}
	inline void Shutdown() {}
	inline void AddBreadcrumb(const char*, const char*) {}
	inline void CaptureMessage(const char*, const char*, const char* const* = NULL, const char* = NULL) {}
	inline void CaptureMessageWithAttachment(const char*, const char*, const char* const*, const char*,
	                                          const char*, const char*, const std::string&) {}
	inline void CaptureLog(const char*, const char*, const char* const* = NULL, const char* = NULL) {}
	inline std::string JsonEscape(const std::string& s) { return s; }
	inline void IncrementCounter(const char*) {}
	inline std::string CountersJson() { return "{}"; }
	inline void ResetCounters() {}
	inline void SetGameId(unsigned int) {}
	inline void SetGameContext(int, int) {}
	inline void NoteGameLoaded() {}
	inline void NoteCoreUpdateBegin() {}
	inline void NoteCoreUpdateEnd() {}
	inline void SetModVersion(const char*) {}
}

#endif	// SNOWVE_SENTRY_MONITORING

#endif	// CVSENTRY_H

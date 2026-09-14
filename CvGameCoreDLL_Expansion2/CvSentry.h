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

	// Same as CaptureMessage, but ships `attachmentBody` alongside the event as a Sentry envelope
	// attachment. Use this instead of a large pszExtraJson: Sentry trims oversized fields while
	// normalizing an event, so a big structured blob in "extra" can arrive silently clipped (or push
	// the event past the ingest size limit and be rejected outright), whereas attachment items are
	// stored byte-for-byte. Keep a small summary in pszExtraJson so the event still reads at a glance
	// in the Sentry UI, and put the bulk here.
	void CaptureMessageWithAttachment(const char* pszLevel, const char* pszMessage, const char* const* pTags,
	                                   const char* pszExtraJson, const char* pszAttachmentFilename,
	                                   const char* pszAttachmentContentType, const std::string& attachmentBody);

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
	inline std::string JsonEscape(const std::string& s) { return s; }
}

#endif	// SNOWVE_SENTRY_MONITORING

#endif	// CVSENTRY_H

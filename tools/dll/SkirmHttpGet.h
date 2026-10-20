#pragma once
// Background HTTP GET for the Lua UI: the lobby ratings (UI/StagingRoom/SkirmEloRatings.lua) download the
// match archive with it. Each URL has one slot, so different Lua contexts can share one download:
// the main menu starts it, the staging room reads the result.
//
// Lua (registered in CvLuaGame, see SkirmHttpGet_CvLuaGame.txt):
//   Game.StartSkirmHttpGet( url )     -> request ID, or nil when the download could not start
//   Game.GetSkirmHttpGetResult( url ) -> state, payload, request ID
//     state "none" (never started), "pending", "done" (payload = response body)
//     or "failed" (payload = error message); the request ID changes with every download.

#include <string>

namespace SkirmHttpGet
{
	// Starts downloading strUrl in a worker thread unless a download of it is still running; then it
	// returns that download's request ID. Only https:// URLs. Returns 0 when nothing was started.
	int Start(const std::string& strUrl);

	// Copies the state of the last download of strUrl. iRequestId is 0 for "none".
	const char* GetResult(const std::string& strUrl, std::string& strPayload, int& iRequestId);
}

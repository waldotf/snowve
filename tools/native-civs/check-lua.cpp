extern "C" {
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
}
#include <cstdio>
#include <cstring>
int main(int argc, char** argv) {
    lua_State* state=luaL_newstate();
    if (!state) return 2;
    const bool run=argc>1 && std::strcmp(argv[1],"--run")==0;
    if(run) luaL_openlibs(state);
    int errors=0;
    for(int i=run?2:1;i<argc;++i) {
        if(luaL_loadfile(state,argv[i])!=0 || (run && lua_pcall(state,0,0,0)!=0)) { std::fprintf(stderr,"%s\n",lua_tostring(state,-1)); ++errors; }
        lua_settop(state,0);
    }
    lua_close(state);
    std::printf("Lua 5.1 %s: %d files, %d errors.\n",run?"execution":"syntax",argc-(run?2:1),errors);
    return errors ? 1 : 0;
}

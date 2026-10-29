#include "NativeCivState.h"
#include <cassert>
#include <climits>
#include <iostream>
struct Player {
    std::string data;
    std::string getScriptData() const { return data; }
    void setScriptData(const std::string& value) { data=value; }
};
int main() {
    using namespace NativeCivs;
    Player player; player.data="unrelated state\n";
    CreativeState state;
    assert(ReadCreative(player).picked==0);
    assert(!CreativeAllowed(state,8));
    for(int option=0;option<8;++option) {
        assert(CreativeAllowed(state,option));
        CreativeFinishChoice(state,option);
        assert(!CreativeAllowed(state,option));
        assert(CreativeAllowed(state,8)==(option==7));
    }
    state.pending=42; state.turn=42; state.tech=17;
    SaveCreative(player,state);
    std::string first=player.data;
    SaveCreative(player,state);
    assert(first==player.data);
    assert(player.data.find("unrelated state\n")==0);
    CreativeState restored=ReadCreative(player);
    assert(restored.picked==255 && restored.pending==42 && restored.turn==42 && restored.tech==17);
    CreativeFinishChoice(restored,8);
    assert(restored.picked==0 && restored.bonus==5 && restored.waited==0);
    assert(CreativeAmount(restored,0)==7 && CreativeAmount(restored,2)==15);
    assert(CreativeAmount(restored,6)==3 && CreativeAmount(restored,7)==1 && CreativeAmount(restored,8)==1);
    int turn=-1,option=-1;
    for(int t=0;t<5000;++t) for(int o=0;o<9;++o) {
        assert(DecodeCreative(-1000000000-t*16-o-1,turn,option));
        assert(turn==t && option==o);
    }
    assert(!DecodeCreative(-1,turn,option));
    assert(!DecodeCreative(INT_MIN,turn,option));
    assert(!DecodeCreative(INT_MAX,turn,option));
    assert(!DecodeCreative(-1000000000,turn,option));
    assert(!DecodeCreative(-1000000010,turn,option));
    player.data="prefix\n[SKIRM_NATIVE_CREATIVE_V1:5;0,1,2,3,4]suffix";
    assert(ReadCreative(player).bonus==0);
    player.data="prefix\n[SKIRM_NATIVE_CREATIVE_V1:5,0,1,2,999,4]suffix";
    assert(ReadCreative(player).bonus==0);
    player.data="prefix\n[SKIRM_NATIVE_CREATIVE_V1:5,0,1,2,3,4]suffix";
    state=ReadCreative(player); SaveCreative(player,state);
    assert(player.data.find("prefixsuffix")==0);
    assert(ReadCreative(player).bonus==5);
    std::cout << "Native Creative state, cycle and packet tests passed (45000 packet round trips).\n";
}

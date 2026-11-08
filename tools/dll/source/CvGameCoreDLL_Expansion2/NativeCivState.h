#ifndef SKIRM_NATIVE_CIV_STATE_H
#define SKIRM_NATIVE_CIV_STATE_H
#include <string>
#include <sstream>

namespace NativeCivs
{
struct CreativeState
{
    int bonus, waited, pending, tech, picked, turn;
    CreativeState() : bonus(0), waited(0), pending(0), tech(0), picked(0), turn(0) {}
};
template<class Player> inline CreativeState ReadCreative(const Player& player)
{
    CreativeState state;
    const std::string data = player.getScriptData();
    const std::string marker = "\n[SKIRM_NATIVE_CREATIVE_V1:";
    const size_t start = data.find(marker);
    if (start == std::string::npos) return state;
    std::istringstream input(data.substr(start + marker.size()));
    int* fields[] = { &state.bonus, &state.waited, &state.pending, &state.tech, &state.picked, &state.turn };
    for (int i = 0; i < 6; ++i)
    {
        char delimiter;
        if (!(input >> *fields[i] >> delimiter) || delimiter != (i == 5 ? ']' : ',')) return CreativeState();
    }
    if (state.bonus < 0 || state.bonus % 5 || state.waited < 0 || state.waited > 1 ||
        state.pending < 0 || state.tech < 0 || state.picked < 0 || state.picked > 511 || state.turn < 0) return CreativeState();
    return state;
}
template<class Player> inline void SaveCreative(Player& player, const CreativeState& state)
{
    std::string data = player.getScriptData();
    const std::string marker = "\n[SKIRM_NATIVE_CREATIVE_V1:";
    const size_t start = data.find(marker);
    if (start != std::string::npos)
    {
        const size_t end = data.find(']', start);
        if (end != std::string::npos) data.erase(start, end + 1 - start);
    }
    std::ostringstream value;
    value << marker << state.bonus << ',' << state.waited << ',' << state.pending << ',' << state.tech << ',' << state.picked << ',' << state.turn << ']';
    player.setScriptData(data + value.str());
}
inline bool CreativeAllowed(const CreativeState& state, int option)
{
    return option >= 0 && option < 9 && !(state.picked & (1 << option)) && (option != 8 || (state.picked & 255) == 255);
}
inline int CreativeAmount(const CreativeState& state, int option)
{
    const int amounts[] = { 2, 2, 10, 2, 5, 10, 1, 1, 1 };
    return amounts[option] + (option == 6 ? 2 * (state.bonus / 5) : (option < 6 ? state.bonus : 0));
}
inline void CreativeFinishChoice(CreativeState& state, int option)
{
    state.waited = 0;
    state.picked |= 1 << option;
    if (state.picked == 511) { state.picked = 0; state.bonus += 5; }
}
inline bool DecodeCreative(int packet, int& turn, int& option)
{
    if (packet > -1000000000 || packet < -2000000000) return false;
    const int code = -1000000000 - packet;
    option = code % 16 - 1;
    turn = code / 16;
    return option >= 0 && option < 9;
}
}
#endif

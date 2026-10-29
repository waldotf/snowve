#include <windows.h>
#include <dbghelp.h>
#include <cstdio>
#include <cstdlib>
int main(int argc,char** argv) {
    if(argc<3) return 2;
    HANDLE process=GetCurrentProcess();
    SymSetOptions(SYMOPT_LOAD_LINES|SYMOPT_UNDNAME);
    if(!SymInitialize(process,NULL,FALSE)) return 3;
    const DWORD64 base=SymLoadModuleEx(process,NULL,argv[1],NULL,0x10000000,0,NULL,0);
    if(!base){std::printf("Load failed %lu\n",GetLastError());return 4;}
    for(int i=2;i<argc;i++) {
        char storage[sizeof(SYMBOL_INFO)+4096]={0};
        SYMBOL_INFO* info=(SYMBOL_INFO*)storage;info->SizeOfStruct=sizeof(SYMBOL_INFO);info->MaxNameLen=4096;
        DWORD64 displacement=0,address=base+strtoul(argv[i],NULL,16);
        if(SymFromAddr(process,address,&displacement,info)) std::printf("%s: %s +0x%I64x",argv[i],info->Name,displacement);
        else std::printf("%s: no symbol (%lu)",argv[i],GetLastError());
        IMAGEHLP_LINE64 line={0};line.SizeOfStruct=sizeof(line);DWORD offset;
        if(SymGetLineFromAddr64(process,address,&offset,&line)) std::printf(" %s:%lu",line.FileName,line.LineNumber);
        std::printf("\n");
    }
    SymCleanup(process);
}

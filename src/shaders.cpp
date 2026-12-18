#include <windows.h>
#include <d3dcompiler.h>
#include <cstdio>
int main(){
 for(int k=0;k<2;k++){
    ID3DBlob *blob=nullptr,*error=nullptr;
    HRESULT h=D3DCompileFromFile(L"pet.hlsl",nullptr,nullptr,k?"psMain":"vsMain",k?"ps_5_0":"vs_5_0",D3DCOMPILE_OPTIMIZATION_LEVEL3,0,&blob,&error);
    if(error){fprintf(stderr,"%s\n",(char*)error->GetBufferPointer());error->Release();}
    if(FAILED(h))return 1;
    auto f=fopen(k?"pixel.bin":"vertex.bin","wb");if(!f)return 2;
    if(fwrite(blob->GetBufferPointer(),1,blob->GetBufferSize(),f)!=blob->GetBufferSize()||fclose(f))return 3;
    blob->Release();
 }
}

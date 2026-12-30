// HarmonyOS 6's C library has no qsort_r. HarmonyOS 7 has it. Mesa's drivers call it, and without it the library is not loaded.
// The order of the arguments is the one musl and glibc use: the comparison is told the two items and then the caller's pointer.
typedef unsigned long size_t;
static void swap(char*a,char*b,size_t n){ while(n--){ char t=*a; *a++=*b; *b++=t; } }
void qsort_r(void*base,size_t n,size_t size,int(*cmp)(const void*,const void*,void*),void*arg){
  char*b=base; if(!b||!cmp||size==0)return;
  for(size_t i=1;i<n;i++) for(size_t j=i;j&&cmp(b+(j-1)*size,b+j*size,arg)>0;j--) swap(b+(j-1)*size,b+j*size,size);
}

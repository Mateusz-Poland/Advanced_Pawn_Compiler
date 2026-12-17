main(){
 new a[3]={5,7,9},s=0;
 for(new i=0;i<3;i++) s+=a[i]++;
 switch(s){ case 21: return s+a[0]+a[1]+a[2]-3; }
 return 0;
}

#pragma rational Float
sum(a, b, c) { return a+b+c; }
sizeOfArg(const a[], n=sizeof a) { return a[0]+n; }
readTag({Float,_}:x, t=tagof x) { return t + _:x - _:x; }
main() {
    new a[3] = {32, 1, 0};
    if (readTag(2.0) != tagof(Float:)) return 0;
    return sum(sizeOfArg(a), .c=3, .b=1+3);
}

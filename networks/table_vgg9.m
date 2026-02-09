function [ nl, table ] = table_vgg9( );
nl = 6;

table = [
%l	kn	wo	ho	t	kh	kw	ci
1   32  32  32  1   3   3   3
2   64  16  16  1   3   3   32
3   128 16  16  1   3   3   64 
4   128 16  16  1   3   3   128 
5   256  8   8  1   3   3   128
6   256  8   8  1   3   3   256
];  

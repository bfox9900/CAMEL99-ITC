\ ****************************************
\ * Sprite Patterns
\ ****************************************

NEEDS DATA FROM DSK1.DATABYTE

CREATE WEAPON-SHAPE
       DATA 0000,0000,0000,0001    \ Color 1
       DATA 0101,0000,0000,0000    \
       DATA 0000,0000,0000,00C0    \
       DATA C0C0,0000,0000,0000    \

CREATE SPARKLE1=SHAPE
       DATA 0000,0010,0804,0000    \ Color 1
       DATA 0000,0004,0810,0000    \
       DATA 0000,0004,0810,0000    \
       DATA 0000,0010,0804,0000    \

CREATE SPARKLE2-SHAPE
       DATA 0000,0000,0000,0000    \ Color 1
       DATA 1C00,0000,0000,0000    \
       DATA 0000,0080,8080,0000    \
       DATA 1C00,0080,8080,0000    \

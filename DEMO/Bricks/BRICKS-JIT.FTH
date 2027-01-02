\ BRICKS Demo CAMEL99 Forth saved as EA5 program   Apr 2021  Fox
\ Update May 30 2025, removed variables, used DATA stack
\ based on a BASIC demo by @sometimes99er  Atariage.com
\
\ INCLUDE DSK1.TOOLS
INCLUDE DSK1.GRAFIX
INCLUDE DSK1.RANDOM  \ *NEW*
INCLUDE DSK1.MACROS
INCLUDE DSK1.MARKER
\ NEEDS JIT: FROM DSK1.JITII


MARKER /BRICKS

CR .( Compiling BRICKS...)

HERE  ( for measuring size of program code)

HEX
CREATE BRICK1  0000 , 0000 , 0000 , 3F7F ,
CREATE BRICK2  0103 , 0303 , 0303 , FFFF ,

DECIMAL
: BRICKS ( -- )
    7 0 DO
        BRICK1  I 8* 40 +  CHARDEF
        BRICK2  I 8* 41 +  CHARDEF
    LOOP
;

HEX
CREATE SHADOWS
  0000 , 0000 , 0000 , 0000 ,
  8000 , 0000 , 0000 , 0000 ,
  3F00 , 0000 , 0000 , 0000 ,
  FF00 , 0000 , 0000 , 0000 ,
  0000 , 8080 , 8080 , 8080 ,
  8000 , 8080 , 8080 , 8080 ,
  3F00 , 8080 , 8080 , 8080 ,
  FF00 , 8080 , 8080 , 8080 ,

DECIMAL
: DEF-SHADOWS    SHADOWS  32 ]PDT  64 VWRITE ;

DECIMAL
: SET-COLORS
     5  3  4 COLOR     6  5  6 COLOR
     7  7  9 COLOR     8  9 10 COLOR
     9 11 12 COLOR    10 13  3 COLOR
    11 15 16 COLOR
;

MACRO >Right    " 2+"          ( Vaddr -- vaddr' )

\ JIT compiler combines these words as inline code
\ *NOTE*  you must put the code on the line AFTER the name
JIT: >Down ( Vaddr -- vaddr' )
    C/L@ +
;JIT

JIT: >Corner  ( Vaddr -- vaddr' )
    C/L@ + 1+
;JIT

JIT: >Diagonal ( Vaddr -- vaddr' )
    C/L@ + 2+
;JIT

\ combine char & char+1 into an integer and write in 1 operation
JIT: .BRICK  ( Vaddr char -- Vaddr)
     DUP 1+ SWAP FUSE  OVER V!
;JIT

JIT: SHADOW?  ( Vaddr -- Vaddr ?)
    DUP VC@ DUP 39 <
;JIT

: ?DIAGLINE   SHADOW? IF  1 OR SWAP VC! EXIT   THEN 2DROP ;
: ?DWNLINE    SHADOW? IF  2 OR SWAP VC! EXIT   THEN 2DROP ;
: ?CLINE      SHADOW? IF  3 OR SWAP VC! EXIT   THEN 2DROP ;
: ?RLINE      SHADOW? IF  4 OR SWAP VC! EXIT   THEN 2DROP ;

DECIMAL
: GO
    GRAPHICS
    14 SCREEN
    DEF-SHADOWS
    BRICKS
    SET-COLORS
    BEGIN
      BEGIN
        30 RND 23 RND >VPOS DUP
        V@ SPLIT  \ read 2 bytes and split them
        40 <  SWAP 40 < AND
      WHILE
       ( -- Vaddr) 7 RND 8* 40 + .BRICK
        DUP >Right    ?RLINE
        DUP >Down     ?DWNLINE
        DUP >Corner   ?CLINE
            >Diagonal ?DIAGLINE
      REPEAT
      DROP
\ use this line for program running from forth console
      ?TERMINAL IF  TEXT ." Forth "  ABORT THEN

\ *use this line  if you make a binary program
\      ?TERMINAL IF  BYTE  THEN

    AGAIN
;

HERE SWAP -
CR DECIMAL . .( bytes added to system)

\ CR .( Building binary image)
\ : COLD    WARM  GO  ;
\
\ LOCK
\ INCLUDE DSK1.SAVESYS
\ CR
\ ' COLD  SAVESYS DSK3.BRICKSEXE

\ GRIDRUNNER-II   using multi-tasker      Nov 2026  Brian Fox

\ From the talented people at atariage.com
\ SteveB's LSCROLL demo in TiCodEd
\ Features added by 2026 Brad Snyder
\ re-write in Forth by Brian Fox for Camel99 Forth
\ Added Joystick support Nov 2026
\ Added a gun. :-)

\ add some stuff to the kernel
INCLUDE DSK1.TOOLS
INCLUDE DSK1.VALUES
INCLUDE DSK1.GRAFIX
INCLUDE DSK1.AUTOMOTION  \ also pulls in SPRITE library
INCLUDE DSK1.RANDOM
INCLUDE DSK1.SOUND
INCLUDE DSK1.JOYST
INCLUDE DSK1.DEFER
INCLUDE DSK1.MALLOC  \ simple low ram allocator

NEEDS SPAWN FROM DSK1.MTASK99

\ utilities
: VBLANK  ( Vaddr n -- ) BL VFILL ; \ fill VDP memory with space char
: CLIP    ( n lo hi -- n') ROT MIN MAX ; \ CLIP n to lo  hi range
: BETWEEN ( n lo hi -- ?)  1+ WITHIN ;

: GCHAR   (  x y -- c)    S" >VPOS VC@" EVALUATE ; IMMEDIATE \ text macro is faster
: PUTCHAR ( char x y -- ) S" >VPOS VC!" EVALUATE ; IMMEDIATE

\ fast typing
: VTYPE  ( addr len ) DUP>R VPOS SWAP VWRITE  R> VCOL +!  ;

\ simple faster, case structure. EXITs as soon as match is found
: :CASE  ( n --) POSTPONE OVER=  POSTPONE IF  POSTPONE DROP ; IMMEDIATE
: BREAK; ( -- )  POSTPONE EXIT   POSTPONE THEN ; IMMEDIATE

: ENUM  ( 0 <text> -- n) DUP CONSTANT  1+ ;

1 ( set 1st color)
ENUM CLR      \ 1
ENUM BLACK    \ 2
ENUM GREEN    \ 3
ENUM LIME     \ 4
ENUM BLUE     \ 5
ENUM SKY      \ 6
ENUM RED      \ 7
ENUM CYAN     \ 8
ENUM RUST     \ 9
ENUM ORANGE   \ 10
ENUM YELLOW   \ 11
ENUM LEMON    \ 12
ENUM OLIVE    \ 13
ENUM PURPLE   \ 14
ENUM GRAY     \ 15
ENUM WHITE    \ 16
DROP


\ ======================================================================
\                  >>> GAME CODE BEGINS <<<

: TITLE-PAGE
  PAGE  GRAY SCREEN
  3   4 AT-XY ." ** G R I D  R U N N E R ** "

  2   8 AT-XY ." based on TICodEd LSCROLL Demo"
  5   9 AT-XY ." by STEVEB @atariage.com"

  3  11 AT-XY ." enhancements by Brad Snyder"

  4  17 AT-XY ." Adapted for Camel99 Forth"
  7  18 AT-XY ."  by Brian Fox 2026"

  7  23 AT-XY ." Press a key to begin"
  KEY DROP
;

\ define variables.
\ Used VALUES because they are normally faster in games
DECIMAL
30 VALUE SPEEDSET
30 VALUE SPEED
32 VALUE SCROLLS
 0 VALUE score
 0 VALUE hiscore

\ name sprites
  0 CONSTANT #SHIP          \ ship Sprite. (sprite no.s start at zero)
  1 CONSTANT #FLAME         \ retro-rocket flame
  2 CONSTANT #SHELL         \ Cannon shell

\ name some characters
  1 CONSTANT Brick
  2 CONSTANT BRICK2
  8 CONSTANT BARCHAR

128 CONSTANT Shipchar
132 CONSTANT Debris

136 CONSTANT HIJET
140 CONSTANT LOJET


145 CONSTANT VSHELL \ vertical armament shell to show what remains

152 CONSTANT BULLET \ horizontal version for sprite. Uses 4 chars


CREATE ARMORY$ 10 C, \ 10 shells in the armory
VSHELL C, VSHELL C, VSHELL C, VSHELL C, VSHELL C,
VSHELL C, VSHELL C, VSHELL C, VSHELL C, VSHELL C,



\ Camel99 CALLCHAR must have all 8 bytes for each character shape
: SHIP$
 S" 0000C0F3FF3F3FFF3F3FFFF3C00000000000000000C0FCFFFCC0000000000000" ;

: DEBRIS$
 S" 220884218A00248108104580144012001082005002A80011440008A200049200" ;

: JETHI$
  S" 01020705030100000000000000000000008040C0800000000000000000000000" ;

: JETLO$
  S" 0000000000000000000001020705030100000000000000000000008040C08000" ;

: BULLET$
  S" 00000000000010090709100000000000000000000000E0F0F8F0E00000000000" ;

DECIMAL
: BRICK$  S" FF818181818181FF" ;
: DAMAGE$ S" 1F1B090D0505091F" ;
: BAR$    S" FF81BDBDBDBD81FF" ;
: AMMO$   S" 183C3C3C18183C7E" ;
: SHELL$  S" 0080CEFFFFCE8000" ;

: SHAPES
  SHIP$   Shipchar CALLCHAR
  DEBRIS$ Debris   CALLCHAR
  BRICK$  Brick    CALLCHAR
  DAMAGE$ BRICK2   CALLCHAR
  BAR$    BARCHAR  CALLCHAR
  JETHI$  HIJET    CALLCHAR
  JETLO$  LOJET    CALLCHAR
  AMMO$   VSHELL   CALLCHAR
  BULLET$ BULLET   CALLCHAR
;

 \ Usage: RED BRICKS
: BRICKS ( color -- ) Brick SET# SWAP BLACK COLOR ;

: .BORDERS
  BARCHAR SET# WHITE GRAY COLOR
\ col row  char    cnt
  0    0  BARCHAR  32 HCHAR
  0   19  BARCHAR  32 HCHAR
;

VARIABLE SHELLS-USED

: .ARMORY ( -- )
  4 20 AT-XY  VPOS 10 VBLANK
  ARMORY$ COUNT SHELLS-USED @ -  VTYPE ;

: GameInit
  SHELLS-USED OFF
  32 TO SCROLLS
   0 TO score
  GRAPHICS ( does clear as well)
  BLACK SCREEN
  4 19  WHITE BLACK COLORS  \ printable characters
  .BORDERS
  SHAPES
  CYAN BRICKS
  VSHELL SET# RUST CLR COLOR
  .ARMORY
  2 MAGNIFY
\ char      clr   x   y  spr#
  Shipchar WHITE 10 100  #SHIP SPRITE
;

: EndGame?   ( -- ?)
  0 23 AT-XY ." Press ENTER to play again"
  KEY 13 <> ; \ wait for key, return true or false

: RedFlash ( --  )
  RED SCREEN   RUST BRICKS
  400 MS
  BLACK SCREEN  CYAN BRICKS ; \ Flash screen red

\ access sprite attribute table as an array of 4 byte records
: ]SAT  ( n -- Vaddr) 4* SAT + ;

\ :-) ommitted this in the SPRITE library
: DELSPRITE  ( n -- )     ]SAT  4 VBLANK ;

\ delete 'n' sprites with sequential numbers
: DELSPRITES ( n 1st -- ) ]SAT SWAP 4* VBLANK ;

\ divide by 8 using 3 shifts to the right (TEXT MACRO)
\ : 8/   ( n -- n') S" 3 RSHIFT" EVALUATE ; IMMEDIATE
\ Convert pixels to character coordinates
\ : >XY  ( pix piy -- x y)  8/ 1+  SWAP 8/ 1+ SWAP ;

\ Same word as above but using machine Forth to optimize
HEX
: 1+,    0584 , ; \ TOS INC,
: 8/,    0834 , ; \ TOS 3 SRA,

CODE 8/1+   ( n -- n')  8/, 1+, NEXT, ENDCODE
: >XY  ( pix piy -- x y)  8/1+  SWAP  8/1+ SWAP ;


DECIMAL
\ Random motion vector -5 .. 5
: RNDV ( -- dx dy) 11 RND 5 - ;

: Explode ( -- )
    0 0 #SHIP MOTION  \ Stop ship
    1 DELSPRITE       \ delete retro rocket

    16 MOVING  \ sets the number of sprites for Automotion interrupt
    -2 NOISE  0 DB  200 MS \ loud explosion

    BRICK2  #SHIP POSITION >XY PUTCHAR
    RedFlash

    \ 12 sprites flying in random directions
    14 2 DO
        Debris ORANGE  #SHIP POSITION I SPRITE \ Use POSITION like a function
        RNDV RNDV I MOTION
        I DB 70 MS  \ set volume and hold
    LOOP
    -28 DB
    200 MS
    SILENT
    12 2 DELSPRITES   \ delete 12 sprites starting at #2
    3 MOVING
;

0 VALUE LSCROLLER   \ holds PID of scroller task
0 VALUE LAUNCHER    \ PID of weapon

: CRASH  ( -- )  LSCROLLER SLEEP  Explode  DELALL ;

HEX
83C8 CONSTANT RPTKEY \ magic address in TI-99 system

DECIMAL
: ENGINES    -2 NOISE -20 DB ;  \ background engine noise
: THRUSTER   -4 NOISE -12 DB  ; \ louder hiss

: retro-rocket ( char -- ) \ fire retro-rocket
   THRUSTER
 \ flame sprite has no motion assigned. It follows the ship.
   ORANGE  #SHIP POSITION  #FLAME SPRITE
;

: MOVE-UP     LOJET retro-rocket    1 -11 #SHIP MOTION ;
: MOVE-DOWN   HIJET retro-rocket    0  11 #SHIP MOTION ;

: STOP-SHIP-MOVING
    0 0 #SHIP MOTION         \ stop motion
    #FLAME DELSPRITE
    ENGINES
;

: DECAY   ( Speed -- ) 32 0 DO  I DB   DUP TICKS  LOOP  DROP ;

: TINK     GEN3 1200 HZ  100 DECAY  GEN3 MUTE ; \ empty cannon sound


: FIRE
    BULLET WHITE #SHIP POSITION #SHELL SPRITE  \ create the shell
    19 0 #SHELL MOTION  \ launch the shell
    3 MOVING
   -4 NOISE 0 DB
    SHELLS-USED 1+!
;

: ERASE-SHELL
    0 0 #SHELL MOTION
    #SHELL DELSPRITE
;

\ erases block 1 before and 2 after
: ERASE-BLOCKS  ( x y -- ) SWAP 2- SWAP >VPOS  7  VBLANK ;

VARIABLE RANGE

: DETECT-BLOCK ( -- x y ? )
    BEGIN
      #SHELL POSITION >XY
      OVER 31 < >R   \ test x < 30 and save flag
      2DUP GCHAR BL =  R@ AND  \ and the flag to end loop early
    WHILES
       PAUSE
       2DROP
       R> DROP
    REPEAT
    R>    \ true/false flag
;

: CANNON ( -- ) \ assinged to the launcher task
  #SHELL
  SHELLS-USED @ 9 >
  IF TINK
  ELSE
    FIRE
    DETECT-BLOCK
    IF  -2 NOISE 0 DB 60 MS THEN
    ERASE-BLOCKS ERASE-SHELL
    MUTE
  THEN
  STOP
;

DECIMAL
\ DEFER works like a forward reference. We assign what it does later
DEFER MOVE-SHIP

: RPTKEY  ( -- c)  RPTKEY ON   KEY? ;

: KEY-MOVER ( -- )
    RPTKEY
    [CHAR] E :CASE  MOVE-UP     BREAK;  \ move ship up
    [CHAR] X :CASE  MOVE-DOWN   BREAK;  \ move ship down
    [CHAR] Q :CASE  LAUNCHER RESTART  BREAK;  \ fire GUN
  \ no key detected actions:
    DROP
    STOP-SHIP-MOVING
;

: JOYST-MOVER ( -- )
    PAUSE
    0 JOYST
    16 :CASE  MOVE-UP     BREAK;  \ move ship up
    08 :CASE  MOVE-DOWN   BREAK;  \ move ship down
    01 :CASE  LAUNCHER RESTART  BREAK;  \ fire laser
  \ no key detected actions:
    DROP
    STOP-SHIP-MOVING
;

: CONTROL-SELECTOR
  BEGIN
    PAGE
    0 5 AT-XY ." Control Selector"

    0 7 AT-XY ." Press 1 for Joystick 1"
    0 9 AT-XY ." Press 2 for Keyboard"

    CR KEY DUP
    [CHAR] 1  [CHAR] 2 BETWEEN 0=
  WHILE
      DROP HONK
  REPEAT

  [CHAR] 1 :CASE  ['] JOYST-MOVER IS MOVE-SHIP  BREAK;
  [CHAR] 2 :CASE  ['] KEY-MOVER IS MOVE-SHIP    BREAK;
  DROP
;

\ fast score printing
: .##### ( u --) ABS 0 <#  # # # # #  #> VTYPE PAUSE ;

: .SCORE ( -- )
  score hiscore MAX  TO hiscore
  0 22 AT-XY  ." Score " score .#####  3 SPACES ." High " hiscore .##### ;

\ "tables" expose any memory as a table of records
\ The index calculation is at machine speed
HEX
: TABLE32: ( addr -- ) \ 32 bytes per record
    CREATE    ,         \ compile time: record the base address

    ;CODE ( n -- addr)  \ RUN time: do this machine code
          0A54 ,        \  R4 5 SLA,  ( TOS 32* )
          A118 ,        \ *W R4 ADD, \ *W holds the base address
          NEXT,         \ return to Forth interpreter
    ENDCODE

\ ****************************************************************
\                   horizontal scroll function
\  Camel99 didn't have horizontal scrolling so we had to make one
HEX 2000 H !  \ reset heap pointer to start of low ram
\ ****************************************************************
DECIMAL
19 C/L@ *          CONSTANT WINDOW_SIZE
WINDOW_SIZE MALLOC CONSTANT SCRBUFF

\ exposes heap and screen memory as lines 0..23
SCRBUFF TABLE32: ]BUFFLN  \ 32 bytes by 20 lines in the Screen buffer
VTOP @  TABLE32: ]SCRLN   \ expose screen memory as an array of lines

\ copy lines 0 ..19 of screen to Low RAM
\                    src     dst      #bytes   read VDP
: SCR-CAPTURE ( -- ) VTOP @  SCRBUFF WINDOW_SIZE VREAD ;

VARIABLE SPEED
\ write buffer lines minus first char, back to screen
: SCR-WRITEBACK
    19 1 DO
      I ]BUFFLN C/L@  1 /STRING  I ]SCRLN  SWAP VWRITE
    LOOP
;

: SCROLL-LEFT ( -- )  PAUSE  SCR-CAPTURE  SCR-WRITEBACK ;
\ ******************************************************************

0 VALUE A
0 VALUE B
0 VALUE LastA
0 VALUE LastB

\ BASIC code
\ Generate one column of cave by adding or subtracting from last column
\  A=A+INT(RND*5)-2 :: IF A<2 THEN A=2 ELSE IF A>15 THEN A=15
\  B=B+INT(RND*5)-2 :: IF B<2 THEN B=2 ELSE IF B>15 THEN B=15


\ Factored this out of all of the above

:  RND2+/-  ( n -- n')  5 RND 2- +  2 15 CLIP ;

\  // Make sure enough room for ship to pass current column
\  WHILE A+B>18
\    IF A>B THEN A=A-1 ELSE B=B-1
\  WEND

15 CONSTANT MAXGAP \ use a constant to save space

: MAKEGAP ( A B -- A' B')
  BEGIN
    2DUP + MAXGAP >
  WHILE
     2DUP >
     IF   SWAP 1- SWAP
     ELSE 1-
     THEN PAUSE
  REPEAT
;

\ Make sure enough room for ship to pass between current column and previous column
\ This is intentionally made to be a little tight sometimes
\ IF (lastA+B)>18 THEN B=B-(lastA+B)+18
\ IF (lastB+A)>18 THEN A=A-(lastB+A)+18
\ lastA=A::lastB=B

\ We could write the above expressions using values in Forth.
\ Example:
\ : ENOUGHROOM
\     lastA B +  18 > IF  B lastA B + -  18 + TO B  THEN
\     lastB A +  18 > IF  A lastB A + -  18 + TO A  THEN
\     A TO lastA  B TO lastB
\ ;

\ But... this is bad form in Forth :-)

\ If we use the data stack and factor out the common code,
\ we get one function.
\ The new function can test the A and B values with the same code. :-)

: TESTGAP ( n Lastn -- n')
   OVER + ( a n )
   DUP MAXGAP > ( a n ? )
   IF   -  MAXGAP +   EXIT THEN  \ fix it and get out
   DROP                          \ otherwise just drop it
;

: GAPCALCS
    A RND2+/-  B RND2+/- MAKEGAP ( -- a b)
    LastA TESTGAP  DUP TO B  TO LastB
    LastB TESTGAP  DUP TO A  TO LastA
;

: VCHAR ( col row char cnt --) \ multi-task friendly version
  PAUSE 2SWAP >VPOS
  SWAP 0 ?DO   2DUP VC! VWRAP  LOOP 2DROP ;

: .COLUMN
\    X   y      char  len
    31   1      Brick  A       VCHAR  \ draw TOP
    31   A      BL     20 B -  VCHAR  \ draw GAP
    31  20 B - 1-  Brick  B    VCHAR  \ draw bottom
;

: NEXTCOLUMN    SCROLL-LEFT  GAPCALCS   .COLUMN ;

: SPEED--
    SPEED @ 0= IF EXIT THEN

    SPEED DUP @ 500 - 0 MAX DUP 0=
    IF  ORANGE BRICKS  THEN
    SWAP !
;

: SCROLL-COUNTER ( n -- )
    1+ DUP 32 >   \ have we scrolled 32 times?
    IF ( yes)
      DROP 0      \ reset the loop counter
      SPEED--     \ decr the speed variable (goes faster)
    THEN ( continue...)
;

\ ***********************[ TASK CODE ]***********************

\ Task code in normally an endless loop otherwise it must end with STOP
: SCROLLER-TASK
    BEGIN
      NEXTCOLUMN
      PAUSE
      SCROLL-COUNTER
      SPEED @ TICKS
    AGAIN
;

\ **********************************************************
\ return true if ship position is over a space char (BL)
: GAMELOOP
    ENGINES
 \   GET-READY
    0   \ scroll counter on data stack
    LSCROLLER RESTART
    BEGIN
      #SHIP POSITION >XY GCHAR BL =
    WHILE
      PAUSE
      10 +TO score  \ 10 points for every good loop
      .SCORE .ARMORY
      MOVE-SHIP
    REPEAT
    DROP
;

\ switch to text mode and restart interpreter
: END-GAME
  STOPMOTION   SINGLE
  CLEAR ." Camel99 Forth" 500 MS CR ." Bye!"
  1000 MS ( BYE)
  TEXT
;

: RUN
    INIT-MULTI
    GRAPHICS
    TITLE-PAGE
    CONTROL-SELECTOR
    ['] SCROLLER-TASK SPAWN TO LSCROLLER
    ['] CANNON SPAWN TO LAUNCHER
    AUTOMOTION
    MULTI
    BEGIN
      GameInit
      .SCORE
      7 TO A   9 TO B
      4000 SPEED !
      GAMELOOP
      CRASH
      EndGame?
    UNTIL
    END-GAME ;

\ =============================================================
\ Save program as binary program for Editor/Assembler Loader
\ Menu selection 5.

\ : START   WARM DECIMAL  RUN ; \ 1ST Forth word that will RUN
\  HEX 2000 H !         \ set heap to default value so it won't be saved
\  DECIMAL
\  DP @      ORGDP !    \ save the booting dictionary pointer
\  LATEST @  ORGLAST !  \ save the booting last word in the dictionary

\ INCLUDE DSK1.SAVESYS
\ ' START SAVESYS DSK3.GRIDRUNNER

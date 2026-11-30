\ ****************************************************************
\                   horizontal scroll function
\  Camel99 didn't have horizontal scrolling so we had to make one
HEX 2000 H !  \ reset heap pointer to start of low ram
\ ****************************************************************
DECIMAL
20 C/L@ *          CONSTANT WINDOW_SIZE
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


\ TESTS

: .LINE   31 0 DO [CHAR] 1 I + (EMIT) LOOP ;
: FILLIT  PAGE   12 0 DO  0 I AT-XY .LINE LOOP ;

: HEAP  H @ ;
 C/L@ 12 * CONSTANT SIZE

: READIT  0 0 >VPOS  HEAP  SIZE  VREAD ;

: WRITEIT  HEAP SIZE 1 /STRING  0 0 >VPOS SWAP VWRITE ;

: LSCROLL  READIT  WRITEIT ;

\ Simple matrix multiplication example    2026 Brian Fox

NEEDS PUSH,   FROM DSK1.ASM9900
\ Camel Forth does have K for 3 nested loops so we make one.
DECIMAL
CODE K  ( -- n)
    TOS PUSH,
     8 (RP) TOS MOV,   \ push loop index onto the Dstack
    10 (RP) TOS SUB,   \ index = index - "fudge-factor"
NEXT,
ENDCODE

\ Constant folding  helper
: ]FOLD   ] POSTPONE LITERAL ; IMMEDIATE

\ memory manangers
DECIMAL
: [[   ( -- addr) HERE ;   \ record start of memory
: ]]   ( -- addr len) HERE OVER - ;  \ compute bytes used

\ create data structure for a matrix. 8 bytes
: MATRIX: ( addr len  col row -- addr)
    CREATE 2SWAP
    \  len  addr      ROW  COL in memory
        ,    ,   SWAP   ,    ,
    DOES>
       [ 4 CELLS ]FOLD + ;   \ RUNTIME: Return base address of matrix data

\ matrix field fetchers
: []ROWS  ( [] -- n)   [ -1 CELLS ]FOLD  + @ ;
: []COLS  ( [] -- n)   [ -2 CELLS ]FOLD  + @ ;
: []ADDR  ( [] -- adr) [ -3 CELLS ]FOLD  + @ ;
: []SIZE  ( [] -- n)   [ -4 CELLS ]FOLD  + @ ; \ n= bytes
: []$     ( [] -- addr len) [ -4 CELLS ]FOLD + 2@ ; \ return matrix as memory & length

\ matrix operators
: []ERASE ( [] -- ) []$ ERASE ;
: []NEW   ( addr n -- addr ) CELLS 2DUP ERASE ALLOT ;

DECIMAL
\ 2d matrix operator returns address of value
: [] ( col row 'matrix -- addr )
    DUP>R                     \ data address
    []COLS                    \ fetch column width,
    * + CELLS                 \ row * cols gets row address
    R> []ADDR                 \ fetch base address of matrix
    +                         \ add to base address
;

: []@  ( r c [] -- n)  [] @ ;
: []!  ( n r c [] --)  [] ! ;

: []PRINT ( [] -- ) \ to see the data
    OUT OFF
    DUP []COLS 1- >R  \ store width on Rstack
    CR ." [[ "  CR
    []$ ( -- addr len )
    BEGIN DUP
    WHILE OVER @ .  ." , "  OUT 1+!
          2 /STRING
          OUT @ R@ > IF  CR  OUT OFF THEN
    REPEAT
    2DROP
    R> DROP
    ." ]]"
;

\ translated from BASIC Rossetta code
NEEDS VALUE FROM DSK1.VALUES

\ pointers to matrices
0 VALUE M1 \ 1st matrix
0 VALUE M2 \ 2nd matrix
0 VALUE P  \ product matrix

DECIMAL
: MMUL ( []a []c []out -- )
    TO P    TO M2   TO M1
    P []ERASE

    M1 []ROWS 0  \ k
    DO
      M2 []COLS  0 \ j
      DO
        M1 []COLS 0 \ i
        DO
            I K  M1 []@   J I  M2 []@ *  ( multiply)
            J K  P [] +!                ( accumulate )
        LOOP
      LOOP
    LOOP
;

\ statically allocate arrays
DECIMAL
[[  10 10 * []NEW ]]  10 10 MATRIX: XX
[[  10 10 * []NEW ]]  10 10 MATRIX: YY

\ create product array using input matrices data
[[  XX []ROWS  YY []COLS *  []NEW ]] 10 10 MATRIX: PP

\ Usage:
XX YY PP MMUL

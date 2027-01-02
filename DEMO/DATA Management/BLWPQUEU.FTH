\ byte queue using Workspace variables. Updated Jan 2027, B. FOX

\ Concept here is to replace variables that manage circular pointers
\ with registers in a workspace. This should need less code because registers
\ do not need to be loaded if the workspace is initialized first.
\ It should also run faster because the data is always in registers.

\ ==========[] Q workspace register usage ]==========
\ R7  byte counter
\ R8  base address of queue data
\ R9  Q input pointer
\ R10 Q output pointer
\ R11 max size of data
\ R12 inverted mask for pointer wrap around
\ R13 .. R15  previous machine state
\ ===================================================

\ Interface to Forth is via the Forth TOS register with the [TOS] macro.

NEEDS DUMP  FROM DSK1.TOOLS
NEEDS MOV,  FROM DSK1.ASM9900
NEEDS MALLOC FROM DSK1.MALLOC

: ?2POWER   ( u -- u ) DUP DUP 1- AND ABORT" Not a power of 2" ;

\ DATA =======================
HEX
100  ?2POWER   CONSTANT QSIZE  \  size be must power of 2

\ data is allocated in Low RAM block with MALLOC
  20    MALLOC CONSTANT QREGS    \ create the "workspace"  for registers
  QSIZE MALLOC CONSTANT Q        \ create the Q


\ ============================
\ Compiler Directive to create a BLWP sub-program
\ ... THAT CALLS ITSELF!
: PROG: ( wksp -- )
       CREATE
         ( wksp) ,  HERE CELL+ ,
         !CSP
      ;CODE *W BLWP,  \ W register holds data address of this structure
               NEXT,
            ENDCODE

: ;PROG  ( -- ) ?CSP  ;  \ check stack positio for junk left on it.

\ macro to access Forth's TOS register (R4) from external workspace
: [TOS]  8 R13 () ;

\ syntax sugar for clarity
: (R8)   R8 () ;
: (R9)   R9 () ;
: (R10)  R10 () ;


QREGS PROG: INIT-QREGS ( 'queue -- ) \ code that initializes wksp
      [TOS] R8 MOV,     \ R8 holds the Q data buffer address
      R7   CLR,
    	R9   CLR,         \ R9 is the input pointer
    	R10  CLR,         \ R10 is the output pointer
      -2 (R8) R11 MOV,  \ Get Q size into R11
      R11 R12 MOV,      \ dup in R12
      R12 -1   AI,      \ R12 - 1 = wrap around mask
      R12 INV,          \ invert mask for SZC instruction (logical AND)
    	RTWP,
;PROG


\ code to enqueue a byte in 'Q'
QREGS PROG: ENQ ( c -- ? ) \ put byte in Q, return error code
        [TOS] SWPB,        \ fix byte order
        R7 R11 CMP,        \  compare byte count to max size
        NE IF,
            [TOS] Q (R9) MOVB, \ move char to Q(R9)
            [TOS] CLR,    \ reset [TOS], as return value
            R9 INC,            \ inc input pointer
            R12 R9 SZC,        \ binary wrap around
            R7 INC,       \ counted the byte
        ELSE,
            [TOS] SETO,   \ return true as error flag
        ENDIF,
        RTWP,              \ return to Forth
;PROG

\ DEQ requires we put a zero on the Forth stack.
\ This makes room on the Forth stack for the return data
QREGS PROG: DEQ ( 0 -- c) \ 0 means bad data
        R7 R7 MOV,                \ bytes in the Q?
        NE IF,
             Q (R10) [TOS] MOVB,  \ fetch Q char to Forth TOS register
             [TOS] SWPB,
             R10 INC,             \ bump out pointer
             R12 R10 SZC,         \ wrap pointer
             R7 DEC,              \ decrement byte counter
        ELSE,
             [TOS] SETO,          \ no data, return -1
        ENDIF,
        RTWP,
;PROG

\ The '0' makes room on the Forth stack for the return flag
QREGS PROG: QSTAT ( 0 -- ?)
      R7 R7 MOV,        \ test byte counter register
      EQ IF,
          [TOS] SETO,   \ if zero, return -1 "empty"
      ELSE,
          R7 [TOS] MOV, \ return bytes in q
      ENDIF,
      RTWP,
;PROG


\ =========[ Hi-level Forth API to the sub-programs ] ==========

: INIT-Q ( addr -- )
        QREGS 20 ERASE  \ erase the registers
        INIT-QREGS
        DUP SIZEOF 0FF FILL  \ sizeof returns size of the malloc data
;


\ qdata? = TRUE = there is data in the queue
: QDATA? ( -- ?) 0 QSTAT ;

: QC!    ( c -- )  ENQ ABORT" Q full" ;
: QC@    ( -- c |-1) 0 DEQ DUP TRUE = ABORT" Q empty" ;
: Q$! ( addr len -- ) BOUNDS DO  I C@ QC! LOOP ;

: PRINTQ ( -- ) \ emit all bytes in queue, NO error if empty
        BEGIN
          0 DEQ
        DUP 0> WHILE
          EMIT
        REPEAT
        DROP ;

: LOAD-#S
    BL QC!
    [CHAR] :  [CHAR] 1 ?DO   I QC!   LOOP
    BL QC! ;


: LOAD-STRINGS
    LOAD-#S
    S" String #1. " Q$!
    S" String #2. " Q$!
    S" String #3. " Q$!
    S" String #4. " Q$!
    S" String #5. " Q$!
    S" // " Q$!
;

: TEST  ( -- )
        PAGE
        CR ." Init the workspace..."
        Q INIT-Q
        LOAD-STRINGS
        CR ." Testing character Queue"
        BEGIN
          CR
          CR ." Loading Q ..."
          LOAD-STRINGS
          CR
          CR ." Printe ALL 'Q' bytes ..."
          CR PRINTQ CR
          ?TERMINAL
        UNTIL ;

\ jit-II.fth Compiles inline code as headless words in Dictionary 2025
\ Jan 2027 Added JIT[  ]JIT  for inline optimizations

\ Problem:
\ ITC Forth spends 50% of it's time running 3 instructions call NEXT.
\ This system compiles primitives from the kernel as super-instructions
\ and compiles the execution token for the super instructions in a Forth word.

\ Version II compiles code into dictionary ram as CODE definitions.

NEEDS .S     FROM DSK1.TOOLS   \ debug
NEEDS ELAPSE FROM DSK1.ELAPSE  \ execution timing
NEEDS CASE   FROM DSK1.CASE
NEEDS VALUE  FROM DSK1.VALUES
NEEDS LIFO:  FROM DSK1.STACKS
NEEDS WORDLIST FROM DSK1.WORDLISTS

HERE

8 LIFO: CS     \ small CONTROL FLOW STACK for loops and branching
: >CS     ( n -- ) CS PUSH ;
: CS>     ( -- n ) CS POP ;
: CS>SWAP ( -- )   CS> CS> SWAP >CS >CS ;
: ?CS     CS STACK-DEPTH ABORT" Un-match IF or loop" ;

: FORTH-COMPILER  ['] <INTERP> 'IV ! ;

: <ABORT> ( -- )
      FORTH-COMPILER
      SP0 SP!
      VDPTOP ^PAB !   \ set base pab pointer
      CR QUIT ;

\ PATCH ABORT so it restores the correct vocabulary
\ ' <ABORT>   ' ABORT >BODY !

: ABORT"  ( ? --) \ restores normal Forth interpreter
   DUP IF FORTH-COMPILER THEN  POSTPONE ABORT" ; IMMEDIATE

HEX
\ *** changed for kernel V2.69 ***
\ Words in scratchpad RAM end in a JMP instruction, not NEXT
\ Might change this, but for now make some conventional versions.
CODE DUP    0646 , C584 ,  NEXT, ENDCODE
CODE DROP   C136 ,         NEXT, ENDCODE
CODE !      C536 , C136 ,  NEXT, ENDCODE
CODE @      C114 ,         NEXT, ENDCODE
CODE C@     D114 , 0984 ,  NEXT, ENDCODE
CODE +      A136 ,         NEXT, ENDCODE

045A CONSTANT 'NEXT'  \ 9900 CODE for B *R10   Camel99 Forth's NEXT code

: CODE,  ( xt --)  \ Read code word from kernel, compile into target memory
    >BODY 80 CELLS  \ 128 bytes is max size we will try to compile
    BOUNDS    ( -- IPend IPstart)
    BEGIN
        DUP @ 'NEXT' <>  \ the instruction is not 'NEXT'
    WHILE
        DUP @  ( -- IP instruction)
        ,      \ compile instruction
        CELL+  \ advance IP
        2DUP < ABORT" End of code not found"
    REPEAT
    2DROP
;

: COMPILES ( <codeword> ) POSTPONE [']  POSTPONE CODE, ; IMMEDIATE

\ tiny assemblers to explain the code
HEX
: 1-,    ( n -- n') COMPILES 1-  ; \ TOS DEC,
: DUP,   COMPILES DUP  ;
: DROP,  COMPILES DROP ;

: LIT,   ( n -- )    DUP, 0204 ,  , ; \ LI R4,<n>

\ store a byte offset in odd byte of addr.
\ Addr is the location of Jump instruction
: RESOLVE ( addr offset --) 2- 2/ SWAP 1+ C! ;

\ compute offset from addr to addr' & complete the jump instruction
: <BACK   ( addr addr' -- ) TUCK -  RESOLVE ;

: ?BYTE ( c -- c)  DUP FF00 AND ABORT" Jump out of range" ;

\ compile "raw" jump instructions with no offset byte
: JMP,  ( c --) ?BYTE 1000 + , ;
: JNO,  ( c --) ?BYTE 1900 + , ;
: JNC,  ( c --) ?BYTE 1700 + , ;

\ --------[ JIT compilers for LOOPS and BRANCHING ]---------
\ When the JITS wordlist is placed 1st in the search order
\ these immediate words will run in place of their normal Forth versions.
\ These version compile machine code into the HEAP.
\ In the case of DO it "steals" the code for setting up the loop
\ from the kernel.

VOCABULARY JITS
ALSO JITS DEFINITIONS

: BEGIN    HERE >CS ; IMMEDIATE  \ push location onto control stack

\ <DO> is CODE preamble to setup return stack.
: DO  ( -- HERE)
   COMPILES <DO>   POSTPONE BEGIN
; IMMEDIATE

: LOOP
    0597 ,                   \ *RP INC,
    CS> HERE  0 JNO, <BACK   \ compute offset, compile into JNO
    COMPILES UNLOOP          \ collapse stack frame
; IMMEDIATE

: *RP+!, ( n -- )   A5C4 , ;  \ machine Forth instruction

: +LOOP
    *RP+!,            \ TOS *RP ADD,
    DROP,            \ don't need TOS value anymore
    POSTPONE LOOP    \ compile loop code
; IMMEDIATE

: I  ['] I CODE,  ;  IMMEDIATE
: J  ['] J CODE,  ;  IMMEDIATE

: AGAIN   CS> HERE 0 JMP, <BACK ; IMMEDIATE

: UNTIL
    1-,
    DROP,
    CS> HERE 0 JNC, <BACK ; IMMEDIATE

: IF    ( n -- )
    1-,       \ If tos=0, DEC will cause a carry
    DROP,
    HERE >CS 0 JNC, ; IMMEDIATE

: THEN  CS> HERE OVER - RESOLVE ; IMMEDIATE

: ELSE  HERE >CS  0 JMP,
        CS>SWAP POSTPONE THEN ; IMMEDIATE

: WHILE  ( n -- ) POSTPONE IF CS>SWAP ; IMMEDIATE

: REPEAT  POSTPONE AGAIN  POSTPONE THEN ; IMMEDIATE

\ --------------------------------------------------------------

FORTH DEFINITIONS
\ CFA of a code word contains the address of the next cell
: CODE? ( XT -- ?)  DUP @ 2- = ;

: DATA, ( xt -- ) \
    DUP
    @     \ FETCH the "executor" address
    CASE  \ compare to executor words
        ['] DOVAR    OF  >BODY   LIT, ENDOF
        ['] DOCON    OF  >BODY @ LIT, ENDOF
        ['] DOUSER @ OF  EXECUTE LIT, ENDOF
        ['] CREATE   OF  EXECUTE LIT, ENDOF
        ['] VALUE    OF  EXECUTE LIT, ENDOF

\       ['] DOCOL    OF  >BODY RECURSE  ENDOF     \ future? :-)
        TRUE ABORT" Can't optimize word"
    ENDCASE
;

: JITCOMPILE,  ( xt -- )
    DUP CODE?
    IF
       CODE,    \ compile kernel code inline
    ELSE
       DATA,   \ handle everything else
    THEN
;

\ new interpreter loop
\ 1. Executes Immediate words: BEGIN WHILE IF THEN etc.
\ 2. Steals kernel code and compiles any CODE word.
\ 3. ABORTS if you try to compile a Forth word
\ 4. Compiles literal numbers with LI instruction

: <JIT> ( -- )
    'SOURCE 2!  >IN OFF
    BEGIN
        BL WORD  DUP C@
    WHILE
        FIND ?DUP
        IF ( it's a word)
            1+ STATE @ 0= OR
            IF   EXECUTE      \ IF BEGIN etc. are all immediate
            ELSE JITCOMPILE,
            THEN
        ELSE
            COUNT NUMBER? ?ERR
            STATE @ IF LIT, THEN  \ special number compiler
        THEN
        DEPTH 0< ABORT" JIT: Underflow"
    REPEAT
    DROP
;

: JIT-COMPILER    ['] <JIT>    'IV ! ;

: JIT: ( -- JIT-xt)
    ALSO JITS         \ put JITS VOCABULARY first in search order
    CODE
    JIT-COMPILER ]
;

: ;JIT ( JIT-XT -- )
    PREVIOUS          \ restore previous search order
    FORTH-COMPILER
    NEXT,            \ compile NEXT at end of new code word
    ENDCODE
    POSTPONE [
    ?CS              \ check control flow stack
; IMMEDIATE

\ Inline JIT compiler
NEEDS REFILL FROM DSK1.REFILL

HEX
: JIT[   \ Begin Forth Assembly Code within high-level Forth
   HERE CELL+ ,            \ compile a pointer to the next cell
   HERE CELL+ ,            \ which is the CFA of the inline code
   ALSO JITS
   1 PARSE <JIT>           \ parse line and feed to JIT compiler loop
;  IMMEDIATE

: ]JIT   \ Back to high-level Forth
    0209 , HERE 2 CELLS + ,  \ LI R9,HERE+4  (move Forth IP to after NEXT,)
    NEXT,                    \ complile return to Forth interpreter
;   IMMEDIATE

HERE SWAP -
CR DECIMAL . .( bytes)

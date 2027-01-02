\ Ultimate Benchmarks
\ source: https://www.theultimatebenchmark.org/


\ Usage:
\ ' COUNTUP  20 ELAPSE TIMES  \ 1:26.26 ( TurboForth 1:19.00)

INCLUDE DSK1.ELAPSE

: TIMES ( xt count -- )
  CR ." START" CR
  0 DO
     DUP EXECUTE
  LOOP DROP
  ." END" CR
;

\ Benchmarks ...
DECIMAL
: COUNTUP
  0 BEGIN
    1 + DUP
    9999 >
  UNTIL DROP
;

: ARITHM
  0 BEGIN
    1 + DUP DUP / OVER
    * OVER + OVER -
    DROP DUP 9999 >
  UNTIL DROP
;

: sub1 ;
: sub2 sub1 sub1 ;
: sub3 sub2 sub2 ;
: sub4 sub3 sub3 ;

: nesting
 0 BEGIN
   sub4 1 + DUP 9999 >
 UNTIL DROP
;

: LOGIC
 0 BEGIN
  1 +
  DUP -1 XOR
  DUP AND
  DUP OR
  DUP XOR
  DROP
  DUP 9999 >
 UNTIL DROP
;

: STACKS
  0 BEGIN
  1 + >R DUP >R DUP >R
  R@ DROP R> DROP
  R@ DROP R> DROP
  R@      R> 9999 >
  UNTIL DROP
;

VARIABLE MEM  1000 ALLOT
: MEMORY
  0 BEGIN
    46 EMIT
    0 BEGIN
      1 + DUP DUP MEM + C!
          DUP     MEM + C@ DROP
      DUP 999 >
    UNTIL DROP
    1 + DUP 99 >
  UNTIL DROP
;

' STACKS 1 ELAPSE '
' MEMORY 1 TIMES
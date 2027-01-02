
\                                            Min:sec   Iterations
\ TI-99                  Camel99 with JIT    00:25.23  (20)
\ TI-99                  Camel99 DTC         01:00.31  (20)
\ TI-99                  TurbForth           01:19.00  (20)
\ TI-99                  Camel99 ITC         01:26.38  (20)
\ KC 85/4 U880D 1.77Mhz	KC-Forth	          01:32     (1)
\ Space Age2 MIPS1	     pForth	          01:24     (20)

\ INCLUDE DSK1.HSPRIMS  \ for DTC only
INCLUDE DSK1.ELAPSE
INCLUDE DSK1.JITII


: BENCHME ( XT N -- )
  DUP >R
  0 DO DUP EXECUTE LOOP
  CR R> . ." ITERATIONS." CR \
;

DECIMAL
: DDBENCH
     1 32767 0 DO DUP DROP LOOP DROP
;

JIT: DDBENCH2
     1 32767 0 DO DUP DROP LOOP DROP
;JIT

\ Test Usage:
\ ' DDBENCH 20 ELAPSE BENCHME  \ 1:26.38 ( TurboForth 1:19.00)
\ ' DDBENCH2 20 ELAPSE BENCHME \ 0:25.23
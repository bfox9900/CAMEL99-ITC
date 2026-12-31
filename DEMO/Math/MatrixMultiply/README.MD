## Matrix Mulitplication

I wondered how matrix multiplication could be done in Forth in a reasonably efficient way,
for a machine with a small memory footprimt. Of course in Forth I first had to decide how the language would look and then build the words to do the job.

I took the approach of making a data structure for each matrix that contains:

( address,#bytes,#rows,#cols)

The data structure points to the contents of the matrix using the DOES> words.
There are operators for the MATRIX data structure that let you get the contents of a matrix data structure ( []ROW, []COLS, []ADDR, []SIZE)  and words to []ERASE and []PRINT a matrix.

I made use of these ultra simple operators to count bytes allocated in the dictionary.
```
: [[   ( -- addr) HERE ;   \ record start of memory
: ]]   ( -- addr len) HERE OVER - ;  \ compute bytes used
```
You can study how the code works in detail in the source file, but here is the simple language doing the matrix multiplication. https://github.com/bfox9900/CAMEL99-ITC/blob/master/DEMO/Math/MatrixMultiply/MMUL.FTH

In true Forth style at this stage matrices are statically allocated.
Internally I used VALUEs to hold pointers to the arguments for MMUL.  It's not re-entrant but at the moment it doesn't need to be.

Example:
```
DECIMAL
[[  10 10 * []NEW ]]  10 10 MATRIX: XX
[[  10 10 * []NEW ]]  10 10 MATRIX: YY

\ create a product array using input matrices data
[[  XX []ROWS  YY []COLS *  []NEW ]] 10 10 MATRIX: PP

\ Usage:
XX YY PP MMUL

PP []PRINT  ( to see the result )
```


```
\ Test code

\ statically allocate arrays
DECIMAL
[[  1 , 2 , 3 ,
    4 , 5 , 6 ,
]] 3 2 MATRIX: a

[[  7 ,  8 ,
    9 , 10 ,
   11 , 12 ,
]] 2 3 MATRIX: b

\ manually create the output matrix
[[  0 , 0 ,
    0 , 0 ,  ]]  2 2 MATRIX: O

\ USAGE:
a b O MMUL

O []PRINT
[[
58 , 64 ,
139 , 154 ,
]] ok


```

CHRIN  = $FFCF
CLRCHN = $FFCC
CR     = $0D
MAX_IN = 80

; zero page
IN_LEN = $0E
IN_BUF = $10

read_line_kernel:
    jsr CLRCHN          ; ensure default keyboard/screen input
    ldx #$00
@loop:
    jsr CHRIN           ; waits for CR on first char, then yields line chars in A
    cmp #CR
    beq @done
    sta IN_BUF,x
    inx
    cpx #MAX_IN
    bcc @loop
    ; If line hit MAX_IN without CR, drain until CR or handle error
@drain:
    jsr CHRIN
    cmp #CR
    bne @drain
@done:
    stx IN_LEN
    ldy #$00            ; keep Y=0 invariant clean
    rts


; parse entry into code
;   add lint number type
;   first read to space and pass the number string to INT()
;   skip line size byte
;   loop through remaining characters parsing them into type/value sets
; set the code length
; check if line is replacing, if so get the length difference
; read the last line of the program
;   if it's lower, write the new line after
;   else, shift it by the difference



; for parsing entry
; based on numbers first character
;   set as value, base type on size
; based on symbols first character
;   1s, check for operators and assignment
;   2s, check for operators
; based on alpha first character
;   2s, check for keyword, fallback to variable
;   3s, check for keyword, fallback to label, fn, and sub
;   4s, check for keyword, fallback to label, fn, and sub
;   5+, check for keyword

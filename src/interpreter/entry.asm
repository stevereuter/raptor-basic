; kernel commands
CHRIN           = $FFCF
CLRCHN          = $FFCC
; constants
RETURN          = $0D
MAX_IN          = 80

; zero page references
IN_STATUS       = $03
IN_POS_OFFSET   = $12
IN_TYPE         = $13
IN_BYTE_PR_1    = $14
IN_BYTE_PR_2    = $16
IN_BYTE_PR_3    = $18
IN_BYTE_PR_4    = $1A
IN_CHAR_LEN     = $1C
IN_CHAR_BUF     = $1E

read_line_kernel:
    jsr CLRCHN          ; ensure default keyboard/screen input
    ldx #$00
@loop:
    jsr CHRIN           ; waits for RETURN on first char, then yields line chars in A
    cmp #RETURN
    beq @done
    sta IN_CHAR_BUF,x
    inx
    cpx #MAX_IN
    bcc @loop
    ; If line hit MAX_IN without RETURN, drain until RETURN or handle error
@drain:
    jsr CHRIN
    cmp #RETURN
    bne @drain
@done:
    stx IN_CHAR_LEN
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

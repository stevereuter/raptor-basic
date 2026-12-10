; kernel commands
CHRIN           = $FFCF
CLRCHN          = $FFCC
; constants
RETURN          = $0D
MAX_IN          = 80
; line write location
WRITE_RAM_LO   = $00
WRITE_RAM_HI   = $9F

; zero page references
WRITE_OFFSET   = $12
IN_TYPE         = $13
IN_BYTE_PR_1    = $14
IN_BYTE_PR_2    = $16
IN_BYTE_PR_3    = $18
IN_BYTE_PR_4    = $1A
IN_CHAR_LEN     = $1C
IN_CHAR_POS     = $1D
IN_CHAR_BUF     = $1E

; -------------------------- entry read line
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


parse_line_characters:
    lda #0
    sta IN_CHAR_POS         ; start scan at offset 0
    tay                     ; Y = current index in IN_CHAR_BUF
    ldx #0                  ; X = token character count

-
    cpy IN_CHAR_LEN         ; stop if we reach end of read line
    beq +
    lda IN_CHAR_BUF,y
    cmp #$20                ; space (' ')
    beq +
    cmp #$0D                ; CR / return (safety check)
    beq +
    iny
    inx
    jmp -
+
    sty IN_CHAR_POS         ; save index of delimiter (' ') or end of line
    stx RT_PARAM_1          ; token length (5 for "PRINT")
    rts

    ; determine if numbered line or immediate
    ; if line
    ;   add line number type
    ;   first read to space and pass the number string to INT()
    ;   skip line size byte, this will be updated once the line is complete
    
    ;   loop through remaining characters parsing them into type/value sets
    ; set the code length
    ; check if line is a replacement, if so get the length difference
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

; -------------------------- keyword lookup
keyword_lookup:
    lda RT_PARAM_1          ; load length
    tax                     ; set counter
    ; jump to correct length section
-
    lda (RT_PARAM_2),y      ; load character
    sta RT_TEMP             ; store for comparison
    ; load the table char
    lda sub_len_5
    ; loop through list until a match is found
    ; when final character matches, get the id and pointer
    rts

; -------------------------- 1 character subs
; -------------------------- 2 character subs
; -------------------------- 3 character subs
; -------------------------- 4 character subs
; -------------------------- 5 character subs
sub_len_5:
    .byte "print"
    .byte 100
    .word print_char
    .byte "write"
    .byte 102
    .word write_data
    .byte 0             ; end group
; -------------------------- 6 character subs

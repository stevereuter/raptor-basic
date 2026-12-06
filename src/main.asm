!src "src/zero_page.asm"

*=$0801
!byte $0c,$08,$b5,$07,$9e,$20,$32,$30,$36,$32,$00,$00,$00

; the main interpreter will need to run in a loop and hand off to following commands
; entry, will process an incoming line and either store or execute it
; link, run the link task that will stage the program fur run time
; run, will process the program from the start to the end


jmp main

main

    ; jsr read_line_kernel

    lda #0
    sta RT_PARAM_1
    lda #$04
    sta RT_PARAM_1 + 1

    lda #3
    sta (RT_PARAM_1),y
    iny
    sta (RT_PARAM_1),y
    lda #50
    iny
    sta (RT_PARAM_1),y
    iny
    sta (RT_PARAM_1),y
    iny
    sta (RT_PARAM_1),y
    iny
    sta (RT_PARAM_1),y
    iny
    sta (RT_PARAM_1),y

    lda #8
    sta RT_RTN_REF
    lda #04
    sta RT_RTN_REF + 1

    ldy #0

    jsr string_to_int

rts
; core subroutines
!src "src/primitives/parsers.asm"
!src "src/primitives/assign.asm"
!src "src/primitives/math.asm"
!src "src/primitives/compare.asm"
!src "src/subroutines/string.asm"
!src "src/subroutines/print.asm"
!src "src/interpreter/entry.asm"

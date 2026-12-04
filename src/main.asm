!src "src/zero_page.asm"

*=$0801
!byte $0c,$08,$b5,$07,$9e,$20,$32,$30,$36,$32,$00,$00,$00


jmp main

main

    jsr read_line_kernel

    lda #$0E
    sta RT_PARAM_1
    lda #$00
    sta RT_PARAM_1 + 1

    jsr print_string

rts
; core subroutines
!src "src/primitives/assign.asm"
!src "src/primitives/math.asm"
!src "src/primitives/compare.asm"
!src "src/subroutines/string.asm"
!src "src/subroutines/print.asm"
!src "src/interpreter/entry.asm"

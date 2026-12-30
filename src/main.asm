!src "src/zero_page.asm"

*=$0801
!byte $0c,$08,$b5,$07,$9e,$20,$32,$30,$36,$32,$00,$00,$00

; the main interpreter will need to run in a loop and hand off to following commands
; entry, will process an incoming line and either store or execute it
; link, run the link task that will stage the program fur run time
; run, will process the program from the start to the end


jmp main

main

    jsr read_line_kernel

rts
; core subroutines
!src "src/primitives/parsers.asm"
!src "src/primitives/assign.asm"
!src "src/primitives/math.asm"
!src "src/primitives/compare.asm"
!src "src/subroutines/string.asm"
!src "src/subroutines/print.asm"
!src "src/subroutines/memory.asm"
!src "src/interpreter/entry.asm"

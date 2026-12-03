!cpu 6502
!to "build/mmu-gal-test.prg", cbm
* = $1c01
!word basic_end
!word 10
!byte $9e
!text "7184"
!byte 0
basic_end: !word 0
!fill $1c10-*,0
entry:
    php
    sei
    lda $ff00
    sta saved_cr
    ldx #0
save_mmu:
    lda $d506,x
    sta saved_mmu,x
    inx
    cpx #5
    bne save_mmu
    ; Standard native BASIC has no CIA2 interrupt sources enabled.
    lda #$7f
    sta $dd0d
    lda $dd0d
    lda #$3e
    sta $ff00
    ldx #0
save_workspace:
    lda $e000,x
    sta workspace_backup+$000,x
    lda $e100,x
    sta workspace_backup+$100,x
    lda $e200,x
    sta workspace_backup+$200,x
    lda $e300,x
    sta workspace_backup+$300,x
    lda $e400,x
    sta workspace_backup+$400,x
    inx
    bne save_workspace
    ldx #0
copy_worker:
    lda worker_image,x
    sta $e000,x
    lda worker_image+$100,x
    sta $e100,x
    lda worker_image+$200,x
    sta $e200,x
    lda worker_image+$300,x
    sta $e300,x
    lda worker_image+$400,x
    sta $e400,x
    inx
    bne copy_worker
    lda #$0b            ; top 16 KiB shared in bank 0, bottom unshared
    sta $d506
    lda #$3e            ; bank 0 RAM, I/O visible
    sta $ff00
    jmp worker
returned:
    ldx #0
restore_workspace:
    lda workspace_backup+$000,x
    sta $e000,x
    lda workspace_backup+$100,x
    sta $e100,x
    lda workspace_backup+$200,x
    sta $e200,x
    lda workspace_backup+$300,x
    sta $e300,x
    lda workspace_backup+$400,x
    sta $e400,x
    inx
    bne restore_workspace
    ; Restore pointer highs before the lows which commit their latches.
    lda saved_mmu+2
    sta $d508
    lda saved_mmu+1
    sta $d507
    lda saved_mmu+4
    sta $d50a
    lda saved_mmu+3
    sta $d509
    lda saved_mmu
    sta $d506
    lda saved_cr
    sta $ff00
    plp
    lda #147
    jsr $ffd2
    ldx #0
heading_loop:
    lda heading,x
    beq heading_done
    jsr $ffd2
    inx
    bne heading_loop
heading_done:
    lda bank_count
    cmp #4
    beq four_banks
    cmp #2
    beq two_banks
    ldx #0
unknown_loop:
    lda unknown,x
    bne unknown_char
    rts
unknown_char:
    jsr $ffd2
    inx
    bne unknown_loop
four_banks:
    lda #'4'
    bne show_banks
two_banks:
    lda #'2'
show_banks:
    jsr $ffd2
    lda #13
    jsr $ffd2
    lda #<(records+7)
    sta read_status+1
    lda #>(records+7)
    sta read_status+2
    lda #0
    sta output_row
print_row:
    lda #'P'
    jsr $ffd2
    lda output_row
    cmp #5
    lda #'0'
    bcc print_pointer
    lda #'1'
print_pointer:
    jsr $ffd2
    lda #' '
    jsr $ffd2
    lda output_row
    cmp #5
    bcc page_index
    sbc #5
page_index:
    tax
    lda pages,x
    jsr hex
    lda #0
    sta output_bank
print_bank:
    lda #' '
    jsr $ffd2
    lda #' '
    jsr $ffd2
read_status:
    lda records+7
    cmp #$ff
    beq print_skip
    cmp #0
    beq print_ok
    lda #'F'
    jsr $ffd2
    lda #'F'
    bne print_status
print_skip:
    lda #'-'
    jsr $ffd2
    lda #'-'
    bne print_status
print_ok:
    lda #'O'
    jsr $ffd2
    lda #'K'
print_status:
    jsr $ffd2
    clc
    lda read_status+1
    adc #8
    sta read_status+1
    bcc status_advanced
    inc read_status+2
status_advanced:
    inc output_bank
    lda output_bank
    cmp #4
    bne print_bank
    lda #13
    jsr $ffd2
    inc output_row
    lda output_row
    cmp #10
    beq rows_printed
    jmp print_row
rows_printed:
    lda failures
    beq passed
    lda #'F'
    jsr $ffd2
    lda #'A'
    jsr $ffd2
    lda #'I'
    jsr $ffd2
    lda #'L'
    jsr $ffd2
    lda #' '
    jsr $ffd2
    lda failures
    jsr hex
    lda #13
    jsr $ffd2
    ldx #0
first_loop:
    lda first_text,x
    beq first_values
    jsr $ffd2
    inx
    bne first_loop
first_values:
    ldx #0
first_hex:
    lda first_failure,x
    jsr hex
    lda #' '
    jsr $ffd2
    inx
    cpx #7
    bne first_hex
    lda #13
    jsr $ffd2
    lda first_ghost
    beq finished
    ldx #0
ghost_text_loop:
    lda ghost_text,x
    beq ghost_value
    jsr $ffd2
    inx
    bne ghost_text_loop
ghost_value:
    lda first_ghost
    jsr hex
    lda #13
    jsr $ffd2
    rts
passed:
    lda bank_count
    cmp #4
    bne pass_warning
    ldx #0
pass_only:
    lda pass_text,x
    beq finished
    jsr $ffd2
    inx
    bne pass_only
pass_warning:
    ldx #0
pass_loop:
    lda pass_text_128,x
    beq finished
    jsr $ffd2
    inx
    bne pass_loop
finished:
    rts
hex:
    pha
    lsr
    lsr
    lsr
    lsr
    jsr digit
    pla
    and #15
digit:
    cmp #10
    bcc decimal
    adc #6
decimal:
    adc #'0'
    jmp $ffd2
heading: !text "C128 DUAL-MMU GAL RELOCATION TEST",13,"TOP 16K COMMON / FORWARD + FALSE SWAP",13,"P  PAGE   B0  B1  B2  B3",13,"BANKS: ",0
unknown: !text "? - BANK PROBE FAILED",13,0
pass_text: !text "PASS - ALL FOUR BANKS",13,0
pass_text_128: !text "PASS - BANKS 0/1 ONLY",13,"2 BANKS CANNOT QUALIFY UPPER BANK LOGIC",13,0
first_text: !text "FIRST P PG BK R-EXP/GOT W-EXP/GOT",13,0
ghost_text: !text "COMMON C05A EXPECT 70 GOT ",0
pages: !byte $30,$40,$60,$80,$a0
saved_cr: !byte 0
saved_mmu: !fill 5,0
output_row: !byte 0
output_bank: !byte 0
bank_count: !byte 0
failures: !byte 0
first_failure: !fill 7,0
first_ghost: !byte 0
; Ten rows x four banks x eight bytes. Results cross an index-page boundary.
records: !fill 10*4*8,$ff
worker_image:
!pseudopc $e000 {
worker:
    ldx #0
    lda #$ff
clear_records:
    sta records,x
    inx
    bne clear_records
clear_record_tail:
    sta records+256,x
    inx
    cpx #64
    bne clear_record_tail
    lda #0
    sta $d508
    sta $d507
    sta $d50a
    lda #1
    sta $d509
    lda #0
    sta failures
    sta first_ghost
    sta pointer_kind
    sta page_index_work
    sta record_offset
    sta record_offset+1
    ; Preserve and classify direct tags at physical $605A.
    ldx #0
save_tags:
    jsr direct_read_tag
    sta original_tags,x
    inx
    cpx #4
    bne save_tags
    ldx #0
write_tags:
    txa
    ora #$a0
    jsr direct_write_tag
    inx
    cpx #4
    bne write_tags
    lda #4
    sta bank_count
    ldx #0
check_tags:
    jsr direct_read_tag
    sta observed_tags,x
    inx
    cpx #4
    bne check_tags
    lda observed_tags
    cmp #$a0
    bne check_mirror
    lda observed_tags+1
    cmp #$a1
    beq restore_tags_start
    bne bad_topology
check_mirror:
    cmp #$a2
    bne bad_topology
    lda observed_tags+1
    cmp #$a3
    bne bad_topology
    lda #2
    sta bank_count
    bne restore_tags_start
bad_topology:
    lda #0
    sta bank_count
restore_tags_start:
    ldx #0
restore_tags:
    lda original_tags,x
    jsr direct_write_tag
    inx
    cpx #4
    bne restore_tags
    lda observed_tags+2
    cmp #$a2
    bne topology_bad
    lda observed_tags+3
    cmp #$a3
    bne topology_bad
    lda bank_count
    bne next_page
topology_bad:
    lda #0
    sta bank_count
    jmp worker_done
next_page:
    ldx page_index_work
    lda pages,x
    sta target_read+2
    sta target_write+2
    sta target_page
    lda pointer_kind
    sta source_read+2
    sta source_write+2
    sta base_read+2
    sta base_write+2
    lda #0
    sta test_bank
next_case:
    ; Save all possible destination banks, including unintended writes.
    ldx #0
save_cells:
    jsr direct_read_target
    sta target_saved,x
    jsr direct_read_base
    sta base_saved,x
    inx
    cpx bank_count
    bne save_cells
    ldx test_bank
    txa
    eor #$a5
    sta expected_read
    jsr direct_write_target
    lda test_bank
    eor #$5a
    sta expected_write
    ; Patch operand high byte for P0/P1 without using zero page or stack.
    lda pointer_kind
    asl
    clc
    adc #$07
    sta set_ghost_page+1
    sta reset_ghost_page+1
    sta set_page+1
    sta reset_page+1
    clc
    adc #1
    sta set_ghost_bank+1
    sta reset_ghost_bank+1
    sta set_bank+1
    sta reset_bank+1
    lda test_bank
set_bank: sta $d508
    lda target_page
set_page: sta $d507
source_read: lda $005a
    sta actual_read
    lda expected_write
source_write: sta $005a
    lda #0
reset_bank: sta $d508
    lda pointer_kind
reset_page: sta $d507
    ldx test_bank
    jsr direct_read_target
    sta actual_write
    jsr ghost_test
    lda #0
    sta case_failed
    lda actual_read
    cmp expected_read
    bne case_bad
    lda actual_write
    cmp expected_write
    bne case_bad
    lda ghost_actual
    beq restore_cells_start
    cmp #$70
    beq restore_cells_start
case_bad:
    inc failures
    inc case_failed
restore_cells_start:
    ldx #0
restore_cells:
    lda target_saved,x
    jsr direct_write_target
    lda base_saved,x
    jsr direct_write_base
    inx
    cpx bank_count
    bne restore_cells
    ; Record results in bank 0. No indirect addressing through zero page.
    clc
    lda #<records
    adc record_offset
    sta record_store+1
    lda #>records
    adc record_offset+1
    sta record_store+2
    ldx #0
store_record:
    lda pointer_kind,x
record_store: sta records,x
    inx
    cpx #8
    bne store_record
    lda case_failed
    beq advance_case
    lda failures
    cmp #1
    bne advance_case
    lda ghost_actual
    sta first_ghost
    ldx #0
save_first:
    lda pointer_kind,x
    sta first_failure,x
    inx
    cpx #7
    bne save_first
advance_case:
    clc
    lda record_offset
    adc #8
    sta record_offset
    bcc record_advanced
    inc record_offset+1
record_advanced:
    inc test_bank
    lda test_bank
    cmp bank_count
    beq page_done
    jmp next_case
page_done:
    ; Leave skipped bank records as FF; each screen row has four slots.
    lda bank_count
    cmp #4
    beq row_done
    clc
    lda record_offset
    adc #16
    sta record_offset
    bcc row_done
    inc record_offset+1
row_done:
    inc page_index_work
    lda page_index_work
    cmp #5
    beq pointer_done
    jmp next_page
pointer_done:
    lda #0
    sta page_index_work
    inc pointer_kind
    lda pointer_kind
    cmp #2
    beq worker_done
    jmp next_page
worker_done:
    lda #$3e
    sta $ff00
    jmp returned
; Test the secondary MMU's false reverse match at $C0 when P0L/P1L=$80.
; All four physical C05A cells are saved via a relocation to page C0,
; whose bits 6/7 agree and are therefore identical in both GAL versions.
ghost_test:
    lda #0
    sta ghost_actual
    lda target_page
    cmp #$80
    bne ghost_return
    ldx #0
ghost_save:
    jsr ghost_read_cell
    sta ghost_saved,x
    txa
    ora #$70
    jsr ghost_write_cell
    inx
    cpx bank_count
    bne ghost_save
    ldx test_bank
    jsr select_bank
    sta ghost_cr
    lda test_bank
set_ghost_bank: sta $d508
    lda #$80
set_ghost_page: sta $d507
    lda ghost_cr
    sta $ff00
    lda $c05a
    sta ghost_actual
    lda #$3e
    sta $ff00
    lda #0
reset_ghost_bank: sta $d508
    lda pointer_kind
reset_ghost_page: sta $d507
    ldx #0
ghost_restore:
    lda ghost_saved,x
    jsr ghost_write_cell
    inx
    cpx bank_count
    bne ghost_restore
ghost_return:
    rts
ghost_read_cell:
    stx $d50a
    lda #$c0
    sta $d509
    lda $015a
    sta transfer
    lda #0
    sta $d50a
    lda #1
    sta $d509
    lda transfer
    rts
ghost_write_cell:
    sta transfer
    stx $d50a
    lda #$c0
    sta $d509
    lda transfer
    sta $015a
    lda #0
    sta $d50a
    lda #1
    sta $d509
    rts
; All helpers restore bank 0 before RTS. X and Y survive.
direct_read_tag:
    lda #$60
    sta target_read+2
    jsr direct_read_target
    rts
direct_write_tag:
    pha
    lda #$60
    sta target_write+2
    pla
    jmp direct_write_target
select_bank:
    txa
    lsr
    ror
    ror
    and #$c0
    ora #$3e
    rts
direct_read_target:
    jsr select_bank
    sta $ff00
target_read: lda $605a
    sta transfer
    lda #$3e
    sta $ff00
    lda transfer
    rts
direct_write_target:
    sta transfer
    jsr select_bank
    sta $ff00
    lda transfer
target_write: sta $605a
    lda #$3e
    sta $ff00
    rts
direct_read_base:
    jsr select_bank
    sta $ff00
base_read: lda $005a
    sta transfer
    lda #$3e
    sta $ff00
    lda transfer
    rts
direct_write_base:
    sta transfer
    jsr select_bank
    sta $ff00
    lda transfer
base_write: sta $005a
    lda #$3e
    sta $ff00
    rts
; Record layout must match the eight bytes copied above.
pointer_kind: !byte 0
target_page: !byte 0
test_bank: !byte 0
expected_read: !byte 0
actual_read: !byte 0
expected_write: !byte 0
actual_write: !byte 0
case_failed: !byte 0
page_index_work: !byte 0
record_offset: !word 0
transfer: !byte 0
original_tags: !fill 4,0
observed_tags: !fill 4,0
target_saved: !fill 4,0
base_saved: !fill 4,0
ghost_saved: !fill 4,0
ghost_actual: !byte 0
ghost_cr: !byte 0
worker_end:
!if worker_end > $e500 { !error "worker exceeds copy window" }
}
!fill $500-(*-worker_image),0

workspace_backup: !fill $500,0

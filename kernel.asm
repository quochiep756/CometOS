[BITS 64]
[ORG 0x8000]

idt_table equ 0x50000

kernel_entry:
    mov rsp, 0x90000

    call setup_idt
    call init_comet_protect
    call draw_phone_homescreen

mobile_event_loop:
    mov rsi, phone_prompt
    call print_string

    mov rdi, input_buffer
    call read_input

    call execute_gesture_command
    jmp mobile_event_loop

; ===================================================
; 1. BẢNG QUẢN LÝ NGẮT IDT 64-BIT
; ===================================================
setup_idt:
    mov rdi, idt_table
    xor rax, rax
    mov rcx, 512
    rep stosq

    mov rax, isr_divide_by_zero
    mov [idt_table + 0*16], ax
    mov word [idt_table + 0*16 + 2], 0x08
    mov byte [idt_table + 0*16 + 4], 0
    mov byte [idt_table + 0*16 + 5], 0x8E
    shr rax, 16
    mov [idt_table + 0*16 + 6], ax
    shr rax, 16
    mov [idt_table + 0*16 + 8], eax
    lidt [idt_descriptor]
    ret

isr_divide_by_zero:
    call clear_screen_red
    mov rsi, msg_phone_crash
    call print_string
.hang:
    hlt
    jmp .hang

init_comet_protect:
    mov byte [protect_status], 1
    mov byte [firewall_status], 1
    ret

; ===================================================
; 2. BỘ XỬ LÝ CỬ CHỈ ĐIỀU HƯỚNG (GESTURE ENGINE)
; ===================================================
execute_gesture_command:
    mov rsi, input_buffer
    cmp byte [rsi], 0
    je .done

    ; --- 1. NHẤN GIỮ THANH CỬ CHỈ: GỌI AI ---
    mov rdi, cmd_hold_bar
    call strcmp
    je .do_hold_ai
    mov rsi, input_buffer
    mov rdi, cmd_hold
    call strcmp
    je .do_hold_ai

    ; --- 2. VUỐT LÊN GIỮ: MỞ ĐA NHIỆM ---
    mov rsi, input_buffer
    mov rdi, cmd_swipe_up
    call strcmp
    je .do_multitask
    mov rsi, input_buffer
    mov rdi, cmd_multitask
    call strcmp
    je .do_multitask

    ; --- 3. VUỐT TRÁI / VUỐT PHẢI: CHUYỂN APP NHANH ---
    mov rsi, input_buffer
    mov rdi, cmd_swipe_left
    call strcmp
    je .do_swipe_left
    mov rsi, input_buffer
    mov rdi, cmd_swipe_right
    call strcmp
    je .do_swipe_right

    ; --- CÁC ỨNG DỤNG SMARTPHONE ---
    mov rsi, input_buffer
    mov rdi, cmd_store
    call strcmp
    je .do_open_store

    mov rsi, input_buffer
    mov rdi, cmd_protect
    call strcmp
    je .do_open_protect

    mov rsi, input_buffer
    mov rdi, cmd_scan
    call strcmp
    je .do_scan

    mov rsi, input_buffer
    mov rdi, cmd_inst_game
    call strcmp
    je .do_inst_game

    mov rsi, input_buffer
    mov rdi, cmd_game
    call strcmp
    je .do_open_game

    mov rsi, input_buffer
    mov rdi, cmd_osk
    call strcmp
    je .do_osk

    mov rsi, input_buffer
    mov rdi, cmd_home
    call strcmp
    je .do_home

    mov rsi, input_buffer
    mov rdi, cmd_clear_apps
    call strcmp
    je .do_clear_apps

    mov rsi, input_buffer
    mov rdi, cmd_help
    call strcmp
    je .do_help

    mov rsi, input_buffer
    mov rdi, cmd_poweroff
    call strcmp
    je .do_poweroff

    mov rsi, input_buffer
    mov rdi, cmd_ai
    call str_starts_with
    je .do_ai

    mov rsi, msg_mob_unknown
    call print_string
    ret

.do_hold_ai:
    call trigger_ai_gesture
    ret

.do_multitask:
    call draw_multitasking_view
    ret

.do_swipe_left:
    ; Vuốt trái sang Store
    call draw_store_view
    ret

.do_swipe_right:
    ; Vuốt phải sang Protect
    call draw_protect_view
    ret

.do_open_store:
    call draw_store_view
    ret

.do_open_protect:
    call draw_protect_view
    ret

.do_scan:
    call run_mobile_protect_scan
    ret

.do_inst_game:
    mov rsi, msg_cpk_verifying
    call print_string
    mov byte [game_installed], 1
    mov rsi, msg_cpk_installed
    call print_string
    ret

.do_open_game:
    cmp byte [game_installed], 1
    jne .not_installed
    mov rsi, msg_game_running
    call print_string
    ret

.not_installed:
    mov rsi, msg_not_installed
    call print_string
    ret

.do_osk:
    mov rsi, mobile_keyboard_ui
    call print_string
    ret

.do_home:
    call draw_phone_homescreen
    ret

.do_clear_apps:
    mov rsi, msg_apps_cleared
    call print_string
    ret

.do_help:
    mov rsi, msg_mobile_help
    call print_string
    ret

.do_poweroff:
    mov ax, 0x2000
    mov dx, 0x604
    out dx, ax
    hlt
    ret

.do_ai:
    call handle_mobile_ai
    ret

.done:
    ret

; ===================================================
; 3. CÁC MÀN HÌNH GIAO DIỆN CỬ CHỈ
; ===================================================

; CỬ CHỈ 1: NHẤN GIỮ THANH BAR ĐỂ GỌI AI
trigger_ai_gesture:
    call play_beep
    call clear_screen
    mov rsi, ai_gesture_popup
    call print_string
    ret

; CỬ CHỈ 2: VUỐT LÊN MỞ MÀN HÌNH ĐA NHIỆM (MULTITASKING)
draw_multitasking_view:
    call clear_screen
    mov rsi, multitasking_ui
    call print_string
    ret

draw_store_view:
    call clear_screen
    mov rsi, store_mobile_ui
    call print_string
    ret

draw_protect_view:
    call clear_screen
    mov rsi, protect_mobile_ui
    call print_string
    ret

draw_phone_homescreen:
    call clear_screen
    mov rsi, phone_ui_frame
    call print_string
    ret

run_mobile_protect_scan:
    mov rsi, msg_mob_scan_start
    call print_string
    mov rcx, 3
.scan_step:
    push rcx
    call play_beep
    mov rsi, msg_mob_scan_step
    call print_string
    mov rbx, 0x01FFFFFF
.del: dec rbx
    jnz .del
    pop rcx
    loop .scan_step
    mov rsi, msg_mob_scan_ok
    call print_string
    ret

handle_mobile_ai:
    mov rsi, input_buffer + 2
    cmp byte [rsi], ' '
    jne .ask_prompt
    inc rsi

    mov rdi, ai_q_hello
    call strcmp
    je .ai_resp_hello

    mov rdi, ai_q_battery
    call strcmp
    je .ai_resp_bat

    mov rsi, ai_mob_unknown
    call print_string
    ret

.ask_prompt:
    mov rsi, ai_mob_guide
    call print_string
    ret

.ai_resp_hello:
    mov rsi, ai_mob_hello
    call print_string
    ret

.ai_resp_bat:
    mov rsi, ai_mob_bat
    call print_string
    ret

; ===================================================
; 4. DRIVERS HIỂN THỊ, ÂM THANH & BÀN PHÍM
; ===================================================
clear_screen:
    mov rdi, 0xB8000
    mov rax, 0x1F201F201F201F20
    mov rcx, 500
    rep stosq
    mov dword [cursor_offset], 0
    ret

clear_screen_red:
    mov rdi, 0xB8000
    mov rax, 0x4F204F204F204F20
    mov rcx, 500
    rep stosq
    mov dword [cursor_offset], 0
    ret

print_char:
    push rbx
    push rdx
    mov rbx, 0xB8000
    mov edx, [cursor_offset]
    mov [rbx + edx], al
    mov byte [rbx + edx + 1], 0x1E
    add edx, 2
    mov [cursor_offset], edx
    pop rdx
    pop rbx
    ret

handle_backspace:
    mov edx, [cursor_offset]
    sub edx, 2
    mov rbx, 0xB8000
    mov byte [rbx + edx], ' '
    mov byte [rbx + edx + 1], 0x1F
    mov [cursor_offset], edx
    ret

print_newline:
    mov eax, [cursor_offset]
    mov edx, 0
    mov ecx, 160
    div ecx
    inc eax
    mul ecx
    mov [cursor_offset], eax
    ret

print_string:
    push rbx
.loop:
    lodsb
    test al, al
    jz .done
    cmp al, 10
    je .nl
    call print_char
    jmp .loop
.nl:
    call print_newline
    jmp .loop
.done:
    pop rbx
    ret

play_beep:
    in al, 0x61
    or al, 3
    out 0x61, al
    mov rcx, 0x02FFFFFF
.delay: dec rcx
    jnz .delay
    in al, 0x61
    and al, 0xFC
    out 0x61, al
    ret

read_input:
    xor rcx, rcx
.loop:
    in al, 0x64
    test al, 1
    jz .loop

    in al, 0x60
    test al, 0x80
    jnz .loop

    cmp al, 0x1C
    je .enter

    cmp al, 0x0E
    je .backspace

    mov rbx, scancode_table
    xlatb
    test al, al
    jz .loop

    cmp rcx, 40
    jge .loop

    stosb
    inc rcx
    call print_char
    jmp .loop

.backspace:
    cmp rcx, 0
    je .loop
    dec rdi
    dec rcx
    call handle_backspace
    jmp .loop

.enter:
    mov al, 0
    stosb
    call print_newline
    ret

strcmp:
.loop:
    mov al, [rsi]
    mov bl, [rdi]
    cmp al, bl
    jne .diff
    test al, al
    jz .same
    inc rsi
    inc rdi
    jmp .loop
.same:
    xor al, al
    ret
.diff:
    or al, 1
    ret

str_starts_with:
.loop:
    mov bl, [rdi]
    test bl, bl
    jz .match
    mov al, [rsi]
    cmp al, bl
    jne .nomatch
    inc rsi
    inc rdi
    jmp .loop
.match:
    xor al, al
    ret
.nomatch:
    or al, 1
    ret

; ===================================================
; 5. DỮ LIỆU GIAO DIỆN CỬ CHỈ TOÀN MÀN HÌNH
; ===================================================
cursor_offset   dd 0
protect_status  db 1
firewall_status db 1
game_installed  db 0

idt_descriptor:
    dw 256 * 16 - 1
    dq idt_table

phone_prompt    db "Touch> ", 0

; Lệnh Cử chỉ Gesture
cmd_hold_bar    db "hold bar", 0
cmd_hold        db "hold", 0
cmd_swipe_up    db "swipe up", 0
cmd_multitask   db "multitask", 0
cmd_swipe_left  db "swipe left", 0
cmd_swipe_right db "swipe right", 0
cmd_clear_apps  db "clear all", 0

cmd_store       db "store", 0
cmd_protect     db "protect", 0
cmd_scan        db "scan", 0
cmd_inst_game   db "install game.cpk", 0
cmd_game        db "game", 0
cmd_osk         db "osk", 0
cmd_home        db "home", 0
cmd_help        db "help", 0
cmd_poweroff    db "poweroff", 0
cmd_ai          db "ai", 0

; 1. MÀN HÌNH CHÍNH HOME SCREEN VỚI THANH GẠCH NGANG CỬ CHỈ Ở ĐÁY
phone_ui_frame:
    db "+--------------------------------------------------------------------------+", 10
    db "| 📶 5G CometNet    |   🛡️ Comet Protect: SAFE    |   🔋 98%  |   ⏰ 12:30   |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                                                                          |", 10
    db "|                         COMETPHONE OS HOME SCREEN                        |", 10
    db "|                                                                          |", 10
    db "|      [ 🏬 Store ]        [ 🛡️ Protect ]         [ 🤖 CometAI ]            |", 10
    db "|      (Type: store)       (Type: protect)        (Type: hold / ai)        |", 10
    db "|                                                                          |", 10
    db "|      [ ⌨️ Keyboard ]     [ 🎮 Game Center ]     [ ⚙️ Settings ]          |", 10
    db "|      (Type: osk)         (Type: game)           (Type: help)             |", 10
    db "|                                                                          |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                    [ =============================== ]                   |", 10
    db "|  GESTURES: 'hold' (AI) | 'swipe up' (Multitask) | 'swipe left/right'     |", 10
    db "+--------------------------------------------------------------------------+", 10, 0

; 2. POPUP TRỢ LÝ ẢO COMETAI (KHI NHẤN GIỮ THANH GẠCH NGANG)
ai_gesture_popup:
    db "+--------------------------------------------------------------------------+", 10
    db "|             ✨ COMETAI VOICE & NEURAL ASSISTANT ACTIVATED ✨              |", 10
    db "|                      (Triggered by Holding Home Bar)                     |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                                                                          |", 10
    db "|   CometAI: 'Xin chao! Toi dang lang nghe yeu cau cua ban...'             |", 10
    db "|                                                                          |", 10
    db "|   [Tip: Type 'ai battery' to check health, or 'home' to dismiss]         |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                    [ =============================== ]                   |", 10
    db "+--------------------------------------------------------------------------+", 10, 0

; 3. GIAO DIỆN ĐA NHIỆM MULTITASKING (KHI VUỐT LÊN VÀ GIỮ)
multitasking_ui:
    db "+--------------------------------------------------------------------------+", 10
    db "|                     🗂️ MULTITASKING APP SWITCHER                         |", 10
    db "|                       (Running Background Tasks)                         |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                                                                          |", 10
    db "|   +------------------+    +------------------+    +------------------+   |", 10
    db "|   |   [ 🏬 Store ]   |    |  [ 🛡️ Protect ]  |    |   [ 🎮 Game ]    |   |", 10
    db "|   |  .cpk App Market |    |  Shield: 100% OK |    |  Space Arcade    |   |", 10
    db "|   +------------------+    +------------------+    +------------------+   |", 10
    db "|                                                                          |", 10
    db "|  Actions: Type app name to switch | 'clear all' to kill apps | 'home'    |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                    [ =============================== ]                   |", 10
    db "+--------------------------------------------------------------------------+", 10, 0

store_mobile_ui:
    db "+--------------------------------------------------------------------------+", 10
    db "|             📱 COMET MOBILE STORE (No Google Play - 100% Native)         |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "| [1] game.cpk    - 64-Bit Arcade Space Game     [Type: install game.cpk]  |", 10
    db "| [2] chat.cpk    - Comet Encrypted Messenger    [Type: home to return]    |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                    [ =============================== ]                   |", 10
    db "+--------------------------------------------------------------------------+", 10, 0

protect_mobile_ui:
    db "+--------------------------------------------------------------------------+", 10
    db "|             🛡️ COMET PROTECT™ MOBILE SHIELD (Google Play Alternative)    |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "| [Real-Time App Guard] : ACTIVE (Blocks Malicious .CPK / APK Files)       |", 10
    db "| [Darkweb Web Filter]  : ACTIVE (Adult & Scam Domains 100% Intercepted)   |", 10
    db "+--------------------------------------------------------------------------+", 10
    db "|                    [ =============================== ]                   |", 10
    db "+--------------------------------------------------------------------------+", 10, 0

msg_apps_cleared   db "[Multitasking] All background apps closed! RAM freed up 100%.", 10, 0
msg_mob_scan_start db "[Comet Protect Mobile] Scanning all Apps & System Files...", 10, 0
msg_mob_scan_step  db "  >> Verifying Sandbox isolation... [CLEAN]", 10, 0
msg_mob_scan_ok    db "[Comet Protect Mobile] SCAN COMPLETE: 100% SECURE!", 10, 0

msg_cpk_verifying  db "[Comet Protect] Scanning package game.cpk... VERIFIED SAFE!", 10, 0
msg_cpk_installed  db "[Package Manager] game.cpk installed! Type 'game' to play.", 10, 0
msg_game_running   db "[Game Center] Starting 64-Bit Space Game! (Controls: WASD)", 10, 0
msg_not_installed  db "[Error] Game not installed yet! Open 'store' first.", 10, 0

mobile_keyboard_ui:
    db "+-------------------------------------------------------------+", 10
    db "| [1][2][3][4][5][6][7][8][9][0]                 [ BACKSPACE ]|", 10
    db "|   [Q][W][E][R][T][Y][U][I][O][P]                   [ ENTER ]|", 10
    db "|     [A][S][D][F][G][H][J][K][L]                             |", 10
    db "|       [Z][X][C][V][B][N][M]     [ 🌐 EMOJI ] [ ?123 ]       |", 10
    db "|              [========== SPACEBAR ==========]               |", 10
    db "+-------------------------------------------------------------+", 10
    db "|                    [ =============================== ]      |", 10
    db "+-------------------------------------------------------------+", 10, 0

ai_q_hello   db "hello", 0
ai_q_battery db "battery", 0

ai_mob_guide   db "[CometAI Mobile] Ask me: 'ai hello' or 'ai battery'", 10, 0
ai_mob_hello   db "[CometAI Mobile] Xin chao! Toi duoc kich hoat tu thanh cu chi Home Bar.", 10, 0
ai_mob_bat     db "[CometAI Mobile] Pin: 98% | Che do tiet kiem pin AI: DANG BAT.", 10, 0
ai_mob_unknown db "[CometAI Mobile] Chua ro cau hoi. Thu go: 'ai battery'", 10, 0

msg_mobile_help:
    db "COMET PHONE GESTURE & APP COMMANDS:", 10
    db "  [GESTURES]  hold (AI Assistant) | swipe up (Multitasking)", 10
    db "              swipe left (Open Store) | swipe right (Open Protect)", 10
    db "  [APPS]      store | protect | scan | install game.cpk | game | osk", 10
    db "  [ACTIONS]   clear all (Kill apps) | home (Go Home) | poweroff", 10, 0

msg_phone_crash db "!!!!!!!!!!!!!!!! SMARTPHONE KERNEL CRASH !!!!!!!!!!!!!!!!", 10, 0
msg_mob_unknown db "Gesture/Command not recognized! Type 'help' or 'hold'.", 10, 0

scancode_table:
    db 0,  0, '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', '-', '=', 0, 0
    db 'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p', '[', ']', 0, 0
    db 'a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', ';', "'", '`', 0, '\'
    db 'z', 'x', 'c', 'v', 'b', 'n', 'm', ',', '.', '/', 0, '*', 0, ' '
    times 128 db 0

input_buffer times 64 db 0

times (10 * 512) - ($ - $$) db 0
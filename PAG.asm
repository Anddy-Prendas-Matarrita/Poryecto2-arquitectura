; ============================================================
;  Joe Sandoval Díaz - Mapa + Jugador con WASD continuo
;  8086 (TASM), modo EGA 640x350 (AX=0010h)
;  - Transparencia: 'F' en Quieto.txt
;  - Saltos de línea en mapas/sprites: '@' ; fin: '%'
; ============================================================

.MODEL small
.STACK 1024

; ---------- Constantes ----------
RES_X_PANT    EQU 640
RES_Y_PANT    EQU 350
TAM_W_IMG     EQU 640
TAM_H_IMG     EQU 520
MARGEN_IZQ    EQU (RES_X_PANT - TAM_W_IMG)/2
MARGEN_SUP    EQU 0
TAM_BLOQUE    EQU 4096

PASO          EQU 6       ; píxeles por “paso”
DELAY_TICKS   EQU 50    ; ~sensación de suavidad (ajusta a gusto)

; ---------- Archivos ----------
.DATA
NomMapa      db 'nMap.txt',0
NomJugador   db 'Quieto.txt',0

; ---------- Variables ----------
ID_MAPA      dw 0
ID_JUG       dw 0
buf_data     db TAM_BLOQUE dup(?)
Cont_Bytes   dw 0
IndiceBuf    dw 0
BanderaFin   db 0

Coord_X      dw 0
Coord_Y      dw 0

PlayerX      dw 100
PlayerY      dw 100

MsjErrAbrir  db 'no abrio',13,10,'$'
MsjErrLeer   db 'error lectura',13,10,'$'

.CODE

; ---------- Video ----------
ActivarVideo PROC
    mov ax, 0010h
    int 10h
    ret
ActivarVideo ENDP

DesactivarVideo PROC
    mov ax, 0003h
    int 10h
    ret
DesactivarVideo ENDP

; ---------- Delay sencillo ----------
Delay PROC
    push cx
    mov cx, DELAY_TICKS
@@lp: loop @@lp
    pop cx
    ret
Delay ENDP

; ---------- Entrada ----------
TeclaDisponible PROC
    mov ah, 01h
    int 16h          ; ZF=1 si no hay tecla
    ret
TeclaDisponible ENDP

LeerTecla PROC
    mov ah, 00h
    int 16h          ; AL=ASCII, AH=scan
    ret
LeerTecla ENDP

; ---------- Archivos ----------
AbrirLectura PROC     ; DX = offset nombre
    mov ax, 3D00h
    int 21h
    ret
AbrirLectura ENDP

Leer_Bloque PROC      ; BX = handle
    mov dx, OFFSET buf_data
    mov cx, TAM_BLOQUE
    mov ah, 3Fh
    int 21h
    jc leer_error
    mov Cont_Bytes, ax
    xor ax, ax
    mov IndiceBuf, ax
    ret
leer_error:
    mov Cont_Bytes, 0
    xor ax, ax
    mov IndiceBuf, ax
    lea dx, MsjErrLeer
    mov ah, 09h
    int 21h
    ret
Leer_Bloque ENDP

Cerrar PROC           ; BX = handle
    mov ah, 3Eh
    int 21h
    ret
Cerrar ENDP

; ---------- Coordenadas ----------
Reset_Coord PROC
    xor ax, ax
    mov Coord_X, ax
    mov Coord_Y, ax
    ret
Reset_Coord ENDP

Siguiente_Linea PROC
    inc word ptr Coord_Y
    xor ax, ax
    mov Coord_X, ax
    ret
Siguiente_Linea ENDP

; ---------- Dibujo ----------
Dibujar_Punto PROC
    push bx
    push cx
    push dx
    mov cx, Coord_X
    add cx, MARGEN_IZQ
    mov dx, Coord_Y
    add dx, MARGEN_SUP
    cmp cx, RES_X_PANT
    jae corto
    cmp dx, RES_Y_PANT
    jae corto
    mov ah, 0Ch
    xor bh, bh
    int 10h
corto:
    pop dx
    pop cx
    pop bx
    ret
Dibujar_Punto ENDP

Dibujar_Punto_Jugador PROC
    push bx
    push cx
    push dx
    mov cx, Coord_X
    add cx, PlayerX
    add cx, MARGEN_IZQ
    mov dx, Coord_Y
    add dx, PlayerY
    cmp cx, RES_X_PANT
    jae out
    cmp dx, RES_Y_PANT
    jae out
    mov ah, 0Ch
    xor bh, bh
    int 10h
out:
    pop dx
    pop cx
    pop bx
    ret
Dibujar_Punto_Jugador ENDP

; ---------- HEX a número ----------
Decodificar_Hex PROC
    cmp al,'0'   ; '0'..'9'
    jb no_hex
    cmp al,'9'
    jbe dig
    cmp al,'A'   ; 'A'..'F'
    jb chk_min
    cmp al,'F'
    jbe may
chk_min:         ; 'a'..'f'
    cmp al,'a'
    jb no_hex
    cmp al,'f'
    ja  no_hex
    sub al,'a'
    add al,10
    clc
    ret
dig:
    sub al,'0'
    clc
    ret
may:
    sub al,'A'
    add al,10
    clc
    ret
no_hex:
    stc
    ret
Decodificar_Hex ENDP

; ---------- Mapa ----------
ProcesarMapa PROC
leer_byte:
    mov bx, IndiceBuf
    cmp bx, Cont_Bytes
    jae fin_mapa
    mov si, bx
    mov al, [buf_data+si]
    inc bx
    mov IndiceBuf, bx

    mov dl, al
    call Decodificar_Hex
    jnc color

    mov al, dl
    cmp al,'&'
    je  fin_mapa
    cmp al,'$'
    je  salto
    cmp al,13
    je  leer_byte
    cmp al,10
    je  leer_byte
    jmp leer_byte

color:
    call Dibujar_Punto
    inc Coord_X
    jmp leer_byte

salto:
    call Siguiente_Linea
    jmp leer_byte

fin_mapa:
    ret
ProcesarMapa ENDP

; ---------- Jugador ----------
Dibujar_Jugador PROC
    mov dx, OFFSET NomJugador
    call AbrirLectura
    jc finJ
    mov ID_JUG, ax
    call Reset_Coord
loopJ:
    mov bx, ID_JUG
    call Leer_Bloque
    cmp Cont_Bytes, 0
    je cerrarJ
    mov bx, IndiceBuf
nextC:
    cmp bx, Cont_Bytes
    jae loopJ
    mov si, bx
    mov al, [buf_data+si]
    inc bx
    mov IndiceBuf, bx

    cmp al, '%'
    je cerrarJ
    cmp al, '@'
    je nueva
    cmp al, 13
    je nextC
    cmp al, 10
    je nextC

    ; Transparencia: ignorar 'F'
    cmp al, 'F'
    je skip

    push ax
    call Decodificar_Hex
    jc  pop_skip
    call Dibujar_Punto_Jugador
pop_skip:
    pop ax
skip:
    inc Coord_X
    jmp nextC

nueva:
    call Siguiente_Linea
    jmp nextC

cerrarJ:
    mov bx, ID_JUG
    call Cerrar
finJ:
    ret
Dibujar_Jugador ENDP

; ---------- Redibujar todo ----------
RedibujarTodo PROC
    mov dx, OFFSET NomMapa
    call AbrirLectura
    jc endR
    mov ID_MAPA, ax
    call Reset_Coord
loopM:
    mov bx, ID_MAPA
    call Leer_Bloque
    cmp Cont_Bytes, 0
    je cerrarM
    call ProcesarMapa
    jmp loopM
cerrarM:
    mov bx, ID_MAPA
    call Cerrar
    call Dibujar_Jugador
endR:
    ret
RedibujarTodo ENDP

; ---------- MAIN ----------
main PROC
    mov ax, @data
    mov ds, ax

    call ActivarVideo
    call RedibujarTodo

mainLoop:
    ; si no hay tecla, sigue comprobando
    call TeclaDisponible
    jz mainLoop

    ; leer tecla (ASCII en AL)
    call LeerTecla

    cmp al, 27       ; ESC
    je  salir
    cmp al,'q'
    je  salir
    cmp al,'Q'
    je  salir

    ; WASD (con CapsLock o Shift)
    cmp al,'a'
    je  izq
    cmp al,'A'
    je  izq
    cmp al,'d'
    je  der
    cmp al,'D'
    je  der
    cmp al,'w'
    je  arr
    cmp al,'W'
    je  arr
    cmp al,'s'
    je  aba
    cmp al,'S'
    je  aba

    jmp mainLoop

; --- movimientos (sin topes artificiales) ---
izq:
    mov ax, PlayerX
    sub ax, PASO
    ; sin límite: el BIOS clipea
    mov PlayerX, ax
    call RedibujarTodo
    call Delay
    jmp mainLoop

der:
    mov ax, PlayerX
    add ax, PASO
    mov PlayerX, ax
    call RedibujarTodo
    call Delay
    jmp mainLoop

arr:
    mov ax, PlayerY
    sub ax, PASO
    mov PlayerY, ax
    call RedibujarTodo
    call Delay
    jmp mainLoop

aba:
    mov ax, PlayerY
    add ax, PASO
    mov PlayerY, ax
    call RedibujarTodo
    call Delay
    jmp mainLoop

salir:
    call DesactivarVideo
    mov ax,4C00h
    int 21h
main ENDP

END main

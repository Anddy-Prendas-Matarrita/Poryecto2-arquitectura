.MODEL small 
.STACK 1024
JUMPS

; ---------- Constantes ----------
RES_X_PANT    EQU 640
RES_Y_PANT    EQU 480
TAM_W_IMG     EQU 640
TAM_H_IMG     EQU 520
MARGEN_IZQ    EQU (RES_X_PANT - TAM_W_IMG)/2
MARGEN_SUP    EQU 0
TAM_BLOQUE    EQU 4096

PASO          EQU 6
DELAY_TICKS   EQU 50

SPR_W         EQU 8
SPR_H         EQU 8

; ---------- VIEWPORT ----------
VIEW_W        EQU 160
VIEW_H        EQU 128

; Códigos de dirección
DIR_IZQ       EQU 0
DIR_DER       EQU 1
DIR_ARR       EQU 2
DIR_ABA       EQU 3

; ---------- Archivos ----------
.DATA
NomMapa      db 'nMap.txt',0
NomQuieto    db 'Quieto.txt',0
NomLadoD     db 'LadoD.txt',0
NomArriba    db 'Arriba.txt',0
NomJugadorActual dw 0      

; ---------- Variables ----------
ID_MAPA      dw 0
ID_JUG       dw 0
buf_data     db TAM_BLOQUE dup(?)
Cont_Bytes   dw 0
IndiceBuf    dw 0
Coord_X      dw 0
Coord_Y      dw 0
PlayerX      dw 100
PlayerY      dw 100
MsjErrLeer   db 'error lectura',13,10,'$'

; ---------- VIEWPORT VARS ----------
ViewX        dw 0
ViewY        dw 0

.CODE

; ================== VIDEO ==================
ActivarVideo PROC
    mov ax,0012h
    int 10h
    ret
ActivarVideo ENDP

DesactivarVideo PROC
    mov ax,0003h
    int 10h
    ret
DesactivarVideo ENDP

; ================== UTIL ==================
Delay PROC
    push cx
    mov cx,DELAY_TICKS
@@lp: loop @@lp
    pop cx
    ret
Delay ENDP

TeclaDisponible PROC
    mov ah,01h
    int 16h
    ret
TeclaDisponible ENDP

LeerTecla PROC
    mov ah,00h
    int 16h
    ret
LeerTecla ENDP

; ================== ARCHIVOS ==================
AbrirLectura PROC
    mov ax,3D00h
    int 21h
    ret
AbrirLectura ENDP

Leer_Bloque PROC
    mov dx,OFFSET buf_data
    mov cx,TAM_BLOQUE
    mov ah,3Fh
    int 21h
    jc leer_error
    mov Cont_Bytes,ax
    xor ax,ax
    mov IndiceBuf,ax
    ret
leer_error:
    mov Cont_Bytes,0
    xor ax,ax
    mov IndiceBuf,ax
    lea dx,MsjErrLeer
    mov ah,09h
    int 21h
    ret
Leer_Bloque ENDP

Cerrar PROC
    mov ah,3Eh
    int 21h
    ret
Cerrar ENDP

; ================== COORDS ==================
Reset_Coord PROC
    xor ax,ax
    mov Coord_X,ax
    mov Coord_Y,ax
    ret
Reset_Coord ENDP

Siguiente_Linea PROC
    inc word ptr Coord_Y
    xor ax,ax
    mov Coord_X,ax
    ret
Siguiente_Linea ENDP

; ================== VIEWPORT ==================
AjustarViewport PROC
    mov ax, PlayerX
    sub ax, VIEW_W/2
    cmp ax, 0
    jge okx
    xor ax, ax
okx:
    mov ViewX, ax

    mov bx, PlayerY
    sub bx, VIEW_H/2
    cmp bx, 0
    jge oky
    xor bx, bx
oky:
    mov ViewY, bx
    ret
AjustarViewport ENDP

; ================== DIBUJO ==================
Dibujar_Punto PROC
    push bx
    push cx
    push dx

    ; aplicar desplazamiento del viewport
    mov cx, Coord_X
    sub cx, ViewX
    mov dx, Coord_Y
    sub dx, ViewY

    ; comprobar si está dentro del viewport
    cmp cx, VIEW_W
    jae corto
    cmp dx, VIEW_H
    jae corto
    cmp cx, 0
    jl corto
    cmp dx, 0
    jl corto

    add cx, MARGEN_IZQ
    add dx, MARGEN_SUP
    mov ah,0Ch
    xor bh,bh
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
    sub cx, ViewX
    mov dx, Coord_Y
    add dx, PlayerY
    sub dx, ViewY

    cmp cx, VIEW_W
    jae salir_dpj
    cmp dx, VIEW_H
    jae salir_dpj
    cmp cx, 0
    jl salir_dpj
    cmp dx, 0
    jl salir_dpj

    add cx, MARGEN_IZQ
    add dx, MARGEN_SUP
    mov ah,0Ch
    xor bh,bh
    int 10h
salir_dpj:
    pop dx
    pop cx
    pop bx
    ret
Dibujar_Punto_Jugador ENDP

; ================== DECOD HEX ==================
Decodificar_Hex PROC
    cmp al,'0'
    jb no_hex
    cmp al,'9'
    jbe dig
    cmp al,'A'
    jb chk_min
    cmp al,'F'
    jbe may
chk_min:
    cmp al,'a'
    jb no_hex
    cmp al,'f'
    ja no_hex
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

; ================== MAPA ==================
ProcesarMapa PROC
leer_byte:
    mov bx,IndiceBuf
    cmp bx,Cont_Bytes
    jae finMapa
    mov si,bx
    mov al,[buf_data+si]
    inc bx
    mov IndiceBuf,bx
    mov dl,al
    call Decodificar_Hex
    jnc color
    mov al,dl
    cmp al,'&'
    je finMapa
    cmp al,'$'
    je salto
    cmp al,13
    je leer_byte
    cmp al,10
    je leer_byte
    jmp leer_byte
color:
    call Dibujar_Punto
    inc Coord_X
    jmp leer_byte
salto:
    call Siguiente_Linea
    jmp leer_byte
finMapa:
    ret
ProcesarMapa ENDP

; ================== JUGADOR ==================
Dibujar_Jugador PROC
    mov dx,NomJugadorActual
    call AbrirLectura
    jc finJ
    mov ID_JUG,ax
    call Reset_Coord
loopJ:
    mov bx,ID_JUG
    call Leer_Bloque
    cmp Cont_Bytes,0
    je cerrarJ
    mov bx,IndiceBuf
nextC:
    cmp bx,Cont_Bytes
    jae loopJ
    mov si,bx
    mov al,[buf_data+si]
    inc bx
    mov IndiceBuf,bx
    cmp al,'%'
    je cerrarJ
    cmp al,'@'
    je nueva
    cmp al,13
    je nextC
    cmp al,10
    je nextC
    cmp al,'0'
    je skip
    push ax
    call Decodificar_Hex
    jc  popskip
    call Dibujar_Punto_Jugador
popskip:
    pop ax
skip:
    inc Coord_X
    jmp nextC
nueva:
    call Siguiente_Linea
    jmp nextC
cerrarJ:
    mov bx,ID_JUG
    call Cerrar
finJ:
    ret
Dibujar_Jugador ENDP

; ================== REDIBUJAR ==================
RedibujarTodo PROC
    mov dx,OFFSET NomMapa
    call AbrirLectura
    jc endR
    mov ID_MAPA,ax
    call Reset_Coord
loopM:
    mov bx,ID_MAPA
    call Leer_Bloque
    cmp Cont_Bytes,0
    je cerrarM
    call ProcesarMapa
    jmp loopM
cerrarM:
    mov bx,ID_MAPA
    call Cerrar
    call Dibujar_Jugador
endR:
    ret
RedibujarTodo ENDP

; ============================================================
;      COLISIONES DIRECCIONALES – DESPLAZAMIENTO + COLORES
; ============================================================
LeerPixelAt PROC
    push bx
    push cx
    push dx

    ; traducir coordenadas al viewport actual
    sub cx, ViewX
    sub dx, ViewY

    cmp cx, VIEW_W
    jae fuera
    cmp dx, VIEW_H
    jae fuera
    cmp cx, 0
    jl fuera
    cmp dx, 0
    jl fuera

    add cx, MARGEN_IZQ
    add dx, MARGEN_SUP
    mov ah,0Dh
    xor bh,bh
    int 10h
    jmp salir

fuera:
    xor al,al
salir:
    pop dx
    pop cx
    pop bx
    ret
LeerPixelAt ENDP

EsBloqueante PROC
    cmp al,6
    je solido
    cmp al,1
    je solido
    cmp al,3
    je solido
    cmp al,9
    je solido
    cmp al,10
    je solido
    cmp al,11
    je solido
    clc
    ret
solido:
    stc
    ret
EsBloqueante ENDP

; --- Direccional ---
PuedeMoverDir PROC
    push ax bx cx dx si di
    cmp ax,0
    jl col
    cmp bx,0
    jl col
    mov cx,ax
    add cx,SPR_W
    cmp cx,RES_X_PANT
    jae col
    mov cx,bx
    add cx,SPR_H
    cmp cx,RES_Y_PANT
    jae col

    xor si,si
    mov di,3

    cmp dl,DIR_IZQ
    je chk_izq
    cmp dl,DIR_DER
    je chk_der
    cmp dl,DIR_ARR
    je chk_arr
    jmp chk_aba

chk_izq:
    sub ax,2
    jmp scan_vert
chk_der:
    add ax,SPR_W+1
    jmp scan_vert
chk_arr:
    sub bx,2
    jmp scan_horz
chk_aba:
    add bx,SPR_H+1
    jmp scan_horz

scan_vert:
    mov cx,ax
    add cx,MARGEN_IZQ
    mov dx,bx
    add dx,MARGEN_SUP
    mov bp,0
vert_lp:
    push cx dx
    add dx,bp
    call LeerPixelAt
    call EsBloqueante
    jnc vskip
    inc si
vskip:
    pop dx cx
    add bp,2
    cmp bp,8
    jb vert_lp
    jmp decide

scan_horz:
    mov dx,bx
    add dx,MARGEN_SUP
    mov cx,ax
    add cx,MARGEN_IZQ
    mov bp,0
horz_lp:
    push cx dx
    add cx,bp
    call LeerPixelAt
    call EsBloqueante
    jnc hskip
    inc si
hskip:
    pop dx cx
    add bp,2
    cmp bp,8
    jb horz_lp

decide:
    cmp si,di
    jae col
    clc
    jmp finPM
col:
    stc
finPM:
    pop di si dx cx bx ax
    ret
PuedeMoverDir ENDP

; ================== MAIN ==================
main PROC
    mov ax,@data
    mov ds,ax

    lea ax,NomQuieto
    mov NomJugadorActual,ax

    call ActivarVideo
    call AjustarViewport
    call RedibujarTodo

mainLoop:
    call TeclaDisponible
    jz mainLoop
    call LeerTecla

    cmp al,27
    je salirMain

    cmp al,'a'
    je izq
    cmp al,'A'
    je izq
    cmp al,'d'
    je der
    cmp al,'D'
    je der
    cmp al,'w'
    je arr
    cmp al,'W'
    je arr
    cmp al,'s'
    je aba
    cmp al,'S'
    je aba

    lea ax,NomQuieto
    mov NomJugadorActual,ax
    call AjustarViewport
    call RedibujarTodo
    jmp mainLoop

izq:
    lea ax,NomLadoD
    mov NomJugadorActual,ax
    mov ax,PlayerX
    sub ax,PASO
    mov bx,PlayerY
    mov dl,DIR_IZQ
    call PuedeMoverDir
    jc no_move
    mov PlayerX,ax
    call AjustarViewport
    call RedibujarTodo
    call Delay
    jmp mainLoop

der:
    lea ax,NomLadoD
    mov NomJugadorActual,ax
    mov ax,PlayerX
    add ax,PASO
    mov bx,PlayerY
    mov dl,DIR_DER
    call PuedeMoverDir
    jc no_move
    mov PlayerX,ax
    call AjustarViewport
    call RedibujarTodo
    call Delay
    jmp mainLoop

arr:
    lea ax,NomArriba
    mov NomJugadorActual,ax
    mov ax,PlayerX
    mov bx,PlayerY
    sub bx,PASO
    mov dl,DIR_ARR
    call PuedeMoverDir
    jc no_move
    mov PlayerY,bx
    call AjustarViewport
    call RedibujarTodo
    call Delay
    jmp mainLoop

aba:
    lea ax,NomQuieto
    mov NomJugadorActual,ax
    mov ax,PlayerX
    mov bx,PlayerY
    add bx,PASO
    mov dl,DIR_ABA
    call PuedeMoverDir
    jc no_move
    mov PlayerY,bx
    call AjustarViewport
    call RedibujarTodo
    call Delay
    jmp mainLoop

no_move:
    call AjustarViewport
    call RedibujarTodo
    jmp mainLoop

salirMain:
    call DesactivarVideo
    mov ax,4C00h
    int 21h
main ENDP

END main

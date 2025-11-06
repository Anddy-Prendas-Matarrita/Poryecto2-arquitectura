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
VIEW_W        EQU 240
VIEW_H        EQU 160

; Direcciones
DIR_IZQ EQU 0
DIR_DER EQU 1
DIR_ARR EQU 2
DIR_ABA EQU 3

; Detección
DET_RAD EQU 16
DET_TH  EQU 12
HUD_ORO_NUM_X EQU 130
HUD_ORO_NUM_Y EQU 10

.DATA
NomMapa db 'nMap.txt',0
NomQuieto db 'Quieto.txt',0
NomLadoD db 'LadoD.txt',0
NomArriba db 'Arriba.txt',0
NomJugadorActual dw 0

; HUD sprites
NomCarbon db 'carbon.txt',0
NomHierro db 'hierro.txt',0
NomOro db 'oro.txt',0
NomDiamante db 'diamante.txt',0
NomNum0 db 'numero_0.txt',0
NomNum1 db 'numero_1.txt',0
NomNum2 db 'numero_2.txt',0
NomNum3 db 'numero_3.txt',0
NomNum4 db 'numero_4.txt',0
NomNum5 db 'numero_5.txt',0
HUD_X dw 0
HUD_Y dw 0
HUD_DIAMANTE_NUM_X EQU 180
HUD_DIAMANTE_NUM_Y EQU 10


; Variables
ID_MAPA dw 0
ID_JUG dw 0
buf_data db TAM_BLOQUE dup(?)
Cont_Bytes dw 0
IndiceBuf dw 0
Coord_X dw 0
Coord_Y dw 0
PlayerX dw 100
PlayerY dw 100
MsjErrLeer db 'error lectura',13,10,'$'
ViewX dw 0
ViewY dw 0
msgVictoria db 13,10,'¡FELICITACIONES! Ayudaste a Micheal Jackson a recoger los recursos HEE! HEE!.'
; Contadores
OroCount dw 0
LastOroX dw 0FFFFh
LastOroY dw 0FFFFh
HierroCount dw 0
LastHierroX dw 0FFFFh
LastHierroY dw 0FFFFh
DiamanteCount dw 0
LastDiamanteX dw 0FFFFh
LastDiamanteY dw 0FFFFh

; Textos del menu
msgTitulo      db '*** Bienvenido a PIXEL CRAWLER ***',13,10,'$'
msgDescripcion db 'El objetivo es recolectar las 5 unidades de HIERRO, ORO y DIAMANTE para ganar el juego.',13,10,'Buena suerte!',13,10,'$'
msgIniciar     db 'Presiona ENTER para comenzar...',13,10,'$'


.CODE
; -------- VIDEO --------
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

; -------- UTIL --------
Delay PROC
 push cx
 mov cx,DELAY_TICKS
@@: loop @@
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

; -------- ARCHIVOS --------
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

; -------- COORDS --------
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

; -------- VIEWPORT --------
AjustarViewport PROC
 mov ax,PlayerX
 sub ax,VIEW_W/2
 cmp ax,0
 jge okx
 xor ax,ax
okx: mov ViewX,ax
 mov bx,PlayerY
 sub bx,VIEW_H/2
 cmp bx,0
 jge oky
 xor bx,bx
oky: mov ViewY,bx
 ret
AjustarViewport ENDP

; -------- DIBUJO --------
Dibujar_Punto PROC
 push bx cx dx
 mov cx,Coord_X
 sub cx,ViewX
 mov dx,Coord_Y
 sub dx,ViewY
 cmp cx,VIEW_W
 jae fin
 cmp dx,VIEW_H
 jae fin
 add cx,MARGEN_IZQ
 add dx,MARGEN_SUP
 mov ah,0Ch
 xor bh,bh
 int 10h
fin: pop dx cx bx
 ret
Dibujar_Punto ENDP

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
finMapa: ret
ProcesarMapa ENDP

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
dig: sub al,'0'
 clc
 ret
may: sub al,'A'
 add al,10
 clc
 ret
no_hex: stc
 ret
Decodificar_Hex ENDP

VerificarVictoria PROC
    push ax bx

    mov ax, OroCount
    add ax, HierroCount
    add ax, DiamanteCount
    cmp ax, 15
    jne continuar_juego

    ; Cambiar a modo texto (03h)
    mov ax, 0003h
    int 10h

    ; Mostrar mensaje de victoria en consola
    mov dx, OFFSET msgVictoria
    mov ah, 09h
    int 21h

    ; Esperar tecla antes de salir
    mov ah, 00h
    int 16h

    ; Salir al DOS
    mov ax, 4C00h
    int 21h

continuar_juego:
    pop bx ax
    ret
VerificarVictoria ENDP

; -------- ORO --------
DetectarOro PROC
 push ax bx cx dx si di
 mov si,PlayerX
 add si,3
 mov di,PlayerY
 add di,7
 mov bx,-DET_RAD
dy_loop:
 cmp bx,DET_RAD
 jg finDet
 mov dx,di
 add dx,bx
 mov bp,-DET_RAD
dx_loop:
 cmp bp,DET_RAD
 jg next_dy
 mov cx,si
 add cx,bp
 push cx dx
 ; patrón 1: 07F70
 sub cx,2
 call LeerPixelAt
 cmp al,0
 jne n1
 inc cx
 call LeerPixelAt
 cmp al,7
 jne n1
 inc cx
 call LeerPixelAt
 cmp al,15
 jne n1
 inc cx
 call LeerPixelAt
 cmp al,7
 jne n1
 inc cx
 call LeerPixelAt
 cmp al,0
 jne n1
 pop dx cx
 jmp encontrado
n1: pop dx cx
 push cx dx
 ; patrón 2: 06E60
 sub cx,2
 call LeerPixelAt
 cmp al,0
 jne n2
 inc cx
 call LeerPixelAt
 cmp al,6
 jne n2
 inc cx
 call LeerPixelAt
 cmp al,14
 jne n2
 inc cx
 call LeerPixelAt
 cmp al,6
 jne n2
 inc cx
 call LeerPixelAt
 cmp al,0
 jne n2
 pop dx cx
 jmp encontrado
n2: pop dx cx
 inc bp
 jmp dx_loop
next_dy:
 inc bx
 jmp dy_loop

encontrado:
 push ax
 mov ax,cx
 sub ax,LastOroX
 jns aox
 neg ax
aox: cmp ax,DET_TH
 jb muyC
 mov ax,dx
 sub ax,LastOroY
 jns aoy
 neg ax
aoy: cmp ax,DET_TH
 jb muyC
 mov ax,OroCount
 cmp ax,5
 jae yMax
 inc ax
 mov OroCount,ax
yMax:
 mov LastOroX,cx
 mov LastOroY,dx
 mov [HUD_X],HUD_ORO_NUM_X
 mov [HUD_Y],HUD_ORO_NUM_Y
 mov ax,OroCount
 cmp ax,5
 jbe okn
 mov ax,5
okn:
 mov al,al
 call SelNumArchivo
 call DibujarSpriteHUD
muyC:
 pop ax
finDet:
 pop di si dx cx bx ax
 ret
DetectarOro ENDP
Dibujar_Punto_Jugador PROC
 push bx cx dx
 mov cx,Coord_X
 add cx,PlayerX
 sub cx,ViewX
 mov dx,Coord_Y
 add dx,PlayerY
 sub dx,ViewY
 cmp cx,VIEW_W
 jae salir_dpj
 cmp dx,VIEW_H
 jae salir_dpj
 add cx,MARGEN_IZQ
 add dx,MARGEN_SUP
 mov ah,0Ch
 xor bh,bh
 int 10h
salir_dpj:
 pop dx cx bx
 ret
Dibujar_Punto_Jugador ENDP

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

DibujarSpriteHUD PROC
 push ax bx cx dx si di
 call AbrirLectura
 jc finHUD
 mov ID_JUG,ax
 call Reset_Coord
leerHUD:
 mov bx,ID_JUG
 call Leer_Bloque
 cmp Cont_Bytes,0
 je cerrarHUD
 mov bx,IndiceBuf
nextHUD:
 cmp bx,Cont_Bytes
 jae leerHUD
 mov si,bx
 mov al,[buf_data+si]
 inc bx
 mov IndiceBuf,bx
 cmp al,'%'
 je cerrarHUD
 cmp al,'@'
 je nuevaHUD
 cmp al,'0'
 je skipHUD
 push ax
 call Decodificar_Hex
 jc skipPopHUD
 mov cx,[HUD_X]
 add cx,Coord_X
 mov dx,[HUD_Y]
 add dx,Coord_Y
 cmp cx,639
 jae skipPopHUD
 cmp dx,479
 jae skipPopHUD
 mov ah,0Ch
 xor bh,bh
 int 10h
skipPopHUD:
 pop ax
skipHUD:
 inc Coord_X
 jmp nextHUD
nuevaHUD:
 call Siguiente_Linea
 jmp nextHUD
cerrarHUD:
 mov bx,ID_JUG
 call Cerrar
finHUD:
 pop di si dx cx bx ax
 ret
DibujarSpriteHUD ENDP

SelNumArchivo PROC
 cmp al,0
 je sn0
 cmp al,1
 je sn1
 cmp al,2
 je sn2
 cmp al,3
 je sn3
 cmp al,4
 je sn4
 cmp al,5
 je sn5
sn0: mov dx,OFFSET NomNum0
     ret
sn1: mov dx,OFFSET NomNum1
     ret
sn2: mov dx,OFFSET NomNum2
     ret
sn3: mov dx,OFFSET NomNum3
     ret
sn4: mov dx,OFFSET NomNum4
     ret
sn5: mov dx,OFFSET NomNum5
     ret
SelNumArchivo ENDP

DibujarHUD PROC
 push ax bx cx dx
 mov [HUD_Y],10

 ; Carbón + 0
 mov [HUD_X],10
 mov dx,OFFSET NomCarbon
 call DibujarSpriteHUD
 mov [HUD_X],30
 mov dx,OFFSET NomNum0
 call DibujarSpriteHUD

 ; Hierro + número dinámico
 mov [HUD_X],60
 mov dx,OFFSET NomHierro
 call DibujarSpriteHUD
 mov [HUD_X],80
 mov [HUD_Y],10
 mov ax,HierroCount
 cmp ax,5
 jbe ok_hn
 mov ax,5
ok_hn:
 mov al,al
 call SelNumArchivo
 call DibujarSpriteHUD

 ; Oro + número dinámico
 mov [HUD_X],110
 mov dx,OFFSET NomOro
 call DibujarSpriteHUD
 mov [HUD_X],HUD_ORO_NUM_X
 mov [HUD_Y],HUD_ORO_NUM_Y
 mov ax,OroCount
 cmp ax,5
 jbe ok_on
 mov ax,5
ok_on:
 mov al,al
 call SelNumArchivo
 call DibujarSpriteHUD

 mov [HUD_X],160
 mov dx,OFFSET NomDiamante
 call DibujarSpriteHUD
 mov [HUD_X],HUD_DIAMANTE_NUM_X
 mov [HUD_Y],HUD_DIAMANTE_NUM_Y
 mov ax,DiamanteCount
 cmp ax,5
 jbe ok_dn
 mov ax,5
ok_dn:
 mov al,al
 call SelNumArchivo
 call DibujarSpriteHUD

 pop dx cx bx ax
 ret
DibujarHUD ENDP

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
 call DibujarHUD
endR:
 ret
RedibujarTodo ENDP

LeerPixelAt PROC
 push bx cx dx
 sub cx,ViewX
 sub dx,ViewY
 cmp cx,VIEW_W
 jae fuera
 cmp dx,VIEW_H
 jae fuera
 cmp cx,0
 jl  fuera
 cmp dx,0
 jl  fuera
 add cx,MARGEN_IZQ
 add dx,MARGEN_SUP
 mov ah,0Dh
 xor bh,bh
 int 10h
 jmp salir
fuera:
 xor al,al
salir:
 pop dx cx bx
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

DetectarHierro PROC
 push ax bx cx dx si di
 ; base: pies del jugador
 mov si,PlayerX
 add si,3
 mov di,PlayerY
 add di,7
 mov bx,-DET_RAD
dy_loop_h:
 cmp bx,DET_RAD
 jg finDetH
 mov dx,di
 add dx,bx
 cmp dx,0
 jl next_dy_h
 cmp dx,RES_Y_PANT
 jge next_dy_h
 mov bp,-DET_RAD
dx_loop_h:
 cmp bp,DET_RAD
 jg next_dy_h
 mov cx,si
 add cx,bp
 cmp cx,0
 jl next_x_h
 cmp cx,RES_X_PANT
 jge next_x_h

 ; --- p1: 07370 ---
 push cx dx
 sub cx,2
 call LeerPixelAt
 cmp al,0
 jne no_p1
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p1
 inc cx
 call LeerPixelAt
 cmp al,3
 jne no_p1
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p1
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p1
 pop dx cx
 jmp ph_ok
no_p1: pop dx cx

 ; --- p2: 870777076 ---
 push cx dx
 sub cx,4
 call LeerPixelAt
 cmp al,8
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p2
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p2
 pop dx cx
 jmp ph_ok
no_p2: pop dx cx

 ; --- p3: 037907 ---
 push cx dx
 sub cx,2
 call LeerPixelAt
 cmp al,0
 jne no_p3
 inc cx
 call LeerPixelAt
 cmp al,3
 jne no_p3
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p3
 inc cx
 call LeerPixelAt
 cmp al,9
 jne no_p3
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p3
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p3
 pop dx cx
 jmp ph_ok
no_p3: pop dx cx

 ; --- p4: 073707 ---
 push cx dx
 sub cx,2
 call LeerPixelAt
 cmp al,0
 jne no_p4
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p4
 inc cx
 call LeerPixelAt
 cmp al,3
 jne no_p4
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p4
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p4
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p4
 pop dx cx
 jmp ph_ok
no_p4: pop dx cx

 ; --- p5: F037907F ---
 push cx dx
 sub cx,3
 call LeerPixelAt
 cmp al,15
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,3
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,9
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,0
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,7
 jne no_p5
 inc cx
 call LeerPixelAt
 cmp al,15
 jne no_p5
 pop dx cx
 jmp ph_ok
no_p5: pop dx cx

next_x_h:
 inc bp
 jmp dx_loop_h
next_dy_h:
 inc bx
 jmp dy_loop_h

ph_ok:
 ; anti doble conteo
 push ax
 mov ax,cx
 sub ax,LastHierroX
 jns ahx
 neg ax
ahx: cmp ax,DET_TH
 jb hcerca
 mov ax,dx
 sub ax,LastHierroY
 jns ahy
 neg ax
ahy: cmp ax,DET_TH
 jb hcerca

 ; ++ contador
 mov ax,HierroCount
 cmp ax,5
 jae hMax
 inc ax
 mov HierroCount,ax
hMax:
 mov LastHierroX,cx
 mov LastHierroY,dx

 ; borrar pixel central del hallazgo (efecto minado)
 mov ah,0Ch
 mov al,0
 xor bh,bh
 int 10h

 ; HUD hierro
 mov [HUD_X],80
 mov [HUD_Y],10
 mov ax,HierroCount
 cmp ax,5
 jbe ok_hnum
 mov ax,5
ok_hnum:
 mov al,al
 call SelNumArchivo
 call DibujarSpriteHUD

hcerca:
 pop ax

finDetH:
 pop di si dx cx bx ax
 ret
DetectarHierro ENDP

DetectarDiamante PROC
 push ax bx cx dx si di

 mov si,PlayerX
 add si,3
 mov di,PlayerY
 add di,7

 mov bx,-DET_RAD
dy_loop_d:
 cmp bx,DET_RAD
 jg finDetD
 mov dx,di
 add dx,bx
 cmp dx,0
 jl next_dy_d
 cmp dx,RES_Y_PANT
 jge next_dy_d

 mov bp,-DET_RAD
dx_loop_d:
 cmp bp,DET_RAD
 jg next_dy_d
 mov cx,si
 add cx,bp
 cmp cx,0
 jl next_x_d
 cmp cx,RES_X_PANT
 jge next_x_d

 push cx dx
 sub cx,3
 call LeerPixelAt
 cmp al,8
 jne no_p1d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p1d
 inc cx
 call LeerPixelAt
 cmp al,12
 jb no_p1d
 cmp al,13
 ja no_p1d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p1d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p1d
 cmp al,15
 ja no_p1d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p1d
 cmp al,15
 ja no_p1d
 pop dx cx
 jmp diam_encontrado
no_p1d: pop dx cx

 push cx dx
 sub cx,2
 call LeerPixelAt
 cmp al,6
 jne no_p2d
 inc cx
 call LeerPixelAt
 cmp al,12
 jb no_p2d
 cmp al,14
 ja no_p2d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p2d
 cmp al,15
 ja no_p2d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p2d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p2d
 cmp al,15
 ja no_p2d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p2d
 pop dx cx
 jmp diam_encontrado
no_p2d: pop dx cx

 push cx dx
 sub cx,3
 call LeerPixelAt
 cmp al,11
 jb no_p3d
 cmp al,13
 ja no_p3d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p3d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p3d
 cmp al,15
 ja no_p3d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p3d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p3d
 cmp al,15
 ja no_p3d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p3d
 pop dx cx
 jmp diam_encontrado
no_p3d: pop dx cx

 push cx dx
 sub cx,2
 call LeerPixelAt
 cmp al,2
 jne no_p4d
 inc cx
 call LeerPixelAt
 cmp al,11
 jb no_p4d
 cmp al,13
 ja no_p4d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p4d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p4d
 cmp al,15
 ja no_p4d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p4d
 pop dx cx
 jmp diam_encontrado
no_p4d: pop dx cx

 push cx dx
 sub cx,3
 call LeerPixelAt
 cmp al,13
 jb no_p5d
 cmp al,15
 ja no_p5d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p5d
 inc cx
 call LeerPixelAt
 cmp al,13
 jb no_p5d
 cmp al,15
 ja no_p5d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p5d
 inc cx
 call LeerPixelAt
 cmp al,11
 jb no_p5d
 cmp al,13
 ja no_p5d
 inc cx
 call LeerPixelAt
 cmp al,6
 jne no_p5d
 pop dx cx
 jmp diam_encontrado
no_p5d: pop dx cx

next_x_d:
 inc bp
 jmp dx_loop_d
next_dy_d:
 inc bx
 jmp dy_loop_d
 jmp finDetD

diam_encontrado:
 mov ah,0Ch
 mov al,15
 xor bh,bh
 int 10h
 call Delay
 mov ah,0Ch
 mov al,0
 xor bh,bh
 int 10h

 push ax
 mov ax,cx
 sub ax,LastDiamanteX
 jns adx
 neg ax
adx: cmp ax,DET_TH
 jb d_cerca
 mov ax,dx
 sub ax,LastDiamanteY
 jns ady
 neg ax
ady: cmp ax,DET_TH
 jb d_cerca

 ; ++ contador
 mov ax,DiamanteCount
 cmp ax,5
 jae d_max
 inc ax
 mov DiamanteCount,ax
d_max:
 mov LastDiamanteX,cx
 mov LastDiamanteY,dx

 ; borrar pixel central
 mov ah,0Ch
 mov al,0
 xor bh,bh
 int 10h

 ; HUD diamante
 mov [HUD_X],180
 mov [HUD_Y],10
 mov ax,DiamanteCount
 cmp ax,5
 jbe ok_dnum
 mov ax,5
ok_dnum:
 mov al,al
 call SelNumArchivo
 call DibujarSpriteHUD

d_cerca:
 pop ax
 jmp finDetD

finDetD:
 pop di si dx cx bx ax
 ret
DetectarDiamante ENDP

MenuInicio PROC
    ; Cambiar a modo texto 03h
    mov ax,0003h
    int 10h

    ; Limpiar pantalla
    mov ah,06h
    mov al,0
    mov bh,07h
    mov cx,0
    mov dx,184Fh
    int 10h

    ; Mostrar título del juego
    mov ah,02h
    mov bh,0
    mov dh,5
    mov dl,25
    int 10h
    mov ah,09h
    mov dx,OFFSET msgTitulo
    int 21h

    ; Mostrar descripción
    mov ah,02h
    mov dh,8
    mov dl,5
    int 10h
    mov ah,09h
    mov dx,OFFSET msgDescripcion
    int 21h

    ; Mostrar instrucción
    mov ah,02h
    mov dh,13
    mov dl,22
    int 10h
    mov ah,09h
    mov dx,OFFSET msgIniciar
    int 21h

esperarEnter:
    mov ah,00h
    int 16h        ; Leer tecla
    cmp al,13      ; Enter
    jne esperarEnter

    ret
MenuInicio ENDP


; MAIN
main PROC
 mov ax,@data
 mov ds,ax

; Mostrar menú principal
 call MenuInicio

 lea ax,NomQuieto
 mov NomJugadorActual,ax
 call ActivarVideo
 call AjustarViewport
 call RedibujarTodo
 ; chequeo inicial
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria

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
 ; quieto
 lea ax,NomQuieto
 mov NomJugadorActual,ax
 call AjustarViewport
 call RedibujarTodo
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria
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
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria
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
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria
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
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria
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
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria
 call Delay
 jmp mainLoop

no_move:
 call AjustarViewport
 call RedibujarTodo
 call DetectarOro
 call DetectarHierro
call DetectarDiamante
 call VerificarVictoria
 jmp mainLoop

salirMain:
 call DesactivarVideo
 mov ax,4C00h
 int 21h
main ENDP

END main
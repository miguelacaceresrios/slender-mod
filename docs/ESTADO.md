# Estado actual — SlenderHunter (22-nov-2026)

## Confirmado en juego (primera prueba)
- UE 5.3, UE4SS v4.0.0 carga OK, mod Lua carga OK
- Jugador: BP_ProjectXCharacter_Survivor_<Nivel>_C · Controller: BP_ProjectXPlayerController_C
- Pistola procedural aparece pegada a la cámara (material gris por defecto)
- Mapa probado: /Game/Maps/Slender/Level03_IntoTheAbyss

## Problemas vistos
- Slender NO detectado en recon (solo se buscaba en Character/Pawn) -> v0.2 escanea todos los Actor
- Error "Ref was not function" al disparar rápido (callbacks LoopAsync por disparo) -> v0.2 usa un loop único
- Rayas negras en el arma = caras solapadas (z-fighting) -> modelo simplificado a 10 piezas

## v0.2 (instalada, SIN probar)
- Menú F1 dibujado con el HUD del juego (hook /Script/Engine.HUD:ReceiveDrawHUD)
- Jugador: inmortal (exp.), velocidad, salto, gravedad, noclip (Q/E)
- Arma: pistola F5, munición infinita, recargar, ciclar material del juego
- Mundo: congelar a Slender, tiempo global
- Recon -> ue4ss/Mods/SlenderHunter/dump_player.txt y dump_actors.txt

## Respaldos
- backups/v0.1.1_pistola_funciona  (versión que funcionó + log)
Restaurar: copiar su carpeta Scripts sobre ue4ss/Mods/SlenderHunter/Scripts del juego.

## v0.3 (instalada, SIN probar) — pulido visual
- Menu limpio: panel negro, linea roja arriba, seleccion con barra roja; sin estatica ni REC
- Opciones: Inmortal, Velocidad, Salto, Volar | Pistola, Balas infinitas | Congelar a Slender, Tiempo
- Teclas: F1 menu, flechas, Enter, Retroceso cierra | F5 pistola, clic dispara, R recarga, Q/E al volar | F9 recon oculto
- Avisos cortos ("Impacto", "Ha vuelto", "Sin balas"); municion abajo a la derecha
- Material del arma: se elige solo (primer material oscuro del juego)

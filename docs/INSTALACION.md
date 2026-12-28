# SlenderHunter — Slender: The Arrival (UE5 remaster)

## Instalado en el juego
`steamapps/common/Slender - The Arrival/SlenderTheArrival/Binaries/Win64/`
- `dwmapi.dll` + `ue4ss/` (UE4SS v4.0.0, sha256 251ad0d1...c81e45)
- `ue4ss/Mods/SlenderHunter/Scripts/main.lua` (copia de `mod/SlenderHunter`)
- Cambios en UE4SS-settings.ini: Console/GuiConsole = 1, GraphicsAPI = dx11, HotReload = 1
- mods.txt: `SlenderHunter : 1`

## Desinstalar
Borrar `dwmapi.dll` y la carpeta `ue4ss` de Win64. Los .pak no se tocaron.

## Teclas (v0.1)
F2 menú · F5 arma · Clic disparar · F6 velocidad · F7 recargar · F9 recon
Hot reload de scripts: Ctrl+R (UE4SS)

## Roadmap
- v0.1 lógica + recon (actual)
- v0.2 nombres reales del BP de Slender, godmode, sin estática, linterna infinita
- v0.3 menú ImGui propio con estética (mod C++ UE4SS)
- v0.4 brazo + revólver/bengalero low-poly en .pak (editor UE5 misma versión)

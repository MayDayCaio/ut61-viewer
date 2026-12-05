# UT61 Viewer

[English](README.md) · **Español** · [Português (Brasil)](README.pt-BR.md)

App nativa de macOS que muestra en tiempo real las lecturas de un multímetro **UNI-T UT61B+ / UT61D+ / UT61E+** conectado mediante su cable USB.

El software oficial de UNI-T solo funciona en Windows. UT61 Viewer ofrece a los usuarios de Mac una vista clara y en directo del multímetro, con gráfica, estadísticas y exportación a CSV.

![Captura de UT61 Viewer](docs/screenshot.png)

▶️ [Mira el vídeo promocional de 30 segundos](https://github.com/MayDayCaio/ut61-viewer/releases/download/v1.0.0/UT61-Viewer-promo-es.mp4)

## Funciones

- Valor en grande con el modo de medida y la unidad
- Mínimo, máximo, media y número de muestras
- Gráfica en directo de los últimos 120 segundos
- **Hold** (barra espaciadora) congela la lectura
- Modo **relativo** (⌘D): muestra la diferencia con un valor de referencia, como la tecla REL del multímetro
- Menú **Multímetro** con todas las acciones y sus atajos: Restablecer estadísticas (⌘R), Mini ventana (⇧⌘M), Exportar CSV (⌘S) y Exportar imagen de la gráfica (⌘E)
- Exporta las lecturas en CSV o la gráfica como imagen PNG
- Estado de la conexión: cable desconectado, cable ocupado por otra app, salida USB apagada en el multímetro o cable que no responde
- Sigue leyendo aunque la ventana esté oculta o en otro escritorio
- Ajustes (⌘,): idioma, historial de la gráfica, frecuencia de lectura, ventana siempre encima y lectura en la barra de menús
- Lectura en directo en la barra de menús, que sigue funcionando aunque cierres la ventana principal
- Mini ventana (⇧⌘M): una lectura pequeña y flotante, siempre encima y en todos los escritorios. Con doble clic se abre la ventana principal
- Alarmas: fija un límite inferior y/o superior y recibe un sonido y una notificación cuando la lectura se sale del rango
- Busca una versión nueva en GitHub una vez al día (puedes desactivarlo en Ajustes), y **Buscar actualizaciones…** en el menú de la app
- Etiquetas de VoiceOver para la lectura, el estado y la mini ventana
- Disponible en inglés, español y portugués de Brasil. Por defecto usa el idioma de macOS, y puedes cambiarlo en Ajustes

## Hardware compatible

| Elemento | Estado |
|----------|--------|
| UNI-T UT61B+ | Probado |
| UNI-T UT61D+ / UT61E+ | Mismo protocolo, sin probar todavía |
| Cable USB con chip WCH CH9329 (`1a86:e429`) | Probado |
| Cable USB con chip Silicon Labs CP2110 (`10c4:ea80`) | Aún no compatible |

Para saber qué cable tienes, ejecuta `system_profiler SPUSBDataType` y busca `WCH UART TO KB-MS` (CH9329) o `CP2110`.

## Requisitos

- macOS 14 Sonoma o posterior
- Xcode con Swift 6 (solo para compilar desde el código fuente)

## Instalación

1. Descarga el último `UT61-Viewer-vX.Y.Z.dmg` desde [Releases](https://github.com/MayDayCaio/ut61-viewer/releases/latest).
2. Abre la imagen de disco y arrastra **UT61 Viewer** a **Aplicaciones**.
3. Abre la app. La primera vez, macOS avisa de que no puede verificar al desarrollador, porque la app no está notarizada por Apple. Ve a **Ajustes del Sistema → Privacidad y seguridad**, baja hasta el final y pulsa **Abrir igualmente**.

La app es un binario universal y funciona en Macs con Apple silicon y con Intel.

## Compilar desde el código fuente

```sh
git clone https://github.com/MayDayCaio/ut61-viewer.git
cd ut61-viewer
./build-app.sh
open "UT61 Viewer.app"
```

Ejecuta los tests con `swift test`. Para crear la imagen de disco, ejecuta `scripts/make-dmg.sh` después de `./build-app.sh`.

## Publicar una versión

Sube un tag, por ejemplo `v1.0.0`. El workflow de release pasa los tests, compila la app y publica el `.dmg` en GitHub Releases.

## Uso

1. Conecta el cable USB al Mac y encaja el extremo óptico en la parte trasera del multímetro.
2. Activa la salida de datos USB en el multímetro. Aparecerá un indicador en su pantalla. El multímetro la desactiva al apagarse.
3. Abre UT61 Viewer. El indicador de estado se pone en verde (**Live**) cuando llegan lecturas.

## Solución de problemas

| Estado | Qué hacer |
|--------|-----------|
| Plug in the cable | El Mac no detecta el cable. Conéctalo directamente, sin hub. |
| Cable in use by another app | Solo un programa puede usar el cable a la vez. Cierra el otro. |
| Turn on USB on the meter | El cable funciona, pero el multímetro no responde. Activa la salida USB y comprueba que el extremo óptico está bien encajado. |
| Cable not responding — replug it | El chip del cable se ha bloqueado. Desconéctalo, espera unos segundos y vuelve a conectarlo. |

## Protocolo

El cable UT61+ con chip WCH CH9329 aparece como un dispositivo HID de fabricante (usage page `0xFFA0`), con informes de entrada, salida y feature de 64 bytes y sin report IDs. No es un puerto serie, así que no aparece en `/dev/cu.*`.

**Petición.** Envía un informe de salida de 64 bytes: el primer byte es la longitud de los datos, seguido de los datos y relleno con ceros.

```
06 AB CD 03 5E 01 D9 00 00 … (64 bytes)
```

**Respuesta.** El multímetro contesta con un informe de entrada de 64 bytes:

| Byte | Significado | Ejemplo (24.04 V DC) |
|------|-------------|----------------------|
| 0 | Longitud de los datos | `13` |
| 1–2 | Cabecera | `AB CD` |
| 3 | Longitud de la trama | `10` |
| 4 | Modo | `02` (V DC) |
| 5 | Rango, como dígito ASCII | `31` (`'1'`) |
| 6–12 | Texto de la pantalla, ASCII | `20 20 32 34 2E 30 34` (`"  24.04"`) |
| 13+ | Indicadores y checksum | — |

Códigos de modo: `0` V AC, `1` mV AC, `2` V DC, `3` mV DC, `4` Hz, `5` ciclo de trabajo %, `6` Ω, `7` continuidad, `8` diodo, `9` capacidad, `10` °C, `11` °F, `12` µA DC, `13` µA AC, `14` mA DC, `15` mA AC, `16` A DC, `17` A AC, `18` hFE, `19` fase (live), `20` NCV, `21` V LoZ.

Los prefijos de unidad en resistencia, capacidad y frecuencia se deducen del código de rango y aún no se han comprobado con un multímetro real. Las correcciones son bienvenidas.

## Privacidad

La app solo habla con el multímetro por USB. La única petición de red es la búsqueda de actualizaciones, que pregunta a `api.github.com` por la última versión de este proyecto. No envía nada sobre ti ni sobre tus lecturas, y puedes desactivarla en Ajustes.

## Contribuir

Consulta [CONTRIBUTING.md](CONTRIBUTING.md) y el [registro de cambios](CHANGELOG.md).

Las issues y pull requests son bienvenidas, sobre todo para:

- Probar con un UT61D+ o UT61E+
- Añadir compatibilidad con el cable CP2110
- Verificar los prefijos de unidad de cada rango

## Licencia

[MIT](LICENSE)

## Aviso

Este es un proyecto de código abierto independiente. No está afiliado, respaldado ni patrocinado por UNI-T (Uni-Trend Technology). UNI-T y UT61 son marcas de sus respectivos propietarios y se usan aquí solo para describir el hardware compatible.

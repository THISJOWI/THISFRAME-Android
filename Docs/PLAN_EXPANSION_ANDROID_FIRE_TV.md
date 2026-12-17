# Plan maestro de expansión de ThisFrame a Android y Amazon Fire TV

**Estado:** solo planificación; no se ha iniciado desarrollo.  
**Fecha de revisión:** 17 de diciembre de 2026.  
**Repositorio Apple auditado:** /Users/joel/Workspace/projects/thisframe/apple  
**Directorio Android al inicio:** vacío.

## 1. Objetivo y resumen ejecutivo

Expandir ThisFrame —cliente de Jellyfin— a móviles/tablets Android y Amazon Fire TV, manteniendo funcionalidades y marca comunes donde tenga sentido, pero usando las convenciones y componentes nativos de cada plataforma.

### Recomendación

- Android móvil/tablet: Kotlin, Jetpack Compose y Material 3. No imitar SwiftUI ni Liquid Glass.
- Fire TV: interfaz propia de televisor, optimizada para mando, DPAD y foco; no ampliar la interfaz móvil.
- Apple: preservar SwiftUI, AVFoundation y patrones Apple.
- Lógica compartida: probar Kotlin Multiplatform (KMP) para modelos, validaciones, reglas deterministas y quizá networking. KMP requiere portar código; no convierte Swift en Kotlin. Integrarlo con Apple solo si un prototipo valida interoperabilidad con XcodeGen/SwiftPM.
- Playback Android: evaluar AndroidX Media3 con Jellyfin PlaybackInfo y perfiles de dispositivo en hardware real; no prometer formatos sin pruebas.
- Datos: Jellyfin es la fuente de verdad identificada para usuarios, progreso, favoritos y listas. No se observó backend propio de ThisFrame, por lo que no se debe prometer una cuenta ThisFrame ni sincronización global de preferencias sin diseñar y aprobar ese servicio.

La prioridad es una base funcional mantenible, no una UI universal. Se comparten reglas y contratos aprobados; UI, navegación, storage seguro, integraciones y playback son específicos por plataforma.

**Estimación inicial:** 20–30 semanas-persona para una primera versión móvil y TV, más beta, publicación y estabilización. Es una estimación preliminar, sensible al alcance de Fire TV, al spike de playback y a KMP.

## 2. Alcance y supuestos

Incluye auditoría de la app Apple, Android móvil/tablet, Fire TV, evaluación separada de Android TV/Google TV, arquitectura, diseño nativo, sincronización Jellyfin, QA y distribución.

Supuestos a confirmar:

1. ThisFrame sigue siendo un cliente Jellyfin, sin servicio de cuentas propio.
2. Android TV/Google TV puede ser un target posterior; la primera versión TV puede priorizar Fire TV.
3. Radarr/Sonarr representan solicitudes y seguimiento, no necesariamente descargas locales de archivos.
4. No se incluyen pagos, DRM comercial, anuncios ni login Amazon sin necesidad de producto.
5. Se comprobarán de nuevo las políticas de tienda y compatibilidad en la fecha de publicación.

## A. Auditoría de la aplicación original

La auditoría inspeccionó estructura, AGENTS.md, README, Package.swift, project.yml, archivos por módulo y código representativo de sesión, networking, playback, descubrimiento y design tokens. No se recorrió cada pantalla ni se ejecutaron builds/tests; la fase inicial del roadmap debe cerrar esos vacíos.

| Área | Hallazgos observados | Implicación |
|---|---|---|
| Lenguaje/UI | Swift 5.10 y SwiftUI; targets iOS, macOS, tvOS y visionOS | La interfaz Android se desarrolla con UI Android. |
| Build | SwiftPM para módulos/tests; XcodeGen para apps, assets, entitlements y extensión tvOS | KMP exigiría integración explícita con el build Apple. |
| Módulos | ThisFrameCore, Networking, Discovery, Playback, Feature | Mapa conceptual útil, no código portable sin portar. |
| Dependencias | Package.swift no declara dependencias externas; usa frameworks Apple | Elegir librerías Android por necesidad y compatibilidad Fire TV. |
| Backend | Jellyfin para login, biblioteca, detalle, playback, listas, segmentos y subtítulos; TMDB para catálogo, créditos y tráilers; Radarr/Sonarr para solicitudes | No se observó backend de ThisFrame. |
| Sesiones | ServerSession asocia token/usuario a un servidor y usa Keychain | Android debe aislar sesiones y protegerlas con Keystore. |
| Datos | Modelos Jellyfin, TMDB, servidores, ajustes, progreso, subtítulos y cola local | Separar cache, fuente remota, secretos y preferencias por dispositivo. |
| Playback | PlaybackEngine, AVFoundation, perfiles Jellyfin, bitrate, pistas y subtítulos | Motor Android propio, negociado según capabilities verificadas. |
| Descargas | DownloadCoordinator enlaza cola/estado de Radarr/Sonarr | No confundir solicitud de contenido con descarga offline de vídeo. |
| UX | La Marea, home, filas, biblioteca, búsqueda, detalle, perfil, listas, reproductor y ajustes | Mantener marca; reinterpretar navegación por plataforma. |
| Diseño | Tokens en MareaTheme; AGENTS documenta colores hardcodeados residuales | Validar qué tokens son identidad y cuáles son detalles accidentales. |
| Tests | XCTest por módulos; instrucciones advierten límites de cobertura entre builds | Android necesita pruebas independientes y dispositivos físicos. |
| Seguridad | Keychain, sesiones aisladas, logging con redacción | Keystore, TLS, permisos mínimos y logs depurados en Android. |
| APIs Apple | AirPlay, Handoff, Spotlight, App Intents, PiP, Top Shelf | Sustituir solo con alternativa útil y real en Android/Fire. |

### Inventario de funciones y migrabilidad

| Funcionalidad | Android móvil/tablet | Fire TV | Riesgo/dependencia |
|---|---|---|---|
| Descubrimiento/login Jellyfin | Flujo completo con teclado, validación y errores | Flujo corto con entrada mínima | No hay servicio de pairing actual. |
| Multiservidor | Gestión completa | Selector simplificado | Token separado por servidor. |
| Home/seguir viendo | Inicio rico y adaptable | Filas grandes, pocas cargas simultáneas y foco remoto | Datos del servidor/catalog provider. |
| Biblioteca y detalle | Grillas/listas adaptativas, reparto y capítulos | Carruseles y textos de sala | Cache de artwork con presupuesto de memoria. |
| Buscar/explorar/recomendar | Teclado, filtros y sugerencias | Reducir texto; voz depende de servicios de plataforma | Alexa/global search Fire no equivale a Android TV. |
| Favoritos/acciones | Completo | Acciones de pocos pasos | Jellyfin fuente de verdad. |
| Listas/playlists | Completo si API y semántica se verifican | Ver, reproducir y añadir; edición avanzada después | Verificar distinción entre listas y playlists. |
| Playback/calidad/pistas | Selector táctil y controles accesibles | Overlay DPAD con foco estable | Media3, codecs y perfiles Jellyfin. |
| Subtítulos | Probar nativos y overlay por formato | Priorizar compatibilidad nativa y legibilidad | SRT/VTT/ASS/PGS pueden diferir. |
| Segmentos intro/créditos | Acción visible y controlable | Acción simple con mando | Requiere segmentos del servidor. |
| TMDB/tráilers | Mantener si clave, términos y atribución lo permiten | Integración ligera | Revisar claves y límites. |
| Radarr/Sonarr | Opcional; credenciales protegidas | Fuera del MVP o consulta simple | Configurar API keys con mando es difícil. |
| Descargas/offline | Decisión posterior | Excluir del MVP inicial | Validar API, almacenamiento y reglas regionales. |
| Ajustes | Completo y local inicialmente | Solo ajustes esenciales | No hay backend actual para sincronizar preferencias. |
| Handoff/AirPlay/Top Shelf/PiP | Evaluar sustituto Android por caso | Sin equivalencia directa | Continuidad puede apoyarse en progreso Jellyfin. |

## B. Viabilidad y compatibilidad

### Android

Viable como cliente Jellyfin. Kotlin ofrece APIs para networking, almacenamiento, navegación adaptativa y multimedia; requiere implementar de nuevo auth, storage, lifecycle y reproducción. **minSdk 26 / Android 8** es una propuesta inicial, pendiente de audiencia, dependencias y QA.

La política consultada de Google Play indica que desde el 31 de agosto de 2026 las apps móviles nuevas y sus actualizaciones deben apuntar a API 36; Android TV cuenta con excepción API 34. Confirmar política antes de enviar. [Política de target API de Google Play](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en-en)

### Fire TV y Android TV

Fire OS comparte base Android, pero difiere en servicios, tienda, búsqueda global, soporte de APIs y dispositivos. Amazon documenta Fire OS 5, 6, 7, 8, 14 y 16 sobre diferentes niveles de API. Evaluar Fire OS 7/API 28 como piso, sin fijarlo antes de probar hardware y Media3. [Amazon Fire OS Overview](https://developer.amazon.com/docs/fire-tv/fire-os-overview)

Android TV/Google TV y Fire TV deben tener matrices y canales de distribución separados. Fire TV no ofrece Google Play Services; la app no debe depender obligatoriamente de Firebase u otros servicios Google. La búsqueda Alexa/catalogación Amazon requiere integración específica y no se presume.

Para TV, diseñar sobre 1080p y validar 4K, densidades, overscan y legibilidad desde distancia. Amazon recomienda texto limitado, lectura desde unos 10 pies y pruebas físicas. [Criterios de prueba Amazon](https://developer.amazon.com/docs/app-submission/test-criteria)

## C. Comparación tecnológica

| Alternativa | Reutiliza Apple | UX Android nativa | Fire TV | Evaluación |
|---|---:|---:|---:|---|
| Kotlin + Jetpack Compose | Baja directa | Alta | Alta con UI de TV | Recomendado para Android. |
| KMP para lógica + SwiftUI/Compose | Media tras portar código | Alta | Alta | Recomendado como objetivo condicionado a spike. |
| Compose Multiplatform para todas las UI | No reutiliza SwiftUI | Parcial | Media | No justifica reescribir Apple. |
| Flutter | Baja | Media | Media/baja | Sin base Dart; TV/media añaden trabajo. |
| React Native | Baja | Media | Media/baja | Sin base JS; playback requiere módulos nativos. |
| Reusar Swift/SwiftUI directamente | No viable | Baja | Baja | Descartado. |

### Decisión de componentes nativos

La consistencia será de marca y de funcionalidades, no de widgets idénticos:

- Apple conserva SwiftUI y sus patrones; Liquid Glass pertenece a su sistema visual y no se imita en Android.
- Android móvil/tablet usa Material 3 en Compose, tematizado con la identidad ThisFrame. Material 3 permite adaptar roles de color, tipografía, formas y elevación tonal. Dynamic color puede ser opcional, sin desplazar el acento de marca. [Material 3 en Compose](https://developer.android.com/develop/ui/compose/designsystems/material3)
- Fire TV retiene marca, pero usa foco DPAD, filas, controles legibles y navegación de televisor.
- Compartir paleta, iconos propios, nombres de acciones y reglas de estado no significa compartir navegación ni componentes visuales.

| Patrón Apple | Decisión Android |
|---|---|
| Liquid Glass en navegación/controles | Superficies Material 3 y elevación tonal; no imitar efecto de vidrio. |
| Tab bar Apple | Navegación Material adecuada al ancho y número de destinos. |
| Sheets/popovers | Bottom sheets, diálogos o paneles Material según tarea. |
| Botones, campos y toggles | Componentes Compose Material 3 tematizados. |
| Paneles iPad | Layouts adaptativos Android, como lista-detalle según ancho. |
| Foco Apple TV | Estados DPAD/foco Android TV/Fire TV. |

Android 12+ ofrece color dinámico; considerarlo personalización secundaria, manteniendo contraste y reconocimiento de marca. [Layouts adaptativos Compose](https://developer.android.com/develop/ui/compose/build-adaptive-apps)

## D. Arquitectura multiplataforma

Diagrama lógico:

    Android móvil/tablet (Compose + Material 3) ─┐
                                                 ├─ Presentación y casos de uso
    Android TV/Fire TV (DPAD y foco) ────────────┘
                      │
        Core KMP opcional: modelos y reglas
                      │
       Repositorios / cache / APIs Android
            ├── Jellyfin
            ├── TMDB
            └── Radarr/Sonarr
        Playback Android: Media3

    Apps Apple (SwiftUI + AVFoundation)
        └── integración del Core KMP solo tras spike

Capas propuestas:

1. Modelos, IDs, serialización y errores de dominio.
2. Dominio: validaciones, reglas puras, deduplicación y recomendaciones.
3. Repositorios y networking: decisión KMP/nativo después del spike.
4. Datos Android: clientes, cache Room si hace falta, DataStore, Keystore, permisos y workers.
5. Playback Android: Media3, lifecycle, audio focus, pistas, capabilities y perfil Jellyfin.
6. UI móvil/tablet: Compose Material 3 y navegación adaptativa.
7. UI TV: pantalla de sala, foco, DPAD y navegación simplificada.
8. Targets: apps/manifests, permisos, IDs, recursos y canales separados.
9. Apple: seguir con UI y playback nativos; KMP se incorpora solo si reduce mantenimiento.

Estructura propuesta, todavía no creada:

    android/
      app-mobile/ app-tv/
      feature/{home,library,detail,search,player,settings}/
      core/{model,domain,network,design-system}/
      data/{jellyfin,tmdb,arr,local}/
      playback/{api,media3}/
      shared-kmp/
      docs/{architecture,adr,qa}/

Crear módulos cuando exista límite de ownership o testabilidad; no fragmentar cada pantalla. Flujo de playback: PlaybackInfo con perfil verificado → direct play/stream/transcode → Media3 → reporte de progreso a Jellyfin → reconciliación al recuperar conexión. Validar formatos según Media3 y hardware. [Formatos de ExoPlayer/Media3](https://developer.android.com/media/media3/exoplayer/supported-formats)

## E. Especificación Android móvil/tablet

Flujos MVP: añadir/probar servidor y login; Inicio/seguir viendo; biblioteca/detalle; reproducción/controles; progreso; favoritos; búsqueda; perfil/ajustes. TMDB/listas después del núcleo. *Arr, trailers, offline y descargas locales necesitan aprobación separada.

Interfaz:

- Compose + Material 3 para navegación, campos, botones, sheets, controles y accesibilidad.
- Tokens ThisFrame para Crimson Frame, fondos, tipografía y artwork.
- Navegación compacta en ventanas estrechas; rail/paneles en espacios amplios cuando ayuden al flujo.
- Grillas según ancho disponible; preservar estado al girar, redimensionar y volver del background.
- Gestos con controles alternativos visibles y accesibles.
- Modo claro/oscuro, texto escalable, TalkBack, etiquetas de acciones, orden de foco y reduced motion.

Persistencia y permisos:

- Keystore para tokens; DataStore para preferencias sin secretos; Room para cache durable justificada.
- WorkManager para tareas diferibles, no para mantener playback.
- Pedir permisos en contexto; no solicitar GPS.
- Explicar conexión a LAN; evaluar cleartext/TLS según servidor y política de Android.
- Cache offline identificada con fecha; no dar por confirmado un cambio remoto hasta respuesta Jellyfin.

Google Play: preparar AAB, Play App Signing, clave de subida, package name, versionCode/versionName, ficha, capturas, tracks de prueba y declaraciones de privacidad/Data Safety según SDKs y telemetría incluidos.

## F. Especificación Fire TV

Producto de sala enfocado en Inicio/seguir viendo, biblioteca, detalle, búsqueda, playback, pistas, calidad, favoritos y reanudación. Configuración avanzada de servidor y gestión *Arr se limita o posterga.

Interfaz/navegación:

- DPAD, Select, Back y Play/Pause cubren toda tarea esencial.
- Evaluar FF, rewind y botón menú sin depender de ellos.
- Foco visible y consistente; restaurarlo al volver de player, detalle y diálogos.
- Back cierra la capa actual y vuelve al origen esperado.
- Evitar que el foco se pierda fuera de pantalla al cambiar filas.
- Controles, textos, cargas y errores legibles desde sofá.
- Reducir entrada de texto; pairing por QR requiere backend no observado.

Compatibilidad:

- Fire TV y Android TV no son equivalentes en Google services, Leanback, voz/búsqueda y distribución.
- Manifest debe declarar soporte TV sin requerir touchscreen.
- Seleccionar dispositivos compatibles en Amazon Appstore.
- Probar Fire OS soportados y varias generaciones físicas.

Playback: validar perfiles Jellyfin, direct play/stream/transcode, HLS/DASH, decodificadores, audio focus, pistas, HDR, subtítulos, lifecycle y teclas multimedia. Revisar guía Amazon vigente para MediaButtonReceiver/audio focus.

## G. Matriz de funcionalidades compartidas

| Compartible como lógica/contrato | Android móvil/tablet | Solo TV | Local inicialmente |
|---|---|---|---|
| Modelos, parseo, validaciones, reglas puras, errores y casos de uso si KMP pasa | UI Material 3, gestos y layouts adaptativos | DPAD, foco, carruseles, navegación sala | Credenciales, servidores, tema/layout |
| Contrato de acciones Jellyfin, progreso y favoritos | Keystore, Room/DataStore y workers | Launcher y audio focus | Preferencias de reproducción |
| Tokens de marca y estados semánticos | TalkBack y navegación Android | VoiceView y legibilidad a distancia | Cola temporal |

La fuente de verdad para biblioteca, favoritos, listas y progreso es Jellyfin; compartir código no significa sincronizar preferencias.

## H. Datos y sincronización

| Dato | Fuente/política |
|---|---|
| Usuario, servidor y token | Jellyfin más storage seguro local; token separado por servidor, no replicado entre dispositivos. |
| Biblioteca, detalles, artwork | Jellyfin/TMDB; cache con expiración. |
| Favoritos, listas y progreso | Jellyfin; enviar y confirmar por API. |
| Preferencias de interfaz/playback | Locales inicialmente; sync futura requiere backend/contrato aprobado. |
| Solicitudes Radarr/Sonarr | Instancia del usuario; API key secreta local. |
| Continuidad Apple/Android/TV | Mismo usuario y servidor Jellyfin, con progreso confirmado. |

“Cuenta única” significa autenticarse con el mismo usuario Jellyfin; no se observó cuenta propia ThisFrame. No se garantiza continuidad entre cuentas/servidores diferentes ni durante desconexión. Mutaciones offline limitadas a acciones idempotentes o verificables; consultar estado antes de reintentar solicitudes *Arr.

Backend propio para pairing, perfil o sync de preferencias es una decisión separada por su coste, operación, seguridad y privacidad.

## I. Estrategia UX/UI multiplataforma

- Marca común: Crimson Frame (#D9364F), iconos propios, artwork, estados y tono.
- Apple: SwiftUI y patrones Apple.
- Android móvil/tablet: Material 3 nativo, con tema de marca. Liquid Glass no se replica.
- Fire TV: misma identidad, nueva jerarquía espacial, foco y escala.
- Accesibilidad: contraste, texto escalable, lectores de pantalla, foco visible y reduced motion.

Validar tokens del proyecto Apple antes de trasladarlos; AGENTS documenta colores hardcodeados residuales. El sistema compartido será una especificación de marca y semántica, no una librería visual idéntica en cada plataforma.

## J. Organización del equipo futuro

| Rol | Entregables/ownership | Límite principal |
|---|---|---|
| Coordinador/arquitecto | ADRs, contratos, orden de fases e integración | Revisa decisiones transversales. |
| Líder Android móvil | app-mobile, feature móvil, navegación y layouts | No altera UI TV/Apple sin coordinación. |
| Especialista TV/Fire | app-tv, foco, mando, manifest y optimización | Coordina Playback API; no modifica UI móvil. |
| Responsable KMP | shared-kmp, reglas/modelos e interop | commonMain sin UI ni dependencias Android. |
| Networking | Clientes Jellyfin/TMDB/*Arr, errores y fixtures | No crea backend propio implícito. |
| Playback | Media3, perfiles Jellyfin y matriz de medios | Spike en hardware antes de comprometer formatos. |
| UX/UI | Flujos y tokens para móvil, tablet y TV | Cierra interacciones antes de paralelizar. |
| Seguridad/privacidad | Secretos, permisos, storage, logs y revisión | Revisión previa a beta. |
| QA móvil / QA TV | Pruebas y matriz por plataforma | No firmar solo con emulador. |
| Integración/release | Gradle, CI, firma y tiendas | Un owner protege llaves y publica. |
| Documentación | Setup, soporte y release docs | Guías reproducibles. |

Coordinar por módulos y un integrador. Acordar contratos/fixtures antes de paralelizar, usar ADR para decisiones, PRs pequeñas por owner y revisión transversal. Un único responsable integra cambios conflictivos de build, playback y manifest. No guardar secretos en fixtures/logs. CI por PR y matriz física antes del release.

## K. QA, seguridad y rendimiento

Pruebas: unitarias de reglas/parsers; contract tests JSON; integración de red/cache/storage; UI Compose; playback con servidor de laboratorio; regresión; análisis de dependencias/secretos; accesibilidad automática y manual con TalkBack/VoiceView; profiling; smoke físico y assessment Amazon.

| Grupo de dispositivos | Cobertura planificada |
|---|---|
| Android móvil | API 26 propuesta, Android actual, gama baja/media/alta, Pixel/AOSP y Samsung. |
| Tablet/plegable | Tamaños compactos/grandes, retrato/paisaje, resize y multitarea. |
| Android TV | Dispositivo antiguo dentro del piso y reciente; 1080p/4K, mando. |
| Fire TV | Stick limitado, Fire TV 4K/4K Max reciente, Cube o TV integrado; Fire OS según hardware. |
| Red/Jellyfin | LAN sin internet, servidor remoto, TLS, latencia, desconexión, token inválido y transcode ocupado. |
| Media | H.264/H.265/AV1 según hardware, SDR/HDR, MP4/MKV/HLS/DASH, audio y subtítulos SRT/VTT/ASS/PGS. |
| Mandos/a11y | DPAD, Select, Back, Play/Pause, FF/rewind/menu opcionales, teclado, TalkBack y VoiceView. |

Objetivos preliminares sujetos a profiling: arranque p95 <3 s en móvil medio y <5 s en Fire TV de referencia; navegación/foco p95 <100 ms en pantallas calientes; primer cuadro en direct play LAN p95 <5 s; memoria fuera de playback ≤350 MB Fire TV y durante playback ≤500 MB como hipótesis a revisar por decoder; sin ANR/crashes en smoke. No son compromisos comerciales antes de medir.

Seguridad:

- TLS en servidores remotos; evaluar explícitamente HTTP local.
- Tokens aislados por servidor y protegidos con Keystore.
- Redactar tokens, keys y URLs privadas en logs.
- Permisos mínimos y solicitados en contexto.
- Revisar dependencias vulnerables, datos de telemetría y declaración Data Safety.
- No añadir analytics/push sin validar soporte Fire y decisión de producto.

## L. Distribución

### Google Play

AAB, Play App Signing, clave de subida protegida, identidad/package name, versionado, ficha/capturas por dispositivo, tracks internos/cerrados/producción y declaraciones de privacidad/Data Safety según SDKs reales. Confirmar target API y requisitos de developer verification antes de enviar.

### Amazon Appstore

Cuenta de desarrollador, listing, binario APK/AAB según flujo vigente, firma/versionado, metadata/capturas, selección manual de dispositivos, manifest/launcher y pruebas Amazon. Ejecutar pre-submission assessment y validar físicamente. Fire OS y Vega OS son tracks separados; Vega queda fuera del alcance.

Amazon documenta requisitos de submission y filtrado por dispositivo. [Envío a Amazon Appstore](https://developer.amazon.com/docs/app-submission/submitting-apps-to-amazon-appstore), [compatibilidad Fire OS](https://developer.amazon.com/docs/app-submission/device-filtering-and-compatibility)

Las tiendas, firmas, revisión, segmentación y APIs son distintas; publicar en una no garantiza soporte ni aprobación en la otra. Confirmar restricciones territoriales de medios/offline antes de habilitar descargas en Fire TV. [FAQ de Fire TV](https://www.developer.amazon.com/docs/fire-tv/faq-general)

## M. Roadmap de implementación futura

Esfuerzos en semanas-persona, estimación preliminar:

| Fase | Objetivo, tareas y roles | Dependencias | Esfuerzo | Criterio/riesgo |
|---|---|---|---:|---|
| 0. Completar auditoría/prioridades | Recorrer pantallas/APIs/pruebas; PM, arquitectura, UX, backend | Este plan y repo Apple | 1–2 | Inventario y MVP validados; riesgo de asumir funciones. |
| 1. Spikes | Compose adaptativo, foco TV, KMP/interop Apple, Media3/Jellyfin; Android, TV, core, playback | Fase 0, hardware y server | 2–4 | Informes, go/no-go y matriz de medios; riesgo de formatos no soportados. |
| 2. Contratos y ADR | Modelos, errores, sync, diseño, threat model; arquitectura/core/security | Spikes | 1–2 | ADR, fixtures y aceptación aprobados. |
| 3. Fundaciones | Gradle, CI, variants, storage, logging redacted; Android/integración | Fase 2 | 2–3 | Builds instalables móvil/TV sin secretos en logs. |
| 4. Core/servicios | Login/multiserver, Jellyfin, cache/error; core/backend | Fase 3 | 3–5 | Login y biblioteca contract-tested; riesgo de APIs divergentes. |
| 5. Playback vertical | PlaybackInfo, perfiles, Media3, pistas, progreso; playback/QA | Spike + fase 4 | 3–5 | Playback real validado en dispositivos. |
| 6. Android MVP | Home, biblioteca, detalle, favoritos, búsqueda, player, perfil; Android/UX/QA | Fases 3–5 | 4–6 | Flujos completos y layouts adaptativos. |
| 7. TV MVP | Home, detalle, search, player, foco/Back; TV/playback/QA | Contratos y playback | 4–6 | Flujos esenciales por mando; TV OS diferenciados. |
| 8. Funciones secundarias | TMDB, listas, segmentos, *Arr; backend/core/UX | MVP y aprobación | 2–5 | Términos, keys y scope revisados. |
| 9. Sync/hardening | Reintentos, concurrencia, progreso, privacidad; core/backend/security | Fases 4–8 | 2–3 | Estado compartido confirmado por Jellyfin. |
| 10. Perf/a11y/security | Profiling, TalkBack/VoiceView, dependencias; QA/perf/security | Integración estable | 2–4 | Defectos bloqueantes cerrados y metas medidas. |
| 11. Beta privada | Play internal/closed, Amazon beta/sideload y triage; release/QA/PM | Fase 10 y cuentas de tienda | 2–4 calendario | Sign-off independiente por plataforma. |
| 12. Publicación gradual | AAB, Amazon binary/listing, capturas y compatibilidad; release/QA | Beta aceptada | 1–2 | Aprobación de cada canal y smoke post-release. |
| 13. Mantenimiento | Compatibilidad, seguridad, soporte y actualizaciones; owners | Publicación | Continuo | Dueños y ciclo de mantenimiento definidos. |

### Paralelismo y secuencia

- Auditoría y exploración visual parcialmente paralelas.
- La arquitectura espera resultados de spikes KMP, TV y Media3.
- Móvil y TV pueden implementarse paralelamente tras fijar contratos y playback, con ownership por módulo.
- El slice de playback es dependencia de ambos reproductores.
- QA se integra durante el desarrollo; sign-off, beta y publicación esperan integración, seguridad y pruebas físicas.

## Decisiones que requieren aprobación antes de implementación

1. Confirmar cliente Jellyfin sin cuenta propia de ThisFrame.
2. Cerrar qué funciones entran al MVP Fire TV.
3. Aclarar si “descargas” significa solicitudes *Arr, archivos offline o ambos.
4. Validar minSdk 26 y Fire OS 7 como mínimos.
5. Autorizar el spike KMP antes de elegir compartir lógica con Apple.
6. Definir provisión de TMDB y credenciales *Arr.
7. Decidir si Android TV/Google TV entra en primera publicación.
8. Elegir hardware físico y regiones de prueba.
9. Decidir si dynamic color Android se ofrece como opción, sin desplazar la marca.

## Fuentes oficiales consultadas

- [Amazon Fire OS Overview](https://developer.amazon.com/docs/fire-tv/fire-os-overview)
- [Diferencias Fire TV y Android TV](https://developer.amazon.com/docs/fire-tv/differences-from-android-tv-development)
- [Criterios de prueba Amazon Appstore](https://developer.amazon.com/docs/app-submission/test-criteria)
- [Envío a Amazon Appstore](https://developer.amazon.com/docs/app-submission/submitting-apps-to-amazon-appstore)
- [Device filtering de Fire OS](https://developer.amazon.com/docs/app-submission/device-filtering-and-compatibility)
- [Target API Google Play](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en-en)
- [Material 3 en Compose](https://developer.android.com/develop/ui/compose/designsystems/material3)
- [Layouts adaptativos Compose](https://developer.android.com/develop/ui/compose/build-adaptive-apps)
- [Formatos Media3/ExoPlayer](https://developer.android.com/media/media3/exoplayer/supported-formats)
- [Apple HIG: materiales y Liquid Glass](https://developer.apple.com/design/human-interface-guidelines/materials)

Revisar de nuevo políticas, Fire OS, APIs y dependencias al cerrar decisiones técnicas y antes de cada envío a tienda. Este documento es un plan y no certifica compatibilidad.

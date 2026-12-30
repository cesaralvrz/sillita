# 🪑 Sillita

**El lugar para todo lo que aún no sabes dónde poner.**

Sillita es una aplicación gratuita y open-source para macOS (macOS 14 Sonoma o superior) inspirada en *la silla del dormitorio* donde acumulas la ropa hasta que toca recoger. Coloca una pequeña silla flotante en tu escritorio que va llenándose visualmente de ropa a medida que acumulas capturas, fotos, vídeos, documentos y carpetas — y cuando quieras, haz clic en ella para revisarlo todo o recogerlo en segundos.

---

## ✨ Qué hace Sillita

- **Silla reposicionable en el escritorio**: Arrástrala a cualquier rincón de tu pantalla (o entre monitores). Su posición se guarda automáticamente y puedes elegir su tamaño y si vive *en el escritorio* o *siempre visible*.
- **4 estados visuales**: La silla empieza vacía y va acumulando prendas conforme sube el número de archivos (`0`, `1–5`, `6–19`, `20+`), junto a un contador discreto.
- **Dos modos de captura** (a elegir en Configuración):
  - **Manual**: Arrastra cualquier archivo o carpeta desde Finder, Escritorio o el navegador directamente sobre la silla.
  - **Automático**: Todo archivo nuevo que llegue a tu `~/Desktop` pasa automáticamente a la silla (esperando a que terminen descargas o capturas incompletas).
- **Explorador de archivos integrado**:
  - Búsqueda instantánea, filtros por categoría y ordenación.
  - **Vista rápida nativa (Quick Look)** con la barra espaciadora o un clic.
  - Abrir, mostrar en Finder, devolver al escritorio, mover a la papelera o arrastrar hacia fuera a cualquier otra app.
- **Recoger (organización en un clic)**:
  - **100 % local y sin IA**: Agrupa automáticamente en carpetas limpias (`Capturas`, `Imágenes`, `Documentos`, `Vídeos`, `Audio`, `Carpetas`, `Comprimidos`, `Código`, `Otros`) con vista previa, checkboxes, nombres editables y opción de **Deshacer**.
  - **Integración opcional con Claude**: Si quieres organizaciones más complejas (por proyecto, cliente, trabajo/personal…), puedes conectar tu **Claude CLI local** o una **API Key de Anthropic** (guardada de forma segura en el Llavero de macOS). Solo se envían nombres y metadatos, **nunca el contenido de tus archivos**.
- **Modo claro y oscuro**: Sigue la apariencia de macOS por defecto, o elige *Claro* u *Oscuro* en Configuración.
- **Sin App Store, sin cuentas, sin telemetría**: Tus archivos viven siempre en tu Mac (`~/Library/Application Support/Sillita/Chair`).

---

## 📦 Descarga e instalación

### Desde Releases (DMG)
1. Descarga el último archivo `Sillita-<versión>.dmg` desde la sección **Releases** del repositorio.
2. Abre el `.dmg` y arrastra **Sillita.app** a la carpeta **Aplicaciones**.
3. Al ser una app open-source distribuida fuera de la App Store, la primera vez que la abras macOS puede mostrar un aviso de Gatekeeper: haz **clic derecho → Abrir** sobre `Sillita.app` (o permítela en *Ajustes del Sistema → Privacidad y seguridad*).

### Compilar desde el código fuente

Requiere **macOS 14.0+** y **Xcode 16+ / Swift 6.0+**.

```bash
git clone https://github.com/cesaralvrz/sillita.git
cd sillita

# Ejecutar tests
swift test

# Ejecutar directamente en modo desarrollo
swift run SillitaApp

# Construir Sillita.app en dist/Sillita.app
./scripts/build-app.sh

# Empaquetar instalador en dist/Sillita-0.1.0.dmg
./scripts/package-dmg.sh
```

---

## 🏗️ Arquitectura

El proyecto está estructurado como un paquete Swift 6 limpio con tres módulos:

- `Sources/SillitaCore`: Modelos (`ChairStage`, `FileCategory`, `SillitaItem`, `SillitaSettings`, `OrganizationPlan`), almacenamiento persistente seguro (`ChairStorageManager`), vigilante de escritorio con debounce (`DesktopWatcher`) y organizador local (`LocalOrganizer`).
- `Sources/SillitaAI`: Integración opcional con Claude (`ClaudeOrganizer`, soporte para Claude CLI local y Anthropic Messages API, `KeychainStore`, `ClaudePromptBuilder` solo con metadatos, `ClaudeResponseParser`).
- `Sources/SillitaApp`: Interfaz nativa macOS en SwiftUI + AppKit (panel transparente reposicionable `ChairPanelController`, barra de menú `MenuBarController`, ventana principal cálida, Quick Look nativo y configuración).
- `Tests/`: Suite de tests unitarios con Swift Testing (`SillitaCoreTests` y `SillitaAITests`).

---

## 📄 Licencia

Distribuido bajo licencia MIT. Consulta [LICENSE](LICENSE) para más detalles.

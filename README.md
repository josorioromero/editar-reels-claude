# Editar reels con Claude

Una skill para que Claude edite tus reels: tú grabas hablando a cámara y Claude corta, pone subtítulos, gráficos, música y efectos. La primera vez te guía con un tutorial. **No hace falta saber programar.**

## Qué necesitas
- Un Mac con unos 10 GB libres.
- La app de Claude para Mac: https://claude.com/download
- Un plan de Claude de pago (Pro o superior).

## Instalarla

Guía sencilla con botón de descarga: https://josorioromero.github.io/editar-reels-claude/

**1. Descarga la skill.** Entra en [**Releases**](../../releases/latest) y pulsa **`editar-reels.zip`**. No uses el botón verde «Code» ni los archivos «Source code». Si Safari descomprime el zip al bajarlo y te deja una carpeta, haz clic derecho en ella → **Comprimir**.

**2. Súbela a Claude.** En la app de Claude:
   1. Ve a **Settings → Capabilities** y activa la ejecución de código y creación de archivos.
   2. Pulsa **Plugins** en la barra lateral → **Add** → **Upload plugin** (en español, **Subir un plugin**) y elige el zip.
      (Si en tu app aparece **Customize**: **Customize → Skills → + → Create skill → Upload a skill**.)

**3. Abre la pestaña Code.** Crea una sesión nueva (**+ New**), que sea **Local**, y elige tu carpeta **Documentos**. Es un chat como el de siempre, pero con permiso para trabajar en tu Mac.

**4. Escribe esto:**

> Acabo de instalar la skill editar-reels. Empieza el tutorial.

Claude te preguntará tu nombre y te llevará paso a paso. Las órdenes las ejecuta Claude; tú solo le das permiso.

## Así será tu primera vez

![Recreación acelerada: Claude pregunta tu nombre, pide permiso para instalar, explica tus carpetas y te invita a pedir tu primer reel](docs/primera-vez-v2.gif)

*Recreación acelerada; los botones de tu app pueden verse distintos.*

## Si algo no va
- **La skill no aparece en Code:** cierra la app, vuelve a abrirla y crea otra sesión con la misma cuenta. Si sigue sin salir, arrastra el zip a la sesión y escribe: «Instala esta skill».
- **Se cortó a medias:** abre otra sesión y escribe «Sigue con el tutorial». Retoma donde lo dejaste.
- **Cualquier otra cosa:** cuéntaselo a Claude con tus palabras.

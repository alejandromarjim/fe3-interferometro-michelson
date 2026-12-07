# Interferómetro de Michelson

*[English below](#english)*

Programa para ver en directo la cámara del interferómetro, medir la intensidad en un punto y grabar vídeos de los anillos.

| Archivo | Para qué |
|---|---|
| `control_camera_fast.m` | Interfaz con la imagen en vivo, la intensidad en un punto y grabación de vídeo. Ejecútelo escribiendo `control_camera_fast` en MATLAB. |

**Programas necesarios**
- MATLAB con *Image Acquisition Toolbox* e *Image Processing Toolbox*.
- El paquete de soporte de *Image Acquisition Toolbox* para cámaras genéricas (adaptador `winvideo`): en MATLAB, *Home → Add-Ons → Get Hardware Support Packages*, buscar «OS Generic Video Interface».
- Fiji (ImageJ), para analizar los vídeos: https://imagej.net/software/fiji/downloads

**Antes de empezar:** el programa abre la cámara número 2 (`id = 2`, línea 5). Si solo hay una cámara conectada, o la del interferómetro tiene otro número, cámbielo. Con `imaqhwinfo('winvideo')` se ven las cámaras disponibles.

**Descargar:** botón verde «Code» → «Download ZIP». Descomprima la carpeta y ábrala en MATLAB como carpeta de trabajo.

---

Física Experimental III · Grado en Física · Universidad de Castilla-La Mancha (Toledo). El guion completo de la práctica está en el Campus Virtual.

<a id="english"></a>
## English: Michelson Interferometer

Program to view the interferometer camera live, measure the intensity at a point and record videos of the rings.

| File | Purpose |
|---|---|
| `control_camera_fast.m` | Interface with the live image, the intensity at a point and video recording. Run it by typing `control_camera_fast` in MATLAB. |

**Required software**
- MATLAB with the *Image Acquisition Toolbox* and the *Image Processing Toolbox*.
- The *Image Acquisition Toolbox* support package for generic cameras (`winvideo` adaptor): in MATLAB, *Home → Add-Ons → Get Hardware Support Packages*, search for “OS Generic Video Interface”.
- Fiji (ImageJ), to analyse the videos: https://imagej.net/software/fiji/downloads

**Before starting:** the program opens camera number 2 (`id = 2`, line 5). If only one camera is connected, or the interferometer camera has another number, change it. `imaqhwinfo('winvideo')` lists the available cameras.

The comments and the interface of the program are in Spanish.

**Download:** green “Code” button → “Download ZIP”. Unzip the folder and open it in MATLAB as the working folder.

---

Experimental Physics III · BSc in Physics · University of Castilla-La Mancha (Toledo). The full lab script is on the Virtual Campus.

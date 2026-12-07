# Interferómetro de Michelson

*[English below](#english)*

Programas para ver en directo la cámara del interferómetro, medir la intensidad en un punto mientras se mueve el espejo y grabar fotogramas de los anillos. Se puede trabajar en **MATLAB** o en **Python**: los dos hacen lo mismo.

Para analizar los vídeos también se usa Fiji (ImageJ): https://imagej.net/software/fiji/downloads

**Carpetas:** elija la de MATLAB o la de Python; las dos hacen lo mismo.
- `matlab/`: los programas de MATLAB.
- `python/`: los mismos programas en Python, como archivos `.py` y como cuadernos de Jupyter `.ipynb`, y `requirements.txt` con las librerías.

**Descargar:** botón verde «Code» → «Download ZIP» y descomprima la carpeta.

## Opción 1: MATLAB (carpeta `matlab/`)

| Archivo | Para qué |
|---|---|
| `matlab/control_camera_fast.m` | Interfaz con la imagen en vivo, la intensidad en un punto, grabación de vídeo y captura de series de imágenes. Ejecútela desde la carpeta `matlab` escribiendo `control_camera_fast`. |

**Necesita:** MATLAB con *Image Acquisition Toolbox* e *Image Processing Toolbox*, y el paquete de soporte para cámaras genéricas (adaptador `winvideo`): *Home → Add-Ons → Get Hardware Support Packages*, buscar «OS Generic Video Interface». El programa abre la cámara número 2 (`id = 2`, línea 5); con `imaqhwinfo('winvideo')` se ven las disponibles.

## Opción 2: Python (carpeta `python/`, sin MATLAB)

| Archivo | Para qué |
|---|---|
| `python/control_camara.py` | La misma interfaz que el programa de MATLAB (vista en vivo, intensidad en un punto, grabación y captura). Clic sobre la imagen para elegir el punto. `python control_camara.py --simular` la prueba sin cámara, con anillos sintéticos. |
| `python/control_camara.ipynb` | Cuaderno paso a paso: ver la imagen, elegir el punto, registrar su intensidad frente al tiempo y grabar fotogramas. Con `SIMULAR = True` funciona sin cámara. |

**Librerías** (`python/requirements.txt`): numpy, matplotlib, opencv-python y jupyter. En OpenCV las cámaras se numeran desde 0: la cámara 2 de MATLAB suele ser aquí la 1 (`ID_CAMARA`). La cámara ImagingSource necesita su driver de Windows instalado.

**Instalación (una vez):**
1. Instale Python 3.9 o posterior. Lo más sencillo es [Anaconda](https://www.anaconda.com/download), que ya trae casi todo; también vale Python de [python.org](https://www.python.org/downloads/).
2. Abra una terminal (en Windows, *Anaconda Prompt*), entre en la carpeta `python/` del repositorio e instale las librerías:
   ```
   pip install -r requirements.txt
   ```

**Uso:** los archivos `.py` se ejecutan con `python archivo.py` desde la carpeta `python/`. Los cuadernos `.ipynb` se abren con Jupyter (`jupyter notebook` o `jupyter lab` en la carpeta `python/`), con VS Code o subiéndolos a Google Colab; se ejecutan celda a celda (Mayús + Intro). Los cuadernos que usan la cámara deben ejecutarse en el ordenador del laboratorio, no en Google Colab.

---

Física Experimental III · Grado en Física · Universidad de Castilla-La Mancha (Toledo). El guion completo de la práctica está en el Campus Virtual.

<a id="english"></a>
# English: Michelson Interferometer

Programs to view the interferometer camera live, measure the intensity at a point while the mirror moves and record frames of the rings. You can work in **MATLAB** or in **Python**: both do the same.

Fiji (ImageJ) is also used to analyse the videos: https://imagej.net/software/fiji/downloads

**Folders:** choose the MATLAB one or the Python one; both do the same.
- `matlab/`: the MATLAB programs.
- `python/`: the same programs in Python, as `.py` files and as Jupyter notebooks `.ipynb`, and `requirements.txt` with the libraries.

**Download:** green “Code” button → “Download ZIP” and unzip the folder.

## Option 1: MATLAB (`matlab/` folder)

| File | Purpose |
|---|---|
| `matlab/control_camera_fast.m` | Interface with the live image, the intensity at a point, video recording and capture of image series. Run it from the `matlab` folder by typing `control_camera_fast`. |

**Requires:** MATLAB with the *Image Acquisition Toolbox* and the *Image Processing Toolbox*, and the support package for generic cameras (`winvideo` adaptor): *Home → Add-Ons → Get Hardware Support Packages*, search for “OS Generic Video Interface”. The program opens camera number 2 (`id = 2`, line 5); `imaqhwinfo('winvideo')` lists the available cameras. Its interface is in Spanish.

## Option 2: Python (`python/` folder, without MATLAB)

| File | Purpose |
|---|---|
| `python/control_camara.py` | The same interface as the MATLAB program (live view, intensity at a point, recording and capture). Click on the image to choose the point. `python control_camara.py --simular` tries it without a camera, with synthetic rings. |
| `python/control_camara.ipynb` | Step-by-step notebook: view the image, choose the point, record its intensity against time and record frames. With `SIMULAR = True` it works without a camera. |

**Libraries** (`python/requirements.txt`): numpy, matplotlib, opencv-python and jupyter. In OpenCV cameras are numbered from 0: MATLAB's camera 2 is usually 1 here (`ID_CAMARA`). The ImagingSource camera needs its Windows driver installed. Comments and labels are in Spanish.

**Installation (once):**
1. Install Python 3.9 or later. The easiest option is [Anaconda](https://www.anaconda.com/download), which already includes almost everything; Python from [python.org](https://www.python.org/downloads/) also works.
2. Open a terminal (on Windows, *Anaconda Prompt*), go into the `python/` folder of the repository and install the libraries:
   ```
   pip install -r requirements.txt
   ```

**Usage:** the `.py` files run with `python file.py` from the `python/` folder. The `.ipynb` notebooks open with Jupyter (`jupyter notebook` or `jupyter lab` in the `python/` folder), with VS Code or by uploading them to Google Colab; run them cell by cell (Shift + Enter). The notebooks that use the camera must run on the lab computer, not on Google Colab.

---

Experimental Physics III · BSc in Physics · University of Castilla-La Mancha (Toledo). The full lab script is on the Virtual Campus.

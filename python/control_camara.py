# control_camara.py  (Fisica Experimental III, interferometro de Michelson)
# Version en Python de control_camera_fast.m: imagen en vivo de la camara,
# intensidad en un punto frente al tiempo, grabacion de video (fotogramas
# PNG) y captura de series de imagenes.
#
# Uso:
#     python control_camara.py              (con la camara)
#     python control_camara.py --simular    (sin camara: anillos sinteticos)
#
# Clic sobre la imagen para elegir el punto cuya intensidad se dibuja.
import sys
import os
import time
from datetime import datetime
import numpy as np
import cv2
import matplotlib.pyplot as plt
from matplotlib.widgets import Button, TextBox, RadioButtons

# --- CONFIGURACION DE HARDWARE ---
# En OpenCV las camaras se numeran desde 0 (en MATLAB, desde 1):
# la camara 2 de MATLAB suele ser aqui la 1.
ID_CAMARA = 1
SIMULAR = '--simular' in sys.argv
PERIODO_NORMAL = 100       # ms entre fotogramas en la vista previa (10 FPS)
UPDATE_FREQ = 5            # actualizar la grafica cada 5 muestras


class CamaraSimulada:
    """Anillos de interferencia que se mueven, para probar sin camara."""

    def __init__(self, alto=480, ancho=640):
        y, x = np.mgrid[0:alto, 0:ancho]
        self.r2 = ((x - ancho / 2)**2 + (y - alto / 2)**2) / 900.0
        self.t0 = time.time()
        self.props = {}

    def read(self):
        fase = 2 * np.pi * 0.5 * (time.time() - self.t0)   # 0.5 anillos/s
        I = 127 + 100 * np.cos(self.r2 + fase)
        I += np.random.normal(0, 3, I.shape)
        return True, np.clip(I, 0, 255).astype(np.uint8)

    def get(self, prop):
        return self.props.get(prop, 0)

    def set(self, prop, valor):
        self.props[prop] = valor
        return True

    def release(self):
        pass


def abrir_camara():
    if SIMULAR:
        return CamaraSimulada()
    api = cv2.CAP_DSHOW if sys.platform.startswith('win') else cv2.CAP_ANY
    cam = cv2.VideoCapture(ID_CAMARA, api)
    if not cam.isOpened():
        sys.exit(f'Error de hardware: no se pudo abrir la camara {ID_CAMARA}. '
                 'Pruebe con otro ID_CAMARA o use --simular.')
    # Exposicion manual (como ExposureMode = 'manual' en MATLAB).
    # Con DirectShow (Windows), 0.25 significa manual y 0.75 automatica.
    cam.set(cv2.CAP_PROP_AUTO_EXPOSURE, 0.25)
    return cam


def leer_gris(cam):
    ok, img = cam.read()
    if not ok:
        return None
    if img.ndim == 3:
        img = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    return img


class Interfaz:
    def __init__(self, cam):
        self.cam = cam
        self.activo = False
        self.grabando = False
        self.frames = []
        self.buffer = []
        self.contador = 0
        self.hImagen = None
        self.carpeta = ''

        self.fig = plt.figure('Michelson: control de la camara (Python)',
                              figsize=(13, 8))
        # Ejes para el video y para la intensidad en un punto
        self.ax = self.fig.add_axes([0.05, 0.45, 0.6, 0.5])
        self.ax.axis('off')
        self.axI = self.fig.add_axes([0.07, 0.27, 0.58, 0.14])
        self.axI.set_xlabel('Muestra')
        self.axI.set_ylabel('Intensidad')
        self.axI.set_title('Evolucion temporal de la intensidad')
        self.axI.grid(True)
        (self.linea,) = self.axI.plot([], [], 'b.-')

        def caja(rect, etiqueta, valor):
            t = TextBox(self.fig.add_axes(rect), etiqueta, initial=str(valor))
            return t

        # --- Propiedades de la camara ---
        self.fig.text(0.70, 0.95, 'Propiedades de la camara', weight='bold')
        self.tBrillo = caja([0.80, 0.90, 0.12, 0.035], 'Brillo: ',
                            self.cam.get(cv2.CAP_PROP_BRIGHTNESS))
        self.tExpo = caja([0.80, 0.85, 0.12, 0.035], 'Exposicion: ',
                          self.cam.get(cv2.CAP_PROP_EXPOSURE))
        self.tGan = caja([0.80, 0.80, 0.12, 0.035], 'Ganancia: ',
                         self.cam.get(cv2.CAP_PROP_GAIN))
        self.bStart = Button(self.fig.add_axes([0.72, 0.74, 0.20, 0.045]),
                             'START', color='#66cc66')
        self.bStart.on_clicked(self.start)

        # --- Grabacion de video ---
        self.fig.text(0.70, 0.69, 'Grabacion de video', weight='bold')
        self.rModo = RadioButtons(self.fig.add_axes([0.70, 0.60, 0.11, 0.08]),
                                  ('Por tiempo', 'Por frames'))
        self.tSeg = caja([0.88, 0.645, 0.06, 0.035], 'Segundos: ', 5)
        self.tFrames = caja([0.88, 0.60, 0.06, 0.035], 'Frames: ', 100)
        self.fig.text(0.70, 0.575, 'FPS de grabacion:')
        self.rFPS = RadioButtons(self.fig.add_axes([0.70, 0.47, 0.11, 0.10]),
                                 ('15', '30', '60', 'Maximo'), active=1)
        self.bRec = Button(self.fig.add_axes([0.83, 0.50, 0.13, 0.05]),
                           'START RECORDING', color='#cc3333')
        self.bRec.on_clicked(self.boton_grabar)

        # --- Intensidad en un punto ---
        self.fig.text(0.70, 0.42, 'Intensidad en un punto', weight='bold')
        self.tX = caja([0.73, 0.37, 0.07, 0.035], 'X: ', 320)
        self.tY = caja([0.85, 0.37, 0.07, 0.035], 'Y: ', 240)
        self.tMax = caja([0.80, 0.32, 0.07, 0.035], 'Max. puntos: ', 100)
        self.bStop = Button(self.fig.add_axes([0.72, 0.25, 0.20, 0.045]),
                            'STOP', color='#cc4d4d')
        self.bStop.on_clicked(self.stop)

        # --- Captura de imagenes ---
        self.fig.text(0.05, 0.17, 'Captura de imagenes', weight='bold')
        self.tN = caja([0.16, 0.10, 0.08, 0.04], 'N.o imagenes: ', 10)
        self.bCap = Button(self.fig.add_axes([0.30, 0.10, 0.18, 0.045]),
                           'CAPTURE BATCH', color='#3399ff')
        self.bCap.on_clicked(self.capturar)

        self.estado = self.fig.text(0.05, 0.03, 'Pulse START.', color='gray')
        self.timer = self.fig.canvas.new_timer(interval=PERIODO_NORMAL)
        self.timer.add_callback(self.tick)
        self.fig.canvas.mpl_connect('button_press_event', self.clic)
        self.fig.canvas.mpl_connect('close_event', self.cerrar)

    # ---------- utilidades ----------
    def aviso(self, texto):
        print(texto)
        self.estado.set_text(texto)
        self.fig.canvas.draw_idle()

    def num(self, caja, defecto=np.nan):
        try:
            return float(caja.text)
        except ValueError:
            return defecto

    def periodo(self, ms):
        self.timer.stop()
        self.timer.interval = max(1, int(ms))
        self.timer.start()

    # ---------- callbacks ----------
    def start(self, _=None):
        if self.activo:
            return
        for prop, caja in ((cv2.CAP_PROP_BRIGHTNESS, self.tBrillo),
                           (cv2.CAP_PROP_EXPOSURE, self.tExpo),
                           (cv2.CAP_PROP_GAIN, self.tGan)):
            v = self.num(caja)
            if not np.isnan(v):
                self.cam.set(prop, v)
        img0 = leer_gris(self.cam)
        if img0 is None:
            self.aviso('Error en START: la camara no devuelve imagen.')
            return
        self.ax.clear()
        self.ax.axis('off')
        self.hImagen = self.ax.imshow(img0, cmap='gray', vmin=0, vmax=255)
        (self.marca,) = self.ax.plot([self.num(self.tX)], [self.num(self.tY)],
                                     'r+', ms=15, mew=2)
        self.buffer = []
        self.contador = 0
        self.linea.set_data([], [])
        self.activo = True
        self.periodo(PERIODO_NORMAL)
        self.aviso(f'Vista previa iniciada ({1000 / PERIODO_NORMAL:.0f} FPS).')

    def stop(self, _=None):
        if self.grabando:
            self.parar_grabacion()
        self.timer.stop()
        self.activo = False
        self.aviso('Vista previa detenida.')

    def clic(self, ev):
        if ev.inaxes is self.ax and ev.xdata is not None:
            self.tX.set_val(str(int(round(ev.xdata))))
            self.tY.set_val(str(int(round(ev.ydata))))
            self.buffer = []

    def boton_grabar(self, _=None):
        if not self.activo:
            self.aviso('Pulse START antes de grabar.')
            return
        if self.grabando:
            self.parar_grabacion()
            return
        por_tiempo = self.rModo.value_selected == 'Por tiempo'
        valor = self.num(self.tSeg if por_tiempo else self.tFrames)
        if np.isnan(valor) or valor <= 0:
            self.aviso('Escriba un valor mayor que 0.')
            return
        fps = self.rFPS.value_selected
        ms = 1 if fps == 'Maximo' else 1000 / float(fps)
        etiqueta = 'maxima' if fps == 'Maximo' else fps
        marca = datetime.now().strftime('%Y-%m-%d_%H%M%S')
        if por_tiempo:
            self.carpeta = f'Recording_{marca}_{valor:g}s_{etiqueta}fps'
        else:
            self.carpeta = f'Recording_{marca}_{valor:g}frames_{etiqueta}fps'
        os.makedirs(self.carpeta, exist_ok=True)
        self.frames = []
        self.modo_tiempo = por_tiempo
        self.objetivo = valor
        self.t_inicio = time.time()
        self.grabando = True
        self.bRec.label.set_text('RECORDING...')
        self.periodo(ms)
        self.aviso(f'Grabacion iniciada ({etiqueta} FPS) en {self.carpeta}')

    def parar_grabacion(self):
        if not self.grabando:
            return
        self.grabando = False
        duracion = time.time() - self.t_inicio
        self.periodo(PERIODO_NORMAL)
        n = len(self.frames)
        for i, f in enumerate(self.frames, start=1):
            cv2.imwrite(os.path.join(self.carpeta, f'Frame_{i:04d}.png'), f)
        if n == 0:
            os.rmdir(self.carpeta)
        self.frames = []
        self.bRec.label.set_text('START RECORDING')
        self.aviso(f'Grabacion completada: {n} frames guardados en '
                   f'{self.carpeta}. FPS efectivos: {n / duracion:.1f}')

    def tick(self):
        if not self.activo:
            return
        img = leer_gris(self.cam)
        if img is None:
            return
        self.hImagen.set_data(img)
        if self.grabando:
            self.frames.append(img.copy())
            if self.modo_tiempo:
                if time.time() - self.t_inicio >= self.objetivo:
                    self.parar_grabacion()
            else:
                self.bRec.label.set_text(
                    f'RECORDING... ({len(self.frames)}/{self.objetivo:g})')
                if len(self.frames) >= self.objetivo:
                    self.parar_grabacion()

        x, y = self.num(self.tX), self.num(self.tY)
        maxP = self.num(self.tMax)
        h, w = img.shape
        if np.isnan(x) or np.isnan(y) or np.isnan(maxP) or maxP < 1:
            return
        x, y = int(round(x)), int(round(y))
        if not (0 <= x < w and 0 <= y < h):
            return
        self.marca.set_data([x], [y])
        self.buffer.append(float(img[y, x]))
        self.contador += 1
        freq = UPDATE_FREQ * (3 if self.grabando else 1)
        if self.contador >= freq or len(self.buffer) >= maxP:
            n = np.arange(1, len(self.buffer) + 1)
            self.linea.set_data(n, self.buffer)
            self.axI.set_xlim(0, maxP + 1)
            self.axI.set_ylim(0, 260)
            self.axI.set_title(f'({x},{y}) - {len(self.buffer)}/{maxP:g}')
            self.fig.canvas.draw_idle()
            self.contador = 0
        if len(self.buffer) >= maxP:
            self.buffer = []

    def capturar(self, _=None):
        if not self.activo:
            self.aviso('Pulse START antes de capturar.')
            return
        n = int(self.num(self.tN, 0))
        if n <= 0:
            return
        carpeta = 'Image_' + datetime.now().strftime('%Y-%m-%d_%H%M%S')
        os.makedirs(carpeta, exist_ok=True)
        for i in range(1, n + 1):
            img = leer_gris(self.cam)
            cv2.imwrite(os.path.join(carpeta, f'Image_{i:03d}.png'), img)
            time.sleep(0.05)
        self.aviso(f'Guardado con exito en {carpeta}')

    def cerrar(self, _=None):
        if self.grabando:
            self.parar_grabacion()
        self.timer.stop()
        self.cam.release()


if __name__ == '__main__':
    gui = Interfaz(abrir_camara())
    plt.show()

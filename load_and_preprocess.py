import os
import glob
import numpy as np
from scipy.io import loadmat
from scipy.signal import spectrogram
from sklearn.preprocessing import LabelEncoder, OneHotEncoder
from sklearn.model_selection import train_test_split
from tqdm import tqdm
import h5py

# --- 1. Parámetros de Configuración ---
DATASET_DIR = 'dataset_v1'
# Parámetros del Espectrograma (¡deben coincidir con la entrada de la CNN!)
NPERSEG = 128  # Longitud de cada segmento FFT
NOVERLAP = 64  # Superposición de segmentos (NPERSEG // 2)

# --- 2. Encontrar Clases y Archivos ---
# Encuentra las carpetas de clases (Clean, SweepJamming, etc.)
class_names = sorted([d for d in os.listdir(DATASET_DIR) 
                      if os.path.isdir(os.path.join(DATASET_DIR, d))])

if not class_names:
    raise FileNotFoundError(f"No se encontraron directorios de clases en {DATASET_DIR}")

print(f"Clases encontradas: {class_names}")

X_data = [] # Lista para los espectrogramas
y_data = [] # Lista para las etiquetas (labels)

# --- 3. Bucle de Carga y Pre-procesamiento ---
print("Iniciando carga y pre-procesamiento (cálculo de espectrogramas)...")
for class_name in class_names:
    print(f"Procesando clase: {class_name}")
    class_dir = os.path.join(DATASET_DIR, class_name)
    file_list = glob.glob(os.path.join(class_dir, '*.mat'))
    
    for mat_file_path in tqdm(file_list, desc=f"  {class_name}"):
        try:
            # Cargar el archivo .mat
            mat_data = loadmat(mat_file_path)
            signal_rx = mat_data['signal_rx'].flatten() # Señal compleja
            label_id = mat_data['label_id'].flatten()[0] # Etiqueta
            fs = mat_data['Fs'].flatten()[0] # Tasa de muestreo
            
            # --- Conversión T-F (¡Clave!) ---
            # Calcular el espectrograma de la señal compleja
            # 'f' = frecuencias, 't' = tiempos, 'Sxx' = potencias (complejas)
            f, t, Sxx = spectrogram(signal_rx, 
                                    fs=fs, 
                                    nperseg=NPERSEG, 
                                    noverlap=NOVERLAP, 
                                    return_onesided=False, # Necesitamos espectro completo
                                    mode='complex') # Modo complejo
            
            # Usamos la magnitud del espectrograma (log(potencia))
            # Sxx.shape = (freq_bins, time_bins)
            # Añadimos np.abs() y un 'epsilon' para evitar log(0)
            spectrogram_mag = np.log10(np.abs(Sxx) + 1e-9) 
            
            X_data.append(spectrogram_mag)
            y_data.append(label_id)

        except Exception as e:
            print(f"Error cargando {mat_file_path}: {e}")

print("¡Procesamiento completado!")

# --- 4. Formateo y División de Datos ---
print("Formateando datos para Keras...")

# Convertir listas a arrays de NumPy
X = np.array(X_data)
y = np.array(y_data)

# Añadir una dimensión de "canal" para la CNN 2D
# Keras espera (batch, height, width, channels)
X = np.expand_dims(X, axis=-1)

# Codificar etiquetas (ej. 0, 1, 2...) a One-Hot (ej. [1,0,0], [0,1,0], [0,0,1])
y_one_hot = OneHotEncoder(sparse_output=False).fit_transform(y.reshape(-1, 1))

# División (Train / Test)
# 80% entrenamiento, 20% validación
X_train, X_test, y_train, y_test = train_test_split(X, y_one_hot, 
                                                    test_size=0.20, 
                                                    random_state=42, 
                                                    stratify=y_one_hot)

print(f"Forma de X_train (batch, frec, tiempo, canal): {X_train.shape}")
print(f"Forma de y_train (batch, clases): {y_train.shape}")
print(f"Forma de X_test: {X_test.shape}")
print(f"Forma de y_test: {y_test.shape}")

# --- 5. Guardar Datos Procesados ---
print("Guardando datos procesados en formato .npy...")
np.save('X_train.npy', X_train)
np.save('y_train.npy', y_train)
np.save('X_test.npy', X_test)
np.save('y_test.npy', y_test)

print("¡Fase 2 (Pre-procesamiento) completada!")
print("Archivos listos: X_train.npy, y_train.npy, X_test.npy, y_test.npy")
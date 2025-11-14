import numpy as np
from scipy.stats import kurtosis, skew
from tqdm import tqdm

def compute_features(spectrogram):
    """
    Calcula un vector de características estadísticas para un espectrograma.
    Basado en la Sección 2.2.1 y Figura 2.2 [cite: 115, 839, 857-859].
    """
    # Aplanar los datos para estadísticas simples
    flat_spec = spectrogram.flatten()
    
    # 1. Características de Dominio Temporal (simuladas desde la magnitud)
    mean_val = np.mean(flat_spec)
    variance_val = np.var(flat_spec)
    skewness_val = skew(flat_spec)
    kurtosis_val = kurtosis(flat_spec)
    
    # 2. Características de Dominio Frecuencia (simuladas desde el espectrograma)
    # Centroide espectral (promedio ponderado de frecuencias)
    freq_bins, time_bins = spectrogram.shape[:2]
    freq_axis = np.arange(freq_bins)
    
    # Calcular la potencia (magnitud al cuadrado)
    power_spec = np.abs(spectrogram.squeeze())**2
    
    # Centroide espectral por cada frame de tiempo y luego promediar
    spectral_centroid = np.dot(freq_axis, power_spec) / np.sum(power_spec, axis=0)
    mean_spectral_centroid = np.mean(spectral_centroid)

    # Entropía Espectral (una medida de la "planitud" espectral)
    # Normalizar cada frame de tiempo para que sume 1 (como un PDF)
    pdf_spec = power_spec / np.sum(power_spec, axis=0)
    # Evitar log(0)
    pdf_spec[pdf_spec == 0] = 1e-9
    # Entropía de Shannon
    entropy_spec = -np.sum(pdf_spec * np.log2(pdf_spec), axis=0)
    mean_spectral_entropy = np.mean(entropy_spec)

    # Compilar el vector de características
    feature_vector = [
        mean_val,
        variance_val,
        skewness_val,
        kurtosis_val,
        mean_spectral_centroid,
        mean_spectral_entropy
    ]
    
    return np.array(feature_vector)

# --- Script Principal ---
print("Iniciando la Fase 2.1: Extracción de Características Estadísticas")

# Cargar los espectrogramas generados en el paso anterior
print("Cargando X_train.npy...")
X_train_spec = np.load('X_train.npy')
print("Cargando X_test.npy...")
X_test_spec = np.load('X_test.npy')

# Inicializar listas para las características
X_train_stats = []
X_test_stats = []

print("Calculando características para el set de ENTRENAMIENTO...")
for spec in tqdm(X_train_spec):
    X_train_stats.append(compute_features(spec))

print("Calculando características para el set de PRUEBA...")
for spec in tqdm(X_test_spec):
    X_test_stats.append(compute_features(spec))

# Convertir a arrays de NumPy
X_train_stats = np.array(X_train_stats)
X_test_stats = np.array(X_test_stats)

# Estandarizar las características (muy importante para la red neuronal)
# Usamos la media y std del set de entrenamiento ÚNICAMENTE
mean = np.mean(X_train_stats, axis=0)
std = np.std(X_train_stats, axis=0)

X_train_stats = (X_train_stats - mean) / (std + 1e-9)
X_test_stats = (X_test_stats - mean) / (std + 1e-9)


# Guardar los vectores de características
np.save('X_train_stats.npy', X_train_stats)
np.save('X_test_stats.npy', X_test_stats)

print("\n¡Extracción de estadísticas completada!")
print(f"Forma de X_train_stats: {X_train_stats.shape}")
print(f"Forma de X_test_stats: {X_test_stats.shape}")
print("Archivos listos: X_train_stats.npy, X_test_stats.npy")
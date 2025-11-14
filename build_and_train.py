import numpy as np
import tensorflow as tf
from tensorflow.keras.models import Model
from tensorflow.keras.layers import (
    Input, Conv2D, ReLU, BatchNormalization, MaxPool2D, Flatten,
    Bidirectional, LSTM, Dropout, Reshape, Concatenate, Dense,
    MultiHeadAttention
)
from tensorflow.keras import regularizers 
from tensorflow.keras.callbacks import ModelCheckpoint, EarlyStopping
import matplotlib.pyplot as plt

# --- 1. Definir los 3 Caminos (Branches) de la Arquitectura ---

L2_REG = regularizers.l2(1e-5) 

def build_spectral_path(input_shape):
    """
    Construye el Camino Espectral (CNN 2D).
    (Versión 2: Con Regularización L2)
    """
    inputs = Input(shape=input_shape)
    
    # Bloque 1
    x = Conv2D(32, (3, 3), padding='same', kernel_regularizer=L2_REG)(inputs)
    x = ReLU()(x)
    x = BatchNormalization()(x)
    x = MaxPool2D((2, 2))(x)
    
    # Bloque 2
    x = Conv2D(64, (3, 3), padding='same', kernel_regularizer=L2_REG)(x)
    x = ReLU()(x)
    x = BatchNormalization()(x)
    x = MaxPool2D((2, 2))(x)
    
    # Bloque 3
    x = Conv2D(128, (3, 3), padding='same', kernel_regularizer=L2_REG)(x)
    x = ReLU()(x)
    x = BatchNormalization()(x)
    x = MaxPool2D((2, 2))(x)
    
    # Salida
    x = Flatten()(x)
    
    return Model(inputs=inputs, outputs=x, name="Spectral_CNN_Path")

def build_temporal_path(input_shape):
    """
    Construye el Camino Temporal (Bi-LSTM).
    (Versión 2: Con Regularización L2)
    """
    inputs = Input(shape=input_shape)
    
    x = tf.keras.layers.Permute((2, 1, 3))(inputs) # (batch, 63, 128, 1)
    x = Reshape((x.shape[1], x.shape[2]))(x)    # (batch, 63, 128)
    
    # Capa 1
    x = Bidirectional(LSTM(128, return_sequences=True, recurrent_regularizer=L2_REG))(x)
    x = Dropout(0.3)(x)
    
    # Capa 2
    x = Bidirectional(LSTM(64, recurrent_regularizer=L2_REG))(x)
    
    return Model(inputs=inputs, outputs=x, name="Temporal_LSTM_Path")

def build_statistical_path(input_shape):
    """
    Construye el Camino Estadístico (Entrada directa).
    """
    inputs = Input(shape=input_shape)
    return Model(inputs=inputs, outputs=inputs, name="Statistical_Path")

# --- 2. Cargar Datos Pre-procesados ---
print("Cargando datos pre-procesados...")
X_train = np.load('X_train.npy')
y_train = np.load('y_train.npy')
X_test = np.load('X_test.npy')
y_test = np.load('y_test.npy')
X_train_stats = np.load('X_train_stats.npy')
X_test_stats = np.load('X_test_stats.npy')

# Determinar formas de entrada desde los datos cargados
spec_input_shape = X_train.shape[1:]  
stats_input_shape = X_train_stats.shape[1:] 
num_classes = y_train.shape[1]        

print(f"Forma Espectrograma: {spec_input_shape}")
print(f"Forma Estadísticas: {stats_input_shape}")
print(f"Número de Clases: {num_classes}")


# --- 3. Construir el Modelo Híbrido Completo ---
print("Construyendo el modelo híbrido (V4 - Cabezal Simplificado)...")

# Entradas del modelo
input_spec = Input(shape=spec_input_shape, name="Input_Espectrograma")
input_stats = Input(shape=stats_input_shape, name="Input_Estadisticas")

# Instanciar los 3 caminos
spectral_path = build_spectral_path(spec_input_shape)
temporal_path = build_temporal_path(spec_input_shape)
statistical_path = build_statistical_path(stats_input_shape)

# Pasar la entrada del espectrograma por los dos primeros caminos
spectral_features = spectral_path(input_spec)
temporal_features = temporal_path(input_spec)
statistical_features = statistical_path(input_stats)

# --- Fusión (Figura 2.2) ---
# 1. Fusión de Atención (CNN + LSTM)
spectral_seq = Reshape((1, -1))(spectral_features)
temporal_seq = Reshape((1, -1))(temporal_features)

attention_out = MultiHeadAttention(num_heads=8, key_dim=64)(
    query=temporal_seq, 
    value=spectral_seq, 
    key=spectral_seq
)
attention_out_flat = Flatten()(attention_out)

# 2. Fusión Final (Concatenar con Estadísticas)
combined_features = Concatenate()([attention_out_flat, statistical_features])

# --- Clasificación (Capas Densas) ---

# *** CAMBIO AQUÍ (V4) ***
# Simplificamos el cabezal de 512->256->128 a 256->128
x = Dense(256, activation='relu', kernel_regularizer=L2_REG)(combined_features)
x = Dropout(0.5)(x) 
x = Dense(128, activation='relu', kernel_regularizer=L2_REG)(x)
x = Dropout(0.5)(x) # Mantenemos el Dropout fuerte

# Capa de Salida
output = Dense(num_classes, activation='softmax')(x)

# Crear el Modelo
model = Model(inputs=[input_spec, input_stats], outputs=output, name="Sistema_Mitigacion_IA_v4")
model.summary()

# --- 4. Compilar y Entrenar el Modelo ---
print("Compilando el modelo (V4)...")

# *** CAMBIO AQUÍ (V4) ***
# Volvemos al LR 1e-4 que nos dio el mejor pico en V2
model.compile(
    optimizer=tf.keras.optimizers.Adam(learning_rate=1e-4), 
    loss='categorical_crossentropy',
    metrics=['accuracy', tf.keras.metrics.Precision(), tf.keras.metrics.Recall()]
)

# Callbacks
checkpoint = ModelCheckpoint('sat_ciberdefense_model_v4_best.keras', 
                             monitor='val_accuracy', 
                             save_best_only=True, 
                             verbose=1)

# Mantenemos la paciencia alta
early_stop = EarlyStopping(monitor='val_loss', 
                          patience=20, 
                          restore_best_weights=True, 
                          verbose=1)

print("Iniciando entrenamiento (V4)...")
history = model.fit(
    [X_train, X_train_stats], y_train,
    batch_size=32,
    epochs=100,
    validation_data=([X_test, X_test_stats], y_test),
    callbacks=[checkpoint, early_stop]
)

print("¡Entrenamiento (V4) completado!")

# --- 5. Guardar modelo final y graficar historia ---
model.save('sat_ciberdefense_model_v4_final.keras')

print("Generando gráficas de entrenamiento (V4)...")
plt.figure(figsize=(12, 8))

# Pérdida (Loss)
plt.subplot(2, 2, 1)
plt.plot(history.history['loss'], label='Entrenamiento (Loss)')
plt.plot(history.history['val_loss'], label='Validación (Loss)')
plt.title('Pérdida del Modelo (V4)')
plt.legend()

# Precisión (Accuracy)
plt.subplot(2, 2, 2)
plt.plot(history.history['accuracy'], label='Entrenamiento (Accuracy)')
plt.plot(history.history['val_accuracy'], label='Validación (Accuracy)')
plt.title('Precisión del Modelo (V4)')
plt.legend()

# Recall
plt.subplot(2, 2, 3)
plt.plot(history.history['recall'], label='Entrenamiento (Recall)')
plt.plot(history.history['val_recall'], label='Validación (Recall)')
plt.title('Recall del Modelo (V4)')
plt.legend()

# Precision
plt.subplot(2, 2, 4)
plt.plot(history.history['precision'], label='Entrenamiento (Precision)')
plt.plot(history.history['val_precision'], label='Validación (Precision)')
plt.title('Precisión (Precision) del Modelo (V4)')
plt.legend()

plt.tight_layout()
plt.savefig('training_history_plot_v4.png')
plt.show()

print("¡Fase 2 (Construcción del Modelo) completada!")
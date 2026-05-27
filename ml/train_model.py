"""
Trains a tiny character‑level CNN for receipt‑line food vs noise
classification and exports a quantized TFLite model.

Usage:
    pip install tensorflow
    python train_data_generator.py   # generates receipt_train.csv
    python train_model.py             # trains + exports model.tflite

Output:  ml/model.tflite  (~30 KB quantized)
"""

import csv
import os
import sys

import numpy as np
import tensorflow as tf
from tensorflow import keras

# ── Config ──────────────────────────────────────────────────────────
MAX_LEN = 64          # max characters per line
CHAR_VOCAB = (
    " abcdefghijklmnopqrstuvwxyz"
    "áéíóúàèìòùâêîôû"
    "0123456789"
    ".,:;/&@#%=*+!?-_()"
)
CHAR2IDX = {c: i + 1 for i, c in enumerate(CHAR_VOCAB)}  # 0 = padding
VOCAB_SIZE = len(CHAR_VOCAB) + 1

DATA_PATH = os.path.join(os.path.dirname(__file__) or ".", "receipt_train.csv")
MODEL_PATH = os.path.join(os.path.dirname(__file__) or ".", "model.tflite")
EPOCHS = 30
BATCH_SIZE = 64


# ── Data loading ───────────────────────────────────────────────────

def load_data(path: str):
    texts, labels = [], []
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            texts.append(row["text"])
            labels.append(int(row["label"]))
    return np.array(texts), np.array(labels, dtype=np.float32)


def encode_text(text: str) -> np.ndarray:
    """Convert a string to a fixed‑length integer sequence."""
    seq = [CHAR2IDX.get(c, 0) for c in text.lower()]
    if len(seq) > MAX_LEN:
        seq = seq[:MAX_LEN]
    else:
        seq += [0] * (MAX_LEN - len(seq))
    return np.array(seq, dtype=np.int32)


def preprocess(texts: np.ndarray) -> np.ndarray:
    return np.stack([encode_text(t) for t in texts])


# ── Model definition ───────────────────────────────────────────────

def build_model() -> keras.Model:
    """Character‑level CNN with parallel convolutional filters.

    Architecture:
      Input(MAX_LEN) → Embedding(VOCAB_SIZE, 8)
        ├── Conv1D(32, 3) + ReLU + GlobalMaxPool1D    ← trigrams
        ├── Conv1D(32, 4) + ReLU + GlobalMaxPool1D    ← 4‑grams
        └── Conv1D(32, 5) + ReLU + GlobalMaxPool1D    ← 5‑grams
        → Concatenate (96) → Dense(16) + ReLU + Dropout(0.3)
        → Dense(1, sigmoid)
    Total params: ~15,000 — under 40 KB quantized.
    """
    inp = keras.Input(shape=(MAX_LEN,), dtype="int32")

    # Shared embedding
    embed = keras.layers.Embedding(
        VOCAB_SIZE, 8, embeddings_initializer="uniform"
    )(inp)

    # Parallel convolutions at different n‑gram sizes
    conv3 = keras.layers.Conv1D(32, 3, activation="relu", padding="same")(embed)
    pool3 = keras.layers.GlobalMaxPooling1D()(conv3)

    conv4 = keras.layers.Conv1D(32, 4, activation="relu", padding="same")(embed)
    pool4 = keras.layers.GlobalMaxPooling1D()(conv4)

    conv5 = keras.layers.Conv1D(32, 5, activation="relu", padding="same")(embed)
    pool5 = keras.layers.GlobalMaxPooling1D()(conv5)

    concat = keras.layers.Concatenate()([pool3, pool4, pool5])
    dense = keras.layers.Dense(16, activation="relu")(concat)
    dropout = keras.layers.Dropout(0.3)(dense)
    out = keras.layers.Dense(1, activation="sigmoid")(dropout)

    model = keras.Model(inputs=inp, outputs=out)
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=0.001),
        loss="binary_crossentropy",
        metrics=["accuracy", keras.metrics.Precision(), keras.metrics.Recall()],
    )
    return model


# ── Main ───────────────────────────────────────────────────────────

def main():
    print("Loading data …")
    texts, labels = load_data(DATA_PATH)
    print(f"  {len(texts)} examples  "
          f"(food: {int(labels.sum())}, "
          f"noise: {int((1 - labels).sum())})")

    X = preprocess(texts)

    # Train / validation split
    split = int(len(X) * 0.85)
    perm = np.random.RandomState(42).permutation(len(X))
    X, labels = X[perm], labels[perm]
    X_train, y_train = X[:split], labels[:split]
    X_val, y_val = X[split:], labels[split:]

    print(f"  Train: {len(X_train)}  Val: {len(X_val)}")

    model = build_model()
    model.summary()

    callbacks = [
        keras.callbacks.EarlyStopping(
            patience=5, restore_best_weights=True, monitor="val_loss"
        ),
        keras.callbacks.ReduceLROnPlateau(
            factor=0.5, patience=3, min_lr=1e-6
        ),
    ]

    print("Training …")
    history = model.fit(
        X_train,
        y_train,
        validation_data=(X_val, y_val),
        epochs=EPOCHS,
        batch_size=BATCH_SIZE,
        callbacks=callbacks,
        verbose=1,
    )

    val_acc = max(history.history["val_accuracy"])
    print(f"\nBest validation accuracy: {val_acc:.4f}")

    # ── Export quantized TFLite ─────────────────────────────────
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    converter.target_spec.supported_types = [tf.float16]
    tflite_model = converter.convert()

    os.makedirs(os.path.dirname(MODEL_PATH) or ".", exist_ok=True)
    with open(MODEL_PATH, "wb") as f:
        f.write(tflite_model)

    # Also copy directly to Flutter assets
    assets_model_path = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "model.tflite"))
    os.makedirs(os.path.dirname(assets_model_path), exist_ok=True)
    with open(assets_model_path, "wb") as f:
        f.write(tflite_model)

    size_kb = len(tflite_model) / 1024
    print(f"Model exported: {MODEL_PATH} and copied to {assets_model_path} ({size_kb:.1f} KB)")

    # ── Verify with a few test examples ──────────────────────────
    print("\nVerification:")
    interpreter = tf.lite.Interpreter(model_content=tflite_model)
    interpreter.allocate_tensors()
    input_idx = interpreter.get_input_details()[0]["index"]
    output_idx = interpreter.get_output_details()[0]["index"]

    test_cases = [
        ("Milk", True),
        ("Chicken Breast", True),
        ("Total", False),
        ("H, Stephie", False),
        ("Supemarket", False),
        ("Chcken", True),        # OCR typo → should be food
        ("Tern=001", False),
        ("H.stephie", False),
        ("Ic=cc", False),
        ("Organic Bananas", True),
        ("1500 First Aveae, Oshawa", False),
        ("Result", False),
        ("Reo1003", False),
    ]
    for text, expected in test_cases:
        seq = encode_text(text).reshape(1, -1)
        interpreter.set_tensor(input_idx, seq.astype(np.int32))
        interpreter.invoke()
        prob = interpreter.get_tensor(output_idx)[0, 0]
        pred = prob > 0.5
        ok = "✓" if pred == expected else "✗"
        print(f"  {ok} {text:20s} → {prob:.3f}  (expected {'food' if expected else 'noise'})")


if __name__ == "__main__":
    main()

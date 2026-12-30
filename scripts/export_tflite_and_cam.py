from pathlib import Path
import json
import numpy as np
import tensorflow as tf

PROJECT_ROOT = Path(__file__).resolve().parents[1]
MODEL_DIR = PROJECT_ROOT / "backend" / "models"
ASSETS_DIR = PROJECT_ROOT / "assets" / "models"

KERAS_MODEL_PATH = MODEL_DIR / "tbai_africa_model.keras"
CLASSIFIER_TFLITE_PATH = ASSETS_DIR / "tbai_africa_model.tflite"
CAM_TFLITE_PATH = ASSETS_DIR / "tbai_africa_cam_model.tflite"
CAM_META_PATH = ASSETS_DIR / "cam_meta.json"
LABELS_PATH = ASSETS_DIR / "labels.txt"


def find_dense_layer(model: tf.keras.Model):
    for layer in reversed(model.layers):
        weights = layer.get_weights()
        if len(weights) == 2:
            return layer
    raise ValueError("Could not find final dense layer with kernel and bias.")


def main():
    ASSETS_DIR.mkdir(parents=True, exist_ok=True)

    model = tf.keras.models.load_model(KERAS_MODEL_PATH)

    # Export classifier
    classifier_converter = tf.lite.TFLiteConverter.from_keras_model(model)
    classifier_tflite = classifier_converter.convert()
    CLASSIFIER_TFLITE_PATH.write_bytes(classifier_tflite)

    # Export base model feature extractor
    try:
        base_model = model.get_layer("densenet121")
    except ValueError as exc:
        raise ValueError("Expected nested base model named 'densenet121'.") from exc

    cam_model = tf.keras.Model(
        inputs=model.input,
        outputs=base_model.output,
        name="tbai_africa_cam_model",
    )
    cam_converter = tf.lite.TFLiteConverter.from_keras_model(cam_model)
    cam_tflite = cam_converter.convert()
    CAM_TFLITE_PATH.write_bytes(cam_tflite)

    dense_layer = find_dense_layer(model)
    kernel, bias = dense_layer.get_weights()

    if kernel.ndim != 2 or kernel.shape[1] != 1:
        raise ValueError(f"Expected binary classifier dense kernel shape [channels,1], got {kernel.shape}.")

    meta = {
        "base_model_name": "densenet121",
        "feature_tensor_shape": list(base_model.output_shape),
        "dense_layer_name": dense_layer.name,
        "dense_kernel_shape": list(kernel.shape),
        "dense_bias_shape": list(np.shape(bias)),
        "tb_class_index": 0,
        "weights": kernel[:, 0].tolist(),
        "bias": float(bias[0]) if np.ndim(bias) > 0 else float(bias),
        "preprocess": "densenet_rgb_to_bgr_imagenet_means",
        "labels": ["Normal", "Tuberculosis"],
    }
    CAM_META_PATH.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    LABELS_PATH.write_text("Normal\nTuberculosis\n", encoding="utf-8")

    print(f"Saved classifier model to: {CLASSIFIER_TFLITE_PATH}")
    print(f"Saved CAM model to: {CAM_TFLITE_PATH}")
    print(f"Saved CAM metadata to: {CAM_META_PATH}")
    print(f"Saved labels to: {LABELS_PATH}")


if __name__ == "__main__":
    main()

# Model assets (research prototype)

**Architecture reported by notebook and confirmed by Keras configuration:** DenseNet121, ImageNet initialization, global average pooling, dropout, binary sigmoid output. The notebook label mapping is 0 = Normal and 1 = Tuberculosis. The original mobile model files and metadata are copied unchanged. The metadata describes a 224 × 224 RGB input and a 7 × 7 × 1024 feature tensor; actual interpreter tensor shapes and predictions were not verified here.

The two supplied Keras archives have byte-identical embedded `model.weights.h5` payloads. Their outer archive/config hashes differ. Keep the later `tbai_africa_model.keras` as the optional checkpoint for the included exporter, rather than committing both 50+ MB copies.

Checkpoint SHA-256: `ce7d428d9c75aede42d35ea4439e077c47a5ad2d5c147090d890b1c2aaebd8c1`

The checkpoint is supplied in a separate ZIP; extract it to `backend/models/tbai_africa_model.keras` only if you have the rights and wish to experiment with the original exporter. The default source archive includes the two smaller deployment assets for offline inference, and does not include the checkpoint. Do not imply that this checkpoint or these TFLite assets are the definitive manuscript models unless their provenance is confirmed.

**Potential use:** authorized research experiments only. **Limitations:** domain shift, unknown calibration and patient-level independence, incomplete parity validation and non-gradient mobile heatmap. See reproducibility notes. Confirm model redistribution rights before public upload.

## Asset SHA-256

- `assets/models/tbai_africa_model.tflite`: `dee87507d9732083683e834132e74db6187d7d761c10f312a955330114a9c972`
- `assets/models/tbai_africa_cam_model.tflite`: `7300255927f4195587cc558eacf689a2ff391b6c85b3ba75e4d3e3518b7fab15`
- `assets/models/cam_meta.json`: `3ee0902fffc31d9fa6ce4f84c8de8420db591ae70a7c39e12e10107be0f7637a`
- `assets/models/labels.txt`: `02069ce41babd40f3f4b18b815064a2f6afeff20472cb756dfd9154d29552c97`

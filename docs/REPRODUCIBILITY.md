# Reproducibility and scientific checks

## Scope and results

The original notebook records a stratified **image-level** 70/15/15 split (seed 42), 224 × 224 RGB input, DenseNet121 ImageNet transfer learning, weighted binary cross-entropy training, eight head-training epochs and six fine-tuning epochs. Its saved evaluation output records accuracy 0.9825, ROC-AUC 0.996861678, precision 0.9196 and recall 0.9810 on 630 images. These are **not verified publication results**. In particular, the recorded accuracy differs from the previously reported publication accuracy of 97.94%. No publication PDF, split manifest or original final analysis outputs were supplied here. Do not describe this snapshot as an exact replication or claim the paper's performance for these models.

## Technical review findings

- **Preprocessing:** the notebook passes 0–255 float RGB input to a model containing DenseNet preprocessing. The Dart implementation instead divides the input by 255. Both supplied Keras archives contain explicit preprocessing operations. The conversion provenance for the bundled LiteRT files was not independently established. Verify the deployed tensor types and preprocessing with an authorized validation set and Keras-versus-LiteRT parity tests. No inference algorithm or model weights were changed.
- **Explainability:** the Flutter heatmap averages activation channels without gradient or classifier-weight attribution. Its score multiplier is spatially uniform and then normalized. It is not Grad-CAM and must not be interpreted as lesion localization. The notebook Grad-CAM function applies augmentation and the backbone but omits the explicit DenseNet preprocessing operations in its manual forward path; verify against the actual inference graph before using the overlays. The original methods are retained for provenance; app display wording has been corrected.
- **Splits:** the notebook recursively discovers images and re-splits even when pre-split folders are present. Patient/source-level separation, duplicate-image detection and external validation are not demonstrated. Confirm no overlapping patients or duplicate images.
- **Threshold:** the source uses 0.5, not a demonstrated clinically optimized threshold. The app score is not a calibrated patient-level TB probability.
- **Export:** the archived export script expects the Keras file at `backend/models/tbai_africa_model.keras`; its nested-model output construction and metadata assumptions require functional verification. Use a disposable copy if experimenting, since it overwrites bundled assets. The notebook's own optional export is also retained. Neither export was run; no deployment parity claim is made.
- **Deployment:** Flutter/Dart and TensorFlow runtimes were unavailable in the packaging environment. The source, package integrity, and notebook Python syntax were checked, but Android build, Windows reconstruction, model loading, inference and tests were not executed. The included TFLite binaries are unchanged from the supplied assets.
- **Security and clinical workflow:** the app can send results using external email/SMS clients. No patient-data handling, encryption, access-control or regulatory compliance has been validated. The research-only labels do not establish clinical suitability.

## Before a public research release

1. Confirm the exact publication checkpoint, notebook revision, dataset splits and results against the published manuscript.
2. Confirm publication and redistribution permissions for code, models and source dataset; choose an approved license.
3. Test installation, Android build, inference parity and heatmap generation on authorized cases; add platform and evaluation documentation.
4. Use only approved, non-identifying data for demonstrations.

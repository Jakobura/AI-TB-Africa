# AI-TB Africa (TBAI Africa)

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25817587.svg)](https://doi.org/10.5281/zenodo.25817587)

Research code and offline chest X-ray classification prototype associated with the following publication:

**Agumba et al. (2026).** *Development and Deployment of an Explainable Deep Learning Prediction Model for Tuberculosis Detection from Chest X-rays in Resource-Constrained High-Burden Settings.* BMJ Innovations. [DOI: 10.1136/bmjinnov-2026-001624](https://doi.org/10.1136/bmjinnov-2026-001624).

**Research-only release candidate.** The supplied archive contains a DenseNet121 training notebook and an Android Flutter prototype; exact correspondence between this snapshot and the final published experiments has not been established. These files are not approved or validated for clinical decision-making. A model result cannot confirm or rule out TB.

## Contents

| Path | Purpose |
|---|---|
| `notebooks/` | Dataset discovery, image-level splitting, training, evaluation and experimental Grad-CAM |
| `lib/` | Flutter UI and offline inference |
| `android/` | Android platform project |
| `assets/models/` | Original LiteRT classifier, activation feature extractor, labels and metadata |
| `scripts/` | Original experimental model conversion script and package integrity check |
| `docs/` | Dataset access, model limitations, recorded notebook metrics and release audit |
| `test/` | Synthetic Dart unit test (no patient data) |

The optional Keras checkpoint is provided separately as an archive; it is not required for the included Android inference assets. See [model details](docs/MODEL_CARD.md).

## Reproduce the research notebook

1. Install a Python environment compatible with the specified TensorFlow version; the original notebook recorded Python 3.10.11 and TensorFlow 2.21.0. The checkpoint metadata recorded Keras 3.12.1.

   ```bash
   python -m venv .venv
   # Windows: .venv\Scripts\activate
   # Linux/macOS: source .venv/bin/activate
   python -m pip install -r requirements.txt
   ```

2. Obtain the dataset under its applicable terms; see [data access](docs/DATA.md). Keep it outside the repository or under the ignored `data/` directory.
3. Set the data path before starting Jupyter, for example in PowerShell:

   ```powershell
   $env:TBAI_DATA_DIR = "C:\path\to\authorized\dataset"
   $env:TBAI_OUTPUT_DIR = "C:\path\to\private\outputs"
   jupyter lab
   ```

4. Open `notebooks/TBAI_Africa_TB_Kaggle_Notebook.ipynb` and run cells in order. The optional `TBAI_SAMPLE_IMAGE` environment variable may point to an authorized example image.
5. Compare the results with the study protocol and final paper; the notebook's saved outputs were removed for privacy and its recorded aggregate metrics are documented separately. No new experiment was run.

## Android research prototype

Install Flutter (the provided lockfile requires Flutter >=3.38.0 and Dart >=3.10.0), Android SDK and Java 17. From the repository root:

```bash
flutter doctor
flutter pub get
flutter test
flutter run
flutter build apk --release
```

The included Gradle build configuration uses the debug signing configuration for the release build: do not distribute that APK as a production release. The dev dependencies were repaired; `flutter pub get` will refresh the supplied lockfile. Windows source/platform runner files were absent from the upload. To attempt Windows reconstruction, install Visual Studio with Desktop development with C++, then run `flutter config --enable-windows-desktop` and `flutter create --platforms=windows .` in a separate copy; verify plugins and native inference before claiming support.

The app uses local inference and an activation heatmap (not true mobile Grad-CAM). The email/SMS buttons open external client applications, so sharing is not necessarily offline; do not transmit patient results through unauthorized channels.

## Check the packaged files

```bash
python scripts/check_package.py
```

See [reproducibility notes](docs/REPRODUCIBILITY.md) before using or comparing model predictions. This is a source release candidate, not a clinical product.

## Citation and permissions

Cite the article by its DOI and copy the complete author list from the publisher. The repository's software citation metadata identifies John Onyango Agumba as the project contact, not as the sole paper author. No software/model license was inferred or granted by this packaging exercise. Confirm contributor approval and dataset-derived model redistribution rights before publishing publicly or selecting a license. Third-party datasets are not included.


## Research collaboration and reuse

- [Research profile and related projects](https://github.com/Jakobura) · [ORCID](https://orcid.org/0000-0003-1990-9137)
- [Contributing and research collaboration](CONTRIBUTING.md)


## Reproducibility and examples

See [reproducible examples and verification guidance](examples/README.md). These demonstrate the documented workflow and do not establish independent scientific validation.


## Research pre-release and collaboration

- Versioned source archive: [v0.1.0-rc.1](https://github.com/Jakobura/AI-TB-Africa/releases/tag/v0.1.0-rc.1).
- Independent reproducibility and collaboration: [open research issue](https://github.com/Jakobura/AI-TB-Africa/issues/1).

This is a research pre-release, not a production-ready or independently validated release. Existing licensing terms remain unchanged.

## Archived software citation

The exact GitHub release [v0.1.0-rc.1](https://github.com/Jakobura/AI-TB-Africa/releases/tag/v0.1.0-rc.1) is archived on Zenodo: **[10.5281/zenodo.25817587](https://doi.org/10.5281/zenodo.25817587)**. Cite this DOI when using that specific software archive.

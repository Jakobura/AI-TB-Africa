# Packaging audit

The user-supplied archive was screened for repository relevance; no original files were modified.

**Included:** Flutter Dart source, Android build configuration and wrapper, pubspec and supplied dependency lock, two original small LiteRT assets and accompanying metadata/labels, portable output-cleared training notebook, canonical original export script, recorded aggregate notebook results, synthetic unit test, documentation and package check.

**Excluded:** Flutter/Gradle/Kotlin caches and compiled objects, IDE settings, local SDK paths, generated plugin registrant, prebuilt APK and standalone EXE, empty folders, duplicate Flutter asset directory, alternative standalone TFLite export (different hash from the app asset), duplicate checkpoint (same internal weights), redundant top-level export script, obsolete counter-template widget test, old README variants and spreadsheet-level patient/source metadata. No raw clinical images were included. No license assigned.

**Packaging edits:** notebook paths now use environment variables and ignored output directory; all notebook cell outputs and execution counts removed and repeated hard-coded example removed. Research algorithms retained. App wording distinguishes model score/activation heatmap from calibrated clinical results and true Grad-CAM. Test template replaced with a synthetic model-object unit test; required dev dependencies added and SDK floor aligned to original lockfile. Android wrapper ignore rules were corrected. Dependency resolution/build was not run.

The source ZIP is suitable for GitHub file upload after extraction; the separate checkpoint is intended for an authorized release asset or Git LFS, not browser source file upload. Approval to publicly redistribute is not established. No repository was created or published.

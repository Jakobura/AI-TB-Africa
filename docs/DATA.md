# Dataset access and restrictions

The original source README describes the Tuberculosis (TB) Chest X-ray Database assembled by researchers at Qatar University, the University of Dhaka and collaborators. It describes 3,500 normal images and 3,500 TB images in the full collection, of which 2,800 TB images require a separate NIAID data-sharing arrangement. The supplied notebook's stored output, however, shows 3,500 Normal and 700 Tuberculosis images (4,200 total). These are different scopes; do not assume the entire dataset was used in the article.

Dataset reference from the supplied archive: Rahman et al., *Reliable Tuberculosis Detection using Chest X-ray with Deep Learning, Segmentation and Visualization*, IEEE Access 8 (2020), DOI [10.1109/ACCESS.2020.3031384](https://doi.org/10.1109/ACCESS.2020.3031384).

Original source pointers:
- [NIAID TB Portals](https://data.tbportals.niaid.nih.gov/)
- [RSNA Pneumonia Detection Challenge](https://www.kaggle.com/c/rsna-pneumonia-detection-challenge/data)
- Jaeger et al., *Two public chest X-ray datasets for computer-aided screening of pulmonary diseases*, Quantitative Imaging in Medicine and Surgery 4 (2014), p. 475.

Obtain imagery directly from the authorized dataset providers and honor the applicable agreements, attribution and restrictions. The locations and current terms of third-party datasets were not independently verified during packaging.

Example structure:
```
data/
  Normal/
    <authorized images>
  Tuberculosis/
    <authorized images>
```

No raw images or spreadsheet metadata are distributed. Notebook outputs (including image previews, file paths and Grad-CAM overlays) have been removed. Do not commit any patient-identifiable, restricted, or sensitive data. Check patient-level grouping and duplicates before model evaluation; the supplied notebook splits images, not patients.

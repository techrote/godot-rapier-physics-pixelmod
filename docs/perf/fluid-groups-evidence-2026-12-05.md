# Real-engine collision truth-table evidence — 2026-12-05

[CI campaign 47576215582](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47576215582): 3/3 passed. Stock main 7bd25b62de20078419f059e6a157df5ded350902, corrected candidate f696f1a2a414a6e9fee0a0bb4f726d9edc3e366d. Godot 4.7, 120Hz fixed-tick Linux native runtime; two workers; headless correctness only. Identical test-only observer was injected into stock/candidate; production addon source has no observer. Table covers 0/1/2/3 values for both layers and masks, 256 body and 256 fluid cases per variant, 1024 unique rows. Actual body matching derives from dynamic boundary sample generation; actual fluid pairing from native contact counts, not a GDScript-only Boolean oracle.

| Variant | Correct fluid/body cases | False positives | False negatives |
|---|---:|---:|---:|
| stock | 192/256 | 32 | 32 |
| candidate | 256/256 | 0 | 0 |

Both variants pass all 256 explicitly set fluid/fluid combinations (swapping both endpoints cancels the OR expression). Stock untouched node actually uses all bits; sample count 1 against layer2/mask2, backend groups 4294967295/4294967295. Candidate untouched node 1/1 produces zero samples and only self-contact. Exclusion and re-entry tests pass. Separate 3D compilation passes; no 3D runtime claim. Body group mutation/rebuild lifecycle not tested. This changes existing behaviour for projects compensating for the reversed setter; audit/migrate layer and mask assignments and default-all assumptions before adoption. No production pin or upstream posting. Raw 1024 rows beside report.

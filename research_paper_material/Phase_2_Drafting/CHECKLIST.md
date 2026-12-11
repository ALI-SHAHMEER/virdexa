# Phase 2: The Drafting Phase (Writing the Manuscript)

## Step 3: Set Up Your Writing Environment

- [ ] Create project on Overleaf (cloud-based LaTeX editor)
- [ ] Download exact LaTeX template from target venue
- [ ] Upload `manuscript/agrosense_ieee.tex` to Overleaf as starting point
- [ ] Upload `bibliography/refs.bib` to Overleaf

## Step 4: Write the Internal Core (Methodology & Results)

Start with technical sections while engineering details are fresh.

- [ ] Draw a clean architecture diagram showing data flow:
      Sentinel/Landsat APIs → Feature Extraction (NDVI, NDWI) → ML Predictive Model
- [ ] Plot model accuracy metrics using matplotlib/seaborn:
      - Mean Absolute Error (MAE)
      - R² score
      - Confusion matrices
      - Per-class F1 scores
- [ ] Write Methodology section
- [ ] Write Results & Evaluation section

## Step 5: Write the Wrapper (Introduction, Literature Review & Conclusion)

- [ ] Frame the agricultural problem Virdexa solves
- [ ] Compare Virdexa to 5–10 recent (2024–2026) papers on crop monitoring
- [ ] Highlight what makes Virdexa unique
- [ ] Write Introduction
- [ ] Write Related Work / Literature Review
- [ ] Write Conclusion

## Step 6: Write the Abstract & Title

- [ ] Title finalised: ___________________________
- [ ] Abstract written (150–250 words) covering:
      - The problem
      - Your architecture
      - Your predictive model
      - Primary accuracy result

---

## Required Documents for Phase 2

### Preprint / Main Manuscript
Standard sections required:
- [ ] Abstract
- [ ] Introduction
- [ ] Related Work
- [ ] Methodology
- [ ] Evaluation
- [ ] Conclusion
- [ ] References

Files in `manuscript/`:
| File | Description |
|------|-------------|
| `agrosense_ieee_final_hyperlinked.pdf` | Final submitted PDF |
| `agrosense_ieee_manual_draft.docx` | Editable DOCX draft (converted from PDF) |
| `agrosense_ieee_final_hyperlinked.docx` | Final hyperlinked DOCX |
| `agrosense_ieee.tex` | LaTeX source for Overleaf |

### Bibliography File
- [ ] `bibliography/refs.bib` is complete and up to date
- [ ] All in-text citations have matching `.bib` entries
- [ ] References verified with Zotero or Mendeley

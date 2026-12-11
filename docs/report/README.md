# Final individual project report

**Author:** Dilhan W.A.  
**Index:** 230145E  
**University:** University of Moratuwa  
**Report date:** 11 December 2026

## Downloads

| File | Purpose |
|---|---|
| [Final PDF](../../deliverables/Dilhan_WA_230145E_Report_Times_New_Roman.pdf) | Submission-ready 42-page portrait report |
| [Editable Word report](../../deliverables/Dilhan_WA_230145E_Report_Times_New_Roman.docx) | Editable document; update its contents field after editing |
| [Circuit diagrams](../../deliverables/Arithmetic_Circuits_Times_New_Roman.drawio) | Eight editable draw.io pages |
| [Complete report package](../../deliverables/Dilhan_WA_230145E_Report_Package_Times_New_Roman.zip) | Report, diagrams, raw evidence, code and reproducibility files |

The report uses black Times New Roman text and preserves the UoM logo's original
proportions. Circuit diagrams use trapezoidal multiplexers, clocked-register
symbols, arithmetic operators and IEC logic-gate symbols. Figures are embedded
images within portrait report pages. Native GTKWave screenshots preserve their
original application rendering and fonts.

## Evidence included

- Seven original passing regression suites and 14 checked demonstration cases.
- All 21 actual GTKWave window screenshots and the original simulation VCDs.
- All 17 representative manually confirmed board-test records.
- Standalone synthesis comparisons, final fitting and static timing reports.
- Clearly qualified vectorless power estimate with low confidence.
- Source and programming-image hashes, RTL, constraints, testbenches and scripts.

The full archive includes the original screenshots, diagram exports, editable
source data and report-building scripts. Physical-board camera footage and
photographs are not included. Simulation captures are identified as simulation.

## Validation and integrity

See [report validation](../../deliverables/professional_report/report_validation.json)
and [font provenance](../../deliverables/professional_report/font_provenance.txt).
Source RTL and programming-image hashes matched the verified build. Document
checks confirmed portrait pages, black Times New Roman text, figure bounds and
the original logo aspect ratio. The archive also contains an internal SHA256SUMS
manifest for its contents.

To verify the four published download files from the repository root:

```sh
sha256sum -c docs/report/FINAL_SHA256SUMS
```

The legacy `deliverables/final_report.pdf` link also points to the approved final
PDF. Earlier Markdown technical notes remain available as historical design notes.

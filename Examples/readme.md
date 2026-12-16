# Molecular Transport Examples

Steps 1 and 2 each generate a spectrum (`FC-Spec.dat`) for one direction of the transition between the neutral state (`neu`) and the cation (`pos`). Step 3 uses both spectra to calculate current and differential conductance.

| Example | Step 1 | Step 2 | Step 3 |
| --- | --- | --- | --- |
| `Single-model/` | `1_neu_pos/` | `2_pos_neu/` | `3_AREtrans/` |
| `Rubrene/HOMO/` | `1_pos_neu/` | `2_neu_pos/` | `3_trans/` |

## Files

Only the `job*.inp` files specify calculation parameters.

- `job-fcht-new.inp` — spectrum parameters for steps 1 and 2.
- `job.inp` — transport parameters for Single-model and a parameter template for Rubrene.
- `jobnew.inp` — transport parameters for Rubrene.

All other calculation data files are generated results. The main outputs are `FC-Spec.dat` (spectrum), `I-V.dat` (current vs. bias), and `G-V.dat` (differential conductance vs. bias).

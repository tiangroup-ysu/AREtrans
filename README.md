# AREtrans

Bozong Yao and Guangjun Tian

AREtrans computes steady-state current, differential conductance and charge-state
probabilities for a weakly coupled molecular junction.

## Running AREtrans on Ubuntu

AREtrans can be built and run on Ubuntu Linux with GNU Fortran (`gfortran`).
The code uses Fortran 2008 and requires no external numerical libraries.

### Install the compiler

```sh
sudo apt update
sudo apt install gfortran
```

### Build and run

From the directory containing `AREtrans.f90`, compile the program and run it
with your configuration file and the two spectra described below.

```sh
gfortran -std=f2008 -O2 AREtrans.f90 -o aretrans
./aretrans input.inp
```

Run in a separate directory for each calculation. Relative paths are resolved
from the working directory. Existing output files with the same names are replaced.

## Input

Example configuration for two user-provided spectra

```text
File_N_Np1: addition.dat
File_Np1_N: removal.dat
PotDrop: 1
ReadElectron: 0
RLE: 0.0001
RRE: 0.0001
ALPHA: 0.5
BETA: 0.5
VbMin: -1.0
VbMax: 1.0
VbNum: 200
VgMin: 0.0
VgMax: 0.0
VgNum: 1
```

Tags are case-sensitive. Quote paths containing spaces. Each spectrum has two
header lines followed by at least two rows of wavenumber (cm⁻¹) and intensity.
Energies must be strictly increasing or decreasing. Grids may be nonuniform
and may differ between the two spectra. The program divides wavenumbers by
8065.54445, subtracts the minimum intensity and normalizes each spectrum to unit area.

- `RLE` and `RRE` are left and right couplings in eV, converted to rates using
  e/h. The original values e = 1.6021892 × 10^{-19} C and h = 6.62606876 × 10^{-34} J s are retained.
- `PotDrop` selects s = +1 (1) or −1 (2). For voltages in V, the chemical potentials
  in eV are μL = βVg + sαVb and μR = βVg − s(1 − α)Vb. The same sign s multiplies
  the net left-contact electron flux when converting to current.
- `ReadElectron: 0` sets both occupations to 1. For explicit occupations use
  `ReadElectron: 1` with separate `N_i:` and `N_f:` entries of (0, 1) or (1, 2).
  Addition and removal rates carry factors 2 − N_i and N_f.
- Both voltage axes use step (Max − Min) / Num and omit the final endpoint.
  Bounds default to 0 and 1 V. A single point samples Min.

## Outputs

| Files | Contents |
| --- | --- |
| `Vb.dat`, `Vg.dat` | Bias and gate samples in V |
| `I-Mat.dat` | Current in A, VgNum rows by VbNum columns |
| `G-Mat.dat` | Differential conductance in S, VgNum rows by VbNum − 1 columns |
| `I-V.dat`, `G-V.dat` | Bias and observable, grouped by gate voltage |
| `Pop-N.dat`, `Pop-Np1.dat` | Bias and stationary probability for each charge state |

The four grouped files also have `-No-Gate.dat` versions with only the zero-gate
curve. These files are empty if the grid excludes zero. Conductance uses adjacent
current differences divided by the bias step and is reported at bias midpoints.

## Online Application

[![Launch AREtrans](https://img.shields.io/badge/Launch-AREtrans-2563EB?style=for-the-badge&logo=googlechrome&logoColor=white)](https://tiangroup-ysu.github.io/AREtrans/)

Run AREtrans directly in your browser.
No installation required.

# Gravothermal Evolution of Dissipative Self-Interacting Dark Matter Halos

This code simulates the gravothermal evolution of dissipative self-interacting dark matter (SIDM) halos, modeled as spherically symmetric, non-rotating fluids with thermal conduction and dissipative energy loss, with an optional static central baryonic potential. It extends the original elastic SIDM implementation of [Feng, Yu, & Zhong (2025)](https://arxiv.org/abs/2506.17641) by adding several dissipative cooling prescriptions while retaining the original initialization, conduction, and hydrostatic relaxation framework. If this code contributes to your research, please cite the original work and our dissipative SIDM paper.

| File            | Language | Purpose                                                                                                   |
|-----------------|----------|-----------------------------------------------------------------------------------------------------------|
| `initialization.py` | Python   | Generates initial NFW self-interacting dark matter (SIDM) profiles under a Plummer baryonic potential and exports radius, density, mass, energy, and luminosity data as plain text files. |
| `evolution.cpp` | C++      | Evolves SIDM profiles forward in time using conduction, optional dissipative cooling, and hydrostatic relaxation under the static baryonic potential. |

---

## 1. Quick Start

### 1.1 Prerequisites

* **Python 3** with `mpmath`, `numpy`, and `matplotlib`. All three packages are imported by `initialization.py`; Matplotlib is required to generate `profile.pdf`. The script's syntax is compatible with Python 3.8, but a minimum supported Python/package-version combination has not been validated or pinned. Use package versions compatible with your Python interpreter. `os`, `argparse`, and `datetime` are part of the Python standard library.
* **A C++17-capable compiler and its standard library/development headers**, such as GCC or Clang, for the build command below.
* **Eigen headers**, already bundled in `./eigen`. The bundled version identifies itself as `5.0.1-dev+master` and requires at least C++14; the documented build uses C++17. A separate Eigen3 installation is not required. Eigen is header-only, so no Eigen library build or linking step is needed.

Install the Python dependencies into your chosen environment:

```bash
python -m pip install mpmath numpy matplotlib
```

Here and below, `python` must refer to your Python 3 environment; use `python3` if that is its command name. For a headless system, set `MPLBACKEND=Agg` before running the initializer to use Matplotlib without a display. No GPU, PyTorch, MPI, external BLAS/LAPACK, or CMake build is required for the documented serial workflow.

**Optional cluster tools:** `run.slurm` and `run_job_array.slurm` require Bash, Slurm, and the Conda installation/environment they explicitly activate. Their environment name (`pytorch_env`) does not imply a PyTorch dependency. Adapt their paths, environment, account, and scheduler settings to your cluster. `zip_output_job.slurm` additionally uses `zip` and `unzip`. These scripts are not needed for local runs but are useful for submitting jobs to a compute cluster. 

The supplied `evolve` and `evolve_old` binaries are Linux x86-64 executables. Rebuild `evolution.cpp` for other operating systems or architectures.

### 1.2 Generating Initial Conditions

Configure the following parameters in `initialization.py`:
```python
# base_path            Output directory for profiles
# my_mass_norm         M_b / (4 π ρ_s r_s³)
# my_scale_norm        Plummer scale radius a / r_s
# my_sigma             (σ/m) ρ_s r_s
# c                    Conductivity beta parameter
# my_sigma_diss        (σ_diss/m) ρ_s r_s (tagging/metadata only here)
# my_vloss             v_loss / v0 (tagging/metadata only here)
# my_tag               Tag prefix for this realization
```

Then generate the SIDM profiles:
```bash
python initialization.py
```

Alternatively, override the tag and interaction parameters on the command line:

```bash
python initialization.py \
  --tag generic --sigmam 0.1 --beta 0.75 \
  --sigmadiss 0.125 --vloss 0.8
```

All output profiles will be saved to `base_path/initial/<tag>/`, including a PDF visualization of the profiles. The default `base_path` is `./output/`. The full tag is constructed as `<prefix>_sigmam_<sigma>_beta_<beta>_sigma_diss_<sigma_diss>_vloss_<vloss>`.

The initializer records `sigma_diss` and `vloss` in the tag and `Basic-<tag>.txt`; they do not change the calculated initial profiles. Dissipative cooling is applied only during C++ evolution.

### 1.3 Building and Running the Evolution Solver

Use the same `--tag`, `--sigmam`, `--beta`, `--sigmadiss`, and `--vloss` values as the initializer. Select the cooling prescription with `--dissipative-model` (see Section 4). Also match `mass_norm` and `scale_norm` to the Python initial conditions, using `--mass-norm` and `--scale-norm` or the defaults in `SimulationParameters`.

The solver constructs its input directory as `./output/initial/<tag>/`. If you change the Python `base_path`, update `SimulationParameters::refreshPaths()` accordingly.

Compile the C++ code:
```bash
# Using the bundled Eigen headers (run from the repository root)
g++ -O3 -std=c++17 -I./eigen evolution.cpp -o evolve

# Or using Clang
clang++ -O3 -std=c++17 -I./eigen evolution.cpp -o evolve
```

Run the evolution with the default parameters:
```bash
./evolve
```

For the explicit initialization example above, run:

```bash
./evolve \
  --tag generic --sigmam 0.1 --beta 0.75 \
  --sigmadiss 0.125 --vloss 0.8 --dissipative-model 1
```

The program will write time series data to `output/result_<tag>.txt`. Run `./evolve --help` for all solver options.

---

## 2. Directory Structure
```
output/
  initial/
    <tag>/
      RList-<tag>.txt    # Radii of the Lagrangian zones
      MList-<tag>.txt    # Enclosed masses
      RhoList-<tag>.txt  # Densities
      uList-<tag>.txt    # Specific kinetic energies
      LList-<tag>.txt    # Luminosities
      Basic-<tag>.txt    # Initial parameters, including sigma_diss and vloss
      profile.pdf       # Visualization of profiles
  result_<tag>.txt       # Complete time evolution data
```

The output file contains:
1. **Header**: Setup information, conduction and baryon parameters, and the input profile tag (which encodes `sigma_diss` and `vloss`). The dissipative model number is printed to the console but is not written explicitly to this header.
2. **Body**: Time series data including evolution time, step number, and the radii, densities, enclosed masses, specific kinetic energies, and luminosities of all SIDM Lagrangian zones at each time step.

---

## 3. Configuration Options

* **Enable verbose diagnostics**: Set `Logger logger(true)` in `main()`
* **Increase snapshot frequency**: Decrease `DEFAULT_SAVE_STEPS` (note: this will increase output file size)
* **Use alternative baryon models**: Replace the default Plummer model with `MbaryonH` (Hernquist) or `MbaryonSPL` (power-law) in the `updateProfiles()` function
* **Select dissipative cooling**: Use `--dissipative-model`, `--sigmadiss`, and `--vloss` as described below. Set `--dissipative-model 0` for elastic evolution.

---

## 4. Dissipative Interactions

### 4.1 Models and Parameters

Dissipation enters through a local cooling term in `evolution.cpp`. The solver supports the following prescriptions:

| `--dissipative-model` | Model | Description |
|---|---|---|
| `0` | Elastic | No dissipative energy loss, so purely elastic; gravothermal conduction remains active. |
| `1` | Generic dissipative model | Cooling with a fixed loss velocity scale ($v_{\rm loss}$), a fixed dissipative cross section, and exponential suppression at low velocity dispersion. |
| `2` | Single-fermion model | Cooling proportional to the cube of the velocity dispersion (at $v \gg v_{\rm loss}$), with exponential suppression at low dispersion. |
| `3` | Atomic dark matter–inspired model | Heuristic cooling combining atomic free-free emission, recombination, collisional excitation, and collisional ionization. |

The default model is `1`. The interaction parameters are:

| Option | C++ parameter | Meaning | Default |
|---|---|---|---|
| `--sigmam` | `sigma` | Dimensionless elastic cross section, $(\sigma/m)\rho_s r_s$, used for conduction | `0.1` |
| `--beta` | `c` | Conductivity beta parameter | `0.75` |
| `--sigmadiss` | `sigma_diss` | Dimensionless dissipative cross section, $\hat{\sigma}_{\rm diss}=(\sigma_{\rm diss}/m)\rho_s r_s$ | `0.125` |
| `--vloss` | `vloss` | Dimensionless loss velocity scale, $w=v_{\rm loss}/v_0$ | `0.8` |

Here $v_0$ is the reference velocity used to normalize velocities. Although some source comments and CLI descriptions call `vloss` an energy loss, the implemented formulas use it as a velocity ratio; the corresponding squared loss scale is $w^2$.

The full tag includes the interaction parameters but **does not include the dissipative model number**. Use distinct `--tag` prefixes when comparing models to keep their outputs separate. Model `3` requires a positive `vloss` because it evaluates $v/w$.

### 4.2 Cooling Prescriptions

`Simulator::dissipationRate(v, rho)` returns the dimensionless energy-loss rate per unit volume, $\Lambda$, where $v$ is the local one-dimensional (dimensionless) velocity dispersion and $\rho$ is the local dark matter density. The specific internal energy satisfies $u=3v^2/2$.

For model `1`:

$$
\Lambda=\frac{4}{\sqrt{\pi}}\hat{\sigma}_{\rm diss}\rho^2 w^2 v
\left(1+\frac{w^2}{v^2}\right)
\exp\left(-\frac{w^2}{v^2}\right).
$$

For model `2`:

$$
\Lambda=\frac{4}{\sqrt{\pi}}\hat{\sigma}_{\rm diss}\rho^2 v^3
\exp\left(-\frac{w^2}{v^2}\right).
$$

Both models explicitly set $\Lambda=0$ when $v<0.1w$ to avoid numerical issues.

For model `3`:

$$
\Lambda=\frac{4}{\sqrt{\pi}}\rho^2 w^3
\mathcal{C}\left(\hat{\sigma}_{\rm diss},v/w\right).
$$

`totalCoolRateADMHeuristic()` constructs $\mathcal{C}$ using four helper functions:

* `PffHeuristic()`: free-free cooling.
* `PrecombHeuristic()`: recombination cooling.
* `PcollexHeuristic()`: collisional excitation cooling.
* `PcollionHeuristic()`: collisional ionization cooling.

`xionadmHeuristic()` estimates an equilibrium ionized fraction from `RcollionHeuristic()` and `RrecombHeuristic()` as $x_{\rm ion}=R_{\rm collion}/(R_{\rm collion}+R_{\rm recomb})$. Free-free and recombination cooling are weighted by $x_{\rm ion}^2$; excitation and ionization cooling are weighted by $x_{\rm ion}(1-x_{\rm ion})$. The combined function uses a fixed prefactor of `0.000065` and evaluates the helper functions at $y=100v/w$. This prescription is heuristic and uses hard-coded coefficients. Unlike models `1` and `2`, model `3` has no explicit low-velocity cutoff.

### 4.3 Coupling to the Evolution

During `performConductionStep()`, the cooling rate is combined with the conductive energy change:

$$
\frac{du_i}{dt}
=-\frac{L_i-L_{i-1}}{M_i-M_{i-1}}
-\frac{\Lambda_i}{\rho_i}.
$$

The combined fractional energy-change rate determines the adaptive timestep:

$$
\Delta t=\frac{\epsilon}{\max_i\left|\dot{u}_i/u_i\right|}.
$$

The solver updates internal energy, pressure, and the adiabatic variable, then performs hydrostatic relaxation and recomputes the profiles. Dissipation therefore affects the subsequent structural evolution as well as the timestep.


### 4.4 Adding a Dissipative Model

To add another cooling prescription, extend `Simulator::dissipationRate(double v, double rho)` in `evolution.cpp` with a branch for a new `dissipative_model` value. Return a nonnegative dimensionless energy-loss rate **per unit volume**; `performConductionStep()` divides it by density and subtracts it from the specific internal energy rate. Add helper functions near the existing cooling functions if needed, and handle any low-velocity limits or divisions by zero in the new prescription.

Update `printUsage()` and this model table to describe the new selector value. If the model needs additional parameters, add them to `SimulationParameters`, its constructor, and `applyCommandLineArgs()`. Include new parameters and, if needed, the model identifier in `buildTag()` or use a distinct tag prefix to avoid output collisions. If tag construction changes, update `initialization.py` (`build_full_tag()` and its CLI arguments) to keep the input filenames consistent. Add any new metadata to `export_data()` and the C++ output header as appropriate.

The existing energy-update and relaxation routines can be reused for a model expressed as a local cooling rate $\Lambda(v,\rho)$. Models requiring additional evolving fields, transport, or different boundary treatment also require changes to the simulation state and evolution routines.

---

## 5. References

For general implementation details, please refer to Appendix B of [Zhong, Yang, & Yu (2023)](https://arxiv.org/abs/2306.08028). The implementation is based on [Pollack (2012)](https://inspirehep.net/files/f80416c2eaf8c69c788a20d4c24a5554).

#!/bin/bash
#SBATCH --job-name=elastic-0.149
#SBATCH --partition=shared           # or compute
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1            # match threads below
#SBATCH --mem=32G
#SBATCH --time=07:00:00
#SBATCH --account=ddp469
#SBATCH --output=%x-%j.out
#SBATCH --constraint=lustre
#SBATCH --mail-user=sar030@ucsd.edu
#SBATCH --mail-type=BEGIN,END,FAIL

set -euo pipefail
echo "Host: $(hostname)"
echo "Start: $(date)"
echo "User : $USER"

# --------- USER SETTINGS ----------
WORKDIR="/expanse/lustre/projects/ddp469/sroy16/gravothermal/"
SCRIPT="initialization.py"   # change to your script name if different
# ----------------------------------
# --------- USER SETTINGS ----------
tag=elastic
dissipative_model=0
sigmam=0.149
beta=0.84
sigmadiss=0.125
vloss=0.001
# ----------------------------------

mkdir -p "$WORKDIR"
cd "$WORKDIR"

# Activate your conda env (non-interactive shells)
CONDA_HOME="$HOME/miniconda3"
source "$CONDA_HOME/etc/profile.d/conda.sh"
conda activate pytorch_env

echo "Running: python $SCRIPT"
python "$SCRIPT" --tag $tag --sigmam $sigmam --beta $beta --sigmadiss $sigmadiss --vloss $vloss
echo "Python done: $(date)"

echo "Running: C++ calculation..."
"$WORKDIR/evolve" --tag $tag --sigmam $sigmam --beta $beta --dissipative-model $dissipative_model --sigmadiss $sigmadiss --vloss $vloss

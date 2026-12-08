#!/bin/bash
#SBATCH --job-name=adm-sigmadiss-0.000125
#SBATCH --partition=shared
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=32G
#SBATCH --time=05:00:00
#SBATCH --account=ddp469
#SBATCH --output=%x-%A_%a.out
#SBATCH --constraint=lustre
#SBATCH --mail-user=sar030@ucsd.edu
#SBATCH --mail-type=BEGIN,END,FAIL
# SBATCH --array=0-28%6
#SBATCH --array=0-13%7

set -euo pipefail

echo "Host: $(hostname)"
echo "Start: $(date)"
echo "User : $USER"
echo "Array task ID: ${SLURM_ARRAY_TASK_ID}"

WORKDIR="/expanse/lustre/projects/ddp469/sroy16/gravothermal/"
SCRIPT="initialization.py"

tag=adm
dissipative_model=3
sigmam=0.1
beta=0.75
sigmadiss=0.000125

# vloss_list=(
#  0.001 0.002 0.004 0.006 0.008 0.01 0.02 0.03 0.04 0.05
#  0.06 0.07 0.08 0.1 0.14 0.2 0.3 0.4 0.5 0.6
#  0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5
#)
vloss_list=(0.001 0.01 0.05 0.09 0.1 0.14 0.17 0.2 0.22 0.24 0.26 0.3 0.4 1.5)

vloss=${vloss_list[$SLURM_ARRAY_TASK_ID]}

cd "$WORKDIR"

CONDA_HOME="$HOME/miniconda3"
source "$CONDA_HOME/etc/profile.d/conda.sh"
conda activate pytorch_env

echo "Using vloss=$vloss"

echo "Running: python $SCRIPT"
python "$SCRIPT" \
  --tag "$tag" \
  --sigmam "$sigmam" \
  --beta "$beta" \
  --sigmadiss "$sigmadiss" \
  --vloss "$vloss"

echo "Python done: $(date)"

echo "Running: C++ calculation..."
"$WORKDIR/evolve" \
  --tag "$tag" \
  --sigmam "$sigmam" \
  --beta "$beta" \
  --dissipative-model "$dissipative_model" \
  --sigmadiss "$sigmadiss" \
  --vloss "$vloss"

echo "Done: $(date)"

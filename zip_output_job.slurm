#!/bin/bash
#SBATCH --job-name=atomic-zip
#SBATCH --partition=shared
#SBATCH --account=ddp469
#SBATCH --constraint=lustre
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=5:00:00
#SBATCH --output=%x-%j.out
#SBATCH --mail-user=sar030@ucsd.edu
#SBATCH --mail-type=BEGIN,END,FAIL

set -euo pipefail

cd /expanse/lustre/projects/ddp469/sroy16/gravothermal

archive="atomic_sims.zip"

echo "Starting on $(hostname) at $(date)"
zip -r -MM "$archive" atomic_sims/
unzip -tq "$archive"
echo "Verified archive at $(date): $PWD/$archive"

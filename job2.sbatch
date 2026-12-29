#!/bin/bash -l
#SBATCH --partition=normal
#SBATCH --exclusive
#SBATCH --time=00:30:00
cd $BENCHMARK_FOLDER
module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
echo "nodes $SLURM_JOB_NODELIST"
for a in false true; do export OMPI_MCA_osc_ucx_acc_single_intrinsic=$a
for l in "8 1" "16 8" "128 1"; do set -- $l; export OMP_NUM_THREADS=$2 OMP_PROC_BIND=close OMP_PLACES=cores
  for c in 1 10; do for v in pr allocate; do for m in 500 100; do
    echo "== $v nodes $SLURM_NNODES ranks_per_node $1 threads $2 hardware_atomics $a chunk $c"
    timeout 30 srun --nodes=$SLURM_NNODES --ntasks-per-node=$1 --cpus-per-task=$2 --cpu-bind=cores $v/obj/bench_chunk.x $m 1.0 $c 2>&1 | grep -E "RESULT|rror|STOP"
  done; done; done; done; done; echo ALL_DONE

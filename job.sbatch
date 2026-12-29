#!/bin/bash -l
#SBATCH --partition=normal
#SBATCH --exclusive
#SBATCH --time=00:20:00
cd $BENCHMARK_FOLDER
module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
echo "nodes $SLURM_JOB_NODELIST"
for l in "8 1" "4 2" "128 1" "16 8"; do set -- $l; export OMP_NUM_THREADS=$2 OMP_PROC_BIND=close OMP_PLACES=cores
  for v in pr allocate simple; do echo "== $v nodes $SLURM_NNODES ranks_per_node $1 threads $2"
    R="srun --nodes=$SLURM_NNODES --ntasks-per-node=$1 --cpus-per-task=$2 --cpu-bind=cores"
    timeout 60 $R $v/obj/unittest.x > /dev/null 2>&1; echo "unittest exit $?"
    for m in 500 100; do timeout 60 $R $v/obj/bench.x $m 1.0 2>&1 | grep -E "RESULT|rror|STOP"; done
  done; done; echo ALL_DONE

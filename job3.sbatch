#!/bin/bash -l
#SBATCH --partition=normal
#SBATCH --exclusive
#SBATCH --time=00:30:00
cd $BENCHMARK_FOLDER
module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
echo "nodes $SLURM_JOB_NODELIST"
for l in "8 1" "16 8" "128 1"; do set -- $l; export OMP_NUM_THREADS=$2 OMP_PROC_BIND=close OMP_PLACES=cores
  R="srun --nodes=$SLURM_NNODES --ntasks-per-node=$1 --cpus-per-task=$2 --cpu-bind=cores"
  timeout 40 $R info/obj/unittest.x > /dev/null 2>&1; echo "unittest info $1x$2 exit $?"
  for v in info pr pr_env; do unset OMPI_MCA_osc_ucx_acc_single_intrinsic; b=$v
    [ $v = pr_env ] && { b=pr; export OMPI_MCA_osc_ucx_acc_single_intrinsic=true; }
    for m in 500 100; do for c in 1 10; do echo "== $v nodes $SLURM_NNODES $1x$2 us $m chunk $c"
      timeout 25 $R $b/obj/bench_chunk.x $m 1.0 $c 2>&1 | grep -E "RESULT|rror|STOP"; done; done
  done; done; echo ALL_DONE

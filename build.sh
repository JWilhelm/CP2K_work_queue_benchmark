#!/bin/bash -l
cd $BENCHMARK_FOLDER || exit 1
PY=$(readlink -f $(which python3)); PYLIB=$LD_LIBRARY_PATH; module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
one() { v=$1; o=$PWD/$v/obj; mkdir -p $o; s=$PWD/$v/src; F="-O2 -fopenmp -cpp -ffree-form -D__parallel -D__MPI_F08 -D__SHORT_FILE__=\"q\" -I$s/base -I$o -J$o"
  cd $o && for f in base/machine_cpuid.c base/machine_memory.c mpiwrap/cp_mpi.c; do mpicc -O2 -fopenmp -D__parallel -c $s/$f || return 1; done
  for f in base/kinds base/machine base/base_hooks mpiwrap/mp_perf_env; do mpifort $F -c $s/$f.F || return 1; done
  LD_LIBRARY_PATH=$PYLIB $PY $s/../tools/build_utils/fypp -n -I$s/mpiwrap $s/mpiwrap/message_passing.F message_passing.F || return 1
  mpifort $F -c message_passing.F && mpifort $F -c $s/mpiwrap/mp_work_queue.F || return 1
  mpifort $F -o unittest.x $s/mpiwrap/mp_work_queue_unittest.F *.o && mpifort $F -o bench.x $s/../../bench.F *.o && echo "$v BUILD_OK"; }
for v in pr simple allocate; do (one $v) > $v.log 2>&1 & done; wait; for v in pr simple allocate; do grep -h -A6 "Error\|BUILD_OK\|rror:" $v.log | head -20; done

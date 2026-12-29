module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
for l in "8 1" "4 2"; do set -- $l; export OMP_NUM_THREADS=$2
for v in pr allocate simple; do echo "== $v $1x$2"; nice -n 10 timeout 30 mpirun --bind-to none -n $1 $v/obj/unittest.x </dev/null >/dev/null 2>&1; echo "unittest exit $?"
nice -n 10 timeout 30 mpirun --bind-to none -n $1 $v/obj/bench.x 500 0.5 </dev/null 2>&1 | grep RESULT; done; done

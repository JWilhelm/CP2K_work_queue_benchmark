module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
export OMP_NUM_THREADS=1 OMPI_MCA_pml=ob1 OMPI_MCA_osc=^ucx OMPI_MCA_btl=self,sm
for v in pr allocate simple; do echo "== $v 8x1 without UCX"
nice -n 10 timeout 25 mpirun --bind-to none -n 8 $v/obj/bench.x 500 0.5 </dev/null 2>&1 | grep -E "RESULT|rror" | head; done

"""allocate -> info: ask Open MPI for atomic operations by the network card (other MPI libraries ignore an unknown info key)."""
import sys
p=sys.argv[1]+"/src/mpiwrap/message_passing.F"; s=open(p).read()
def r(a,b):
    global s; assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("""         TYPE(C_PTR)                                        :: address
#endif

         CALL mp_timeset(routineN, handle)
#if defined(__parallel)
         CALL mpi_win_allocate(INT(int_8_size, MPI_ADDRESS_KIND), int_8_size, MPI_INFO_NULL, comm%handle, &
""","""         TYPE(C_PTR)                                        :: address
         TYPE(MPI_Info)                                     :: info
#endif

         CALL mp_timeset(routineN, handle)
#if defined(__parallel)
         CALL mpi_info_create(info, ierr)
         CALL mpi_info_set(info, "acc_single_intrinsic", "true", ierr)
         CALL mpi_win_allocate(INT(int_8_size, MPI_ADDRESS_KIND), int_8_size, info, comm%handle, &
""")
r("""         CALL C_F_POINTER(address, counter, [1])
         CALL add_perf(perf_id=20, count=1)
""","""         CALL mpi_info_free(info, ierr)
         CALL C_F_POINTER(address, counter, [1])
         CALL add_perf(perf_id=20, count=1)
""")
open(p,"w").write(s)

"""Turn the simple queue (one counter on rank 0, MPI_Win_create) into the same queue with MPI_Win_allocate."""
import sys
def replace(path, pairs):
    s = open(path).read()
    for a, b in pairs:
        assert s.count(a) == 1, (path, s.count(a), a)
        s = s.replace(a, b)
    open(path, "w").write(s)
r = sys.argv[1] + "/src/mpiwrap/"
fetch = "      PROCEDURE, PUBLIC, PASS(win), NON_OVERRIDABLE :: fetch_add => mp_win_fetch_add\n"
head = """! **************************************************************************************************
!> \\brief Atomically add to the first element of an integer window and return its previous value.
"""
new = """! **************************************************************************************************
!> \\brief Let MPI allocate one integer counter per rank, which all ranks can change without waiting
!>        for the rank that owns it. The counter is released together with the window.
!> \\param win window
!> \\param comm communicator of the ranks that use the counters
!> \\param counter counter of this rank
! **************************************************************************************************
      SUBROUTINE mp_win_allocate_counter(win, comm, counter)
         CLASS(mp_win_type), INTENT(INOUT)                  :: win
         CLASS(mp_comm_type), INTENT(IN)                    :: comm
         INTEGER(int_8), DIMENSION(:), POINTER, CONTIGUOUS, INTENT(OUT) :: counter

         CHARACTER(LEN=*), PARAMETER :: routineN = 'mp_win_allocate_counter'

         INTEGER                                            :: handle
#if defined(__parallel)
         INTEGER                                            :: ierr
         TYPE(C_PTR)                                        :: address
#endif

         CALL mp_timeset(routineN, handle)
#if defined(__parallel)
         CALL mpi_win_allocate(INT(int_8_size, MPI_ADDRESS_KIND), int_8_size, MPI_INFO_NULL, comm%handle, &
                               address, win%handle, ierr)
         IF (ierr /= 0) CALL mp_stop(ierr, "mpi_win_allocate @ "//routineN)
         CALL C_F_POINTER(address, counter, [1])
         CALL add_perf(perf_id=20, count=1)
#else
         MARK_USED(win)
         MARK_USED(comm)
         NULLIFY (counter)
         CPABORT("mp_win_allocate_counter requires MPI")
#endif
         CALL mp_timestop(handle)
      END SUBROUTINE mp_win_allocate_counter

"""
replace(r + "message_passing.F", [
    (fetch, "      PROCEDURE, PUBLIC, PASS(win), NON_OVERRIDABLE :: allocate_counter => mp_win_allocate_counter\n" + fetch),
    (head, new + head)])
replace(r + "mp_work_queue.F", [
    ("""      CALL mp_allocate(queue%next_chunk, 1)
      queue%next_chunk(1) = 0
      IF (comm%num_pe > 1) THEN
         CALL queue%window%create(queue%next_chunk, queue%comm)
         CALL queue%window%lock_all()
      END IF
""", """      IF (comm%num_pe > 1) THEN
         CALL queue%window%allocate_counter(queue%comm, queue%next_chunk)
         queue%next_chunk(1) = 0
         CALL queue%window%lock_all()
         CALL queue%comm%sync()
      ELSE
         ALLOCATE (queue%next_chunk(1), source=0_int_8)
      END IF
"""),
    ("""         CALL queue%window%free()
      END IF
      CALL mp_deallocate(queue%next_chunk)
""", """         CALL queue%window%free()
         NULLIFY (queue%next_chunk)
      ELSE
         DEALLOCATE (queue%next_chunk)
      END IF
"""),
    ("""ONLY: mp_allocate,&
                                              mp_comm_type,&
                                              mp_deallocate,&
""", """ONLY: mp_comm_type,&
""")])

!> \brief Run time of a queue with jobs of very different lengths, compared with a perfect distribution.
!>        Every job only computes (no MPI call). Usage: bench.x <mean length of a job in us> <perfect run time in s> <jobs per claim>
PROGRAM bench
   USE OMP_LIB, ONLY: omp_get_max_threads, omp_get_wtime
   USE kinds, ONLY: dp, int_8
   USE message_passing, ONLY: mp_comm_type, mp_world_finalize, mp_world_init
   USE mp_work_queue, ONLY: mp_work_queue_type
   IMPLICIT NONE
   INTEGER, PARAMETER :: nruns = 3
   TYPE(mp_comm_type) :: world
   TYPE(mp_work_queue_type) :: queue
   CHARACTER(LEN=32) :: arg
   INTEGER :: irun, nworkers
   INTEGER(int_8) :: first, last, njobs, job, ndone, chunk_size
   REAL(dp) :: mean, wanted, total, t0, t1, wall, in_claim, claim_max, u, x

   CALL mp_world_init(world)
   CALL get_command_argument(1, arg); READ (arg, *) mean; mean = mean*1.0E-6_dp
   CALL get_command_argument(2, arg); READ (arg, *) wanted
   CALL get_command_argument(3, arg); READ (arg, *) chunk_size
   nworkers = world%num_pe*omp_get_max_threads()
   njobs = NINT(wanted*nworkers/mean, int_8)
   CALL queue%create(world, njobs, chunk_size)
   DO irun = 1, nruns
      IF (irun > 1) CALL queue%reset()
      CALL world%sync()
      in_claim = 0; total = 0; ndone = 0
      wall = omp_get_wtime()
!$OMP PARALLEL PRIVATE(first,last,t0,t1,job,x) REDUCTION(+:in_claim,total,ndone)
      DO
         t0 = omp_get_wtime()
         CALL queue%claim(first, last)
         t1 = omp_get_wtime()
         in_claim = in_claim + t1 - t0
         IF (first == last) EXIT
         DO job = first, last - 1
            x = length_of_job(job)
            total = total + x; ndone = ndone + 1
            t1 = t1 + x
            DO WHILE (omp_get_wtime() < t1)
            END DO
         END DO
      END DO
!$OMP END PARALLEL
      wall = omp_get_wtime() - wall
      in_claim = in_claim/omp_get_max_threads()/wall
      claim_max = in_claim
      CALL world%max(wall); CALL world%sum(in_claim); CALL world%max(claim_max)
      CALL world%sum(total); CALL world%sum(ndone)
      IF (ndone /= njobs) ERROR STOP "jobs lost or done twice"
      u = total/nworkers
      IF (world%mepos == 0) WRITE (*, '(A,I6,I4,F8.1,I12,2F10.4,F8.3,2F8.2)') "RESULT", world%num_pe, &
         omp_get_max_threads(), mean*1.0E6_dp, njobs, u, wall, wall/u, 100*in_claim/world%num_pe, 100*claim_max
   END DO
   CALL queue%free()
   CALL mp_world_finalize()
CONTAINS
   !> \brief exponentially distributed length; reproducible function of the job number
   REAL(dp) FUNCTION length_of_job(job)
      INTEGER(int_8), INTENT(IN) :: job
      REAL(dp) :: v
      v = MOD(REAL(job + 1, dp)*0.6180339887498949_dp, 1.0_dp)
      length_of_job = -mean*LOG(1.0_dp - v)
   END FUNCTION length_of_job
END PROGRAM bench

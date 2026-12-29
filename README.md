# Work queues for CP2K: one counter on MPI rank 0 and pull request cp2k/cp2k#7518

Run time of artificial jobs that only compute, with exponentially distributed lengths (mean 0.5 ms or 0.1 ms), divided by the ideal run time (all jobs perfectly distributed; about 1 s in every test).
Computed on Noctua 2 (128 cores per node, whole nodes) with Open MPI 5.0.8 and UCX (module toolchain foss/2025b).

![Run time](queue.png)

| Name in the outputs | Version |
|---|---|
| `simple` | one counter on rank 0, memory window from `MPI_Win_create` (first version, slow) |
| `allocate` | the same with `MPI_Win_allocate` |
| `info` | the same with `MPI_Win_allocate` and the hint `acc_single_intrinsic` for Open MPI: branch [simple-work-queue](https://github.com/JWilhelm/cp2k/tree/simple-work-queue) (there also with checks of the MPI error codes and a start value of the counter that does not depend on the memory model of MPI; `final` in `job4_*.out`) |
| `pr` | pull request cp2k/cp2k#7518 |
| `pr_env`, `hardware_atomics true` | with the environment variable `OMPI_MCA_osc_ucx_acc_single_intrinsic=true` |

Columns of a `RESULT` line: MPI ranks, threads, mean length of a job (µs), number of jobs, ideal run time (s), run time (s), run time / ideal run time, mean and largest share of time spent in requests (%).
`chunk` is the number of jobs per request. A test without `RESULT` lines did not end within its time limit (60 s in `job.sbatch`, 30 s in `job2.sbatch`, 25 s in `job3.sbatch`).

- `bench.F`, `bench_chunk.F`: test program; `build.sh`: compilation; `make_allocate.py`, `make_info.py`: changes from `simple` to `allocate` and `info`
- `job*.sbatch`: Slurm jobs, `login.sh`, `noucx.sh`: short tests with 8 cores; `noucx.sh` switches UCX off
- `figure.py`: draws the figure from `outputs/`

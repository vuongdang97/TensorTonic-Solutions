import torch
import triton
import triton.language as tl


@triton.jit
def transpose_kernel(
    a_ptr, out_ptr,
    M, N,
    stride_am, stride_an,
    stride_om, stride_on,
    BLOCK_M: tl.constexpr, BLOCK_N: tl.constexpr,
):
    # Write code here
    pid_m = tl.program_id(axis = 0)
    pid_n = tl.program_id(axis = 1)
    offset_m = pid_m*BLOCK_M + tl.arange(0, BLOCK_M)
    offset_n = pid_n*BLOCK_N + tl.arange(0, BLOCK_N)
    offset_a = offset_m[:, None]*stride_am + offset_n[None, :]*stride_an
    offset_o = offset_m[:, None]*stride_on + offset_n[None, :]*stride_om
    mask = (offset_m[:, None] < M) & (offset_n[None, :] < N)
    a = tl.load(a_ptr + offset_a, mask = mask)
    tl.store(out_ptr + offset_o, a, mask = mask)

def solve(A: torch.Tensor, out: torch.Tensor) -> None:
    """Launch transpose_kernel: out[j, i] = A[i, j]."""
    M, N = A.shape
    BLOCK_M = 32
    BLOCK_N = 32
    grid = (triton.cdiv(M, BLOCK_M), triton.cdiv(N, BLOCK_N))
    transpose_kernel[grid](
        A, out,
        M, N,
        A.stride(0), A.stride(1),
        out.stride(0), out.stride(1),
        BLOCK_M=BLOCK_M, BLOCK_N=BLOCK_N,
    )
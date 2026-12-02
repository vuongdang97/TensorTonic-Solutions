#include <cuda_runtime.h>

__global__ void dot_kernel(const float* A, const float* B, float* result, int N) {
    // Write code here
    int idx = blockIdx.x*blockDim.x + threadIdx.x;
    int tid = threadIdx.x;
    __shared__ float s[256];
    s[tid] = 0;
    if(idx < N){
        s[tid] += A[idx]*B[idx];
    }
    __syncthreads();
    for(int i = blockDim.x/2; i > 0; i/=2){
        if(tid < i){
            s[tid] += s[tid + i];
        }
        __syncthreads();
    }
    if(tid == 0){
        atomicAdd(result, s[0]);
    }
}

extern "C" void solve(const float* A, const float* B, float* result, int N) {
    int threads = 256;
    int blocks = (N + threads - 1) / threads;
    cudaMemset(result, 0, sizeof(float));
    dot_kernel<<<blocks, threads>>>(A, B, result, N);
    cudaDeviceSynchronize();
}

#include <cuda_runtime.h>

__global__ void matmul_kernel(const float* A, const float* B, float* C, int M, int N, int K) {
    // Write code here
    int j = blockDim.x*blockIdx.x + threadIdx.x;
    int i = blockDim.y*blockIdx.y + threadIdx.y;
    if(i < M && j < N){
        C[i*N + j] = 0;
        for(int k = 0; k < K; k++){
            C[i*N+ j] += A[i*K + k]*B[k*N + j];
        }
    }
}

extern "C" void solve(const float* A, const float* B, float* C, int M, int N, int K) {
    dim3 threads(16, 16);
    dim3 blocks((N + 15) / 16, (M + 15) / 16);
    matmul_kernel<<<blocks, threads>>>(A, B, C, M, N, K);
    cudaDeviceSynchronize();
}

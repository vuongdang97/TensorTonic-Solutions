#include <cuda_runtime.h>

__global__ void mean_variance_kernel(const float* input, float* mean_out, float* var_out, int N) {
    // Write code here
    int tid = threadIdx.x;
    int idx = blockDim.x*blockIdx.x + threadIdx.x;
    __shared__ float mean[256];
    __shared__ float var[256];
    mean[tid] = 0;
    var[tid] = 0;
    if(idx < N){
        mean[tid] = input[idx];
        var[tid] = input[idx]*input[idx];
    }
    __syncthreads();
    for(int i = blockDim.x/2; i > 0; i/=2){
        if(tid < i){
            mean[tid] += mean[tid+i];
            var[tid] += var[tid+i];
        }
        __syncthreads();
    }
    if(tid == 0){
        atomicAdd(mean_out, mean[0]);
        atomicAdd(var_out, var[0]);
    }
}

__global__ void final_mean_variance(float* mean_out, float* var_out, int N){
    mean_out[0] /= N;
    var_out[0] = var_out[0]/N - mean_out[0]*mean_out[0];
}

extern "C" void solve(const float* input, float* mean_out, float* var_out, int N) {
    int threads = 256;
    int blocks = (N + threads - 1) / threads;
    cudaMemset(mean_out, 0, sizeof(float));
    cudaMemset(var_out, 0, sizeof(float));
    mean_variance_kernel<<<blocks, threads>>>(input, mean_out, var_out, N);
    final_mean_variance<<<1, 1>>>(mean_out, var_out, N);
    cudaDeviceSynchronize();
}

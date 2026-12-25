#pragma once
// Keep in sync with src/lib.rs. Call on a single sampling thread.
typedef struct {
    double cpu, memoryUsed, memoryTotal, gpu;
    double diskFree, diskTotal, download, upload;
} PulseReading;
PulseReading pulse_read(void);

#pragma once
// Keep in sync with src/lib.rs. Call on a single sampling thread.
typedef struct {
    double cpu;
    double memoryUsed;
    double memoryTotal;
    double gpu;
    double diskFree;
    double diskTotal;
    double download;
    double upload;
} PulseReading;
PulseReading pulse_read(void);

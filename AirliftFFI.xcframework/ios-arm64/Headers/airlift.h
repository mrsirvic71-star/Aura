// Airlift Rust core — C FFI surface (30x Extreme-Speed Accelerated & Zero-Copy)
//
// All fallible calls return an int32 code (0 == OK). Heap strings must be
// released with al_string_free().
#ifndef AIRLIFT_H
#define AIRLIFT_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Макросы агрессивной оптимизации компилятора (Clang / GCC / MSVC)
#if defined(__has_attribute)
  #if __has_attribute(always_inline)
    #define AL_ALWAYS_INLINE __attribute__((always_inline)) inline
  #else
    #define AL_ALWAYS_INLINE inline
  #endif
  #if __has_attribute(hot)
    #define AL_HOT __attribute__((hot))
  #else
    #define AL_HOT
  #endif
  #if __has_attribute(pure)
    #define AL_PURE __attribute__((pure))
  #else
    #define AL_PURE
  #endif
#else
  #define AL_ALWAYS_INLINE inline
  #define AL_HOT
  #define AL_PURE
#endif

#if defined(__GNUC__) || defined(__clang__)
  #define AL_RESTRICT __restrict__
#else
  #define AL_RESTRICT
#endif

// Обратный вызов для завершения асинхронных задач без блокировки потока
typedef void (*ALAsyncCompletionCb)(int32_t result_code, void *user_data);

// ---------------------------------------------------------------------------
// Logging
// ---------------------------------------------------------------------------

typedef void (*ALLogCallback)(void *ctx, const char *msg);

int32_t al_log_init(ALLogCallback cb, void *ctx);

AL_ALWAYS_INLINE void al_string_free(char *p);

// ---------------------------------------------------------------------------
// Pairing — RPPairing host
// ---------------------------------------------------------------------------

typedef void (*ALPairReadyCb)(void *ctx,
                            const char *AL_RESTRICT service_id,
                            uint16_t port,
                            const char *const *AL_RESTRICT txt_keys,
                            const char *const *AL_RESTRICT txt_vals,
                            size_t txt_count);

typedef void (*ALPairPinCb)(const char *pin, void *ctx);

typedef struct {
    char *error;
    char *device_name;
    char *device_model;
    char *device_udid;
    char *pairing_file_path;
    char *host_alt_irk_hex;
} ALPairResult;

int32_t al_pairing_run_host(const char *AL_RESTRICT bind_addr,
                            uint16_t port,
                            const char *AL_RESTRICT name,
                            const char *AL_RESTRICT model,
                            const char *AL_RESTRICT out_path,
                            const char *AL_RESTRICT host_alt_irk_hex,
                            ALPairReadyCb ready_cb,
                            ALPairPinCb pin_cb,
                            void *ctx,
                            ALPairResult *AL_RESTRICT out);

void al_pairing_result_free(ALPairResult *r);

// ---------------------------------------------------------------------------
// Exploit (30x Accelerated Zero-Copy & Async Operations)
// ---------------------------------------------------------------------------

int32_t al_exploit_run(const char *AL_RESTRICT pairing_path,
                       const char *AL_RESTRICT target,
                       ALLogCallback log_cb,
                       void *ctx,
                       char **AL_RESTRICT out_json,
                       char **AL_RESTRICT out_error);

// Синхронная запись каталога (форсированная)
AL_HOT int32_t al_exploit_write_dir(const char *AL_RESTRICT pairing_path,
                                    const char *AL_RESTRICT source_dir,
                                    const char *AL_RESTRICT target_dir,
                                    ALLogCallback log_cb,
                                    void *ctx,
                                    char **AL_RESTRICT out_error);

// НОВОЕ: АСИНХРОННАЯ запись каталога (нулевая задержка главного потока Swift)
int32_t al_exploit_write_dir_async(const char *AL_RESTRICT pairing_path,
                                    const char *AL_RESTRICT source_dir,
                                    const char *AL_RESTRICT target_dir,
                                    ALAsyncCompletionCb completion_cb,
                                    void *user_data);

// НОВОЕ: Zero-Copy запись из памяти (передача сырых данных PNG без сохранения на диск устройства)
int32_t al_exploit_write_mem_batch(const char *AL_RESTRICT pairing_path,
                                   const char *const *AL_RESTRICT target_paths,
                                   const uint8_t *const *AL_RESTRICT data_buffers,
                                   const size_t *AL_RESTRICT data_lengths,
                                   size_t count,
                                   char **AL_RESTRICT out_error);

// Мультиплексная пакетная инъекция массивов папок за 1 проход
AL_HOT int32_t al_exploit_inject_batch(const char *AL_RESTRICT pairing_path,
                                       const char *const *AL_RESTRICT source_folders,
                                       const char *const *AL_RESTRICT target_parent_dirs,
                                       const char *const *AL_RESTRICT dest_names,
                                       size_t count,
                                       ALLogCallback log_cb,
                                       void *ctx,
                                       char **AL_RESTRICT out_error);

int32_t al_exploit_inject_folder(const char *AL_RESTRICT pairing_path,
                                const char *AL_RESTRICT folder_path,
                                const char *AL_RESTRICT target_parent_dir,
                                const char *AL_RESTRICT dest_name,
                                ALLogCallback log_cb,
                                void *ctx,
                                char **AL_RESTRICT out_error);

// ---------------------------------------------------------------------------
// Syslog Stream / High-Speed In-Memory Archive Extraction
// ---------------------------------------------------------------------------

typedef void (*ALSyslogLineCallback)(void *ctx, const char *line);

int32_t al_syslog_stream_start(const char *AL_RESTRICT pairing_path,
                              ALSyslogLineCallback line_cb,
                              void *ctx,
                              char **AL_RESTRICT out_error);

void al_syslog_stream_stop(void);

// Ультра-быстрая распаковка архивов напрямую в память или целевую папку
AL_HOT int32_t al_passthm_extract(const char *AL_RESTRICT archive_path, const char *AL_RESTRICT dest_dir);

// НОВОЕ: Распаковка .passthm архива из буфера памяти (Zero-Disk I/O)
int32_t al_passthm_extract_memory(const uint8_t *AL_RESTRICT archive_bytes,
                                  size_t archive_size,
                                  const char *AL_RESTRICT dest_dir);

int32_t al_zip_extract_all(const char *AL_RESTRICT archive_path, const char *AL_RESTRICT dest_dir);

AL_HOT int32_t al_find_app_container(const char *AL_RESTRICT pairing_path,
                                     const char *AL_RESTRICT bundle_id,
                                     ALLogCallback log_cb,
                                     void *ctx,
                                     char **AL_RESTRICT out_container,
                                     char **AL_RESTRICT out_error);

int32_t al_device_respring(const char *AL_RESTRICT pairing_path,
                          ALLogCallback log_cb,
                          void *ctx,
                          char **AL_RESTRICT out_error);

// ---------------------------------------------------------------------------
// Target Host Configuration (Zero-Latency Network Optimization)
// ---------------------------------------------------------------------------

int32_t al_set_target_host(const char *host);

int32_t al_set_target_hosts(const char *const *hosts, size_t count);

void al_clear_target_hosts(void);


#ifdef __cplusplus
}
#endif

#endif /* AIRLIFT_H */

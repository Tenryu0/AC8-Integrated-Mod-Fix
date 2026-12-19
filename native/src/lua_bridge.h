#pragma once
// Shared-UE4SS LuaMadeSimple bridge for AC8 Mouse Flight Control Standalone Editions A & B.
// Preserves the exact RC::LuaMadeSimple::Lua (0xA8) ABI verified on both:
//   - Edition A target: UE4SS 3.0.1-1152-ge3ba1016 (MSVC x64)
//   - Edition B target: UE4SS 4.0.0                (MSVC x64)
// Also supports read-only opcode-verified reuse of newer compatible user-installed UE4SS builds
// without downgrading or overwriting the user's shared runtime.

#include "vendor/ue4ss/LuaMadeSimple.hpp"
#include <bcrypt.h>
#include <cstring>
#include <cstdio>
#pragma comment(lib, "bcrypt.lib")

namespace ac8_bridge {

constexpr unsigned char kUe4ss301_1152_Sha256[32] = {
    0x68, 0x0A, 0x02, 0x68, 0x90, 0xAB, 0xB4, 0xD0, 0xDF, 0x22, 0x11, 0x25, 0x1F, 0x8D, 0xEF, 0xC1,
    0x68, 0x1A, 0x58, 0x42, 0x75, 0xF1, 0x52, 0x1D, 0xCC, 0x0F, 0xE3, 0x0A, 0xF4, 0x80, 0x00, 0x6F
};

constexpr unsigned char kUe4ss400_Sha256[32] = {
    0x38, 0x43, 0xD8, 0x1A, 0x82, 0x80, 0x09, 0x6B, 0x0D, 0xE3, 0xC7, 0x50, 0xEE, 0xBF, 0x15, 0x50,
    0x7E, 0x37, 0x4C, 0x25, 0x0D, 0xC5, 0x51, 0xCB, 0xF0, 0x7E, 0x7B, 0xE7, 0xAC, 0xC1, 0xE2, 0xBA
};

// Exact x86-64 machine code verified identically in both UE4SS 3.0.1-1152 and UE4SS 4.0.0:
//   RC::LuaMadeSimple::Lua::Lua(lua_State*):
//     xor eax, eax
//     mov [rcx+0x00], rdx
//     mov [rcx+0x08..0x28], rax
//     mov dword ptr [rcx+0x30], eax
//     mov byte ptr [rcx+0x98], al
//     mov rax, rcx
//     mov [rcx+0xA0], rcx
//     ret
constexpr unsigned char kExpectedCtorOpcodes[45] = {
    0x33, 0xC0,
    0x48, 0x89, 0x11,
    0x48, 0x89, 0x41, 0x08,
    0x48, 0x89, 0x41, 0x10,
    0x48, 0x89, 0x41, 0x18,
    0x48, 0x89, 0x41, 0x20,
    0x48, 0x89, 0x41, 0x28,
    0x89, 0x41, 0x30,
    0x88, 0x81, 0x98, 0x00, 0x00, 0x00,
    0x48, 0x8B, 0xC1,
    0x48, 0x89, 0x89, 0xA0, 0x00, 0x00, 0x00,
    0xC3
};

// RC::LuaMadeSimple::Lua::~Lua(): add rcx, 8; jmp std::vector::_Tidy
constexpr unsigned char kExpectedDtorPrefix[5] = {
    0x48, 0x83, 0xC1, 0x08, 0xE9
};

inline char g_runtime_tag[160] = "unverified";

inline bool verify_live_exports_and_abi(HMODULE module) {
    static constexpr const char* kSymbols[6] = {
        "??0Lua@LuaMadeSimple@RC@@QEAA@PEAUlua_State@@@Z",
        "??1Lua@LuaMadeSimple@RC@@QEAA@XZ",
        "?get_stack_size@Lua@LuaMadeSimple@RC@@QEBAHXZ",
        "?is_number@Lua@LuaMadeSimple@RC@@QEBA_NH@Z",
        "?get_number@Lua@LuaMadeSimple@RC@@QEBANH@Z",
        "?set_number@Lua@LuaMadeSimple@RC@@QEBAXN@Z"
    };
    FARPROC procs[6]{};
    for (int i = 0; i < 6; ++i) {
        procs[i] = GetProcAddress(module, kSymbols[i]);
        if (!procs[i]) return false;
    }
    const auto* ctor_bytes = reinterpret_cast<const unsigned char*>(procs[0]);
    const auto* dtor_bytes = reinterpret_cast<const unsigned char*>(procs[1]);
    __try {
        if (std::memcmp(ctor_bytes, kExpectedCtorOpcodes, sizeof(kExpectedCtorOpcodes)) != 0) {
            return false;
        }
        if (std::memcmp(dtor_bytes, kExpectedDtorPrefix, sizeof(kExpectedDtorPrefix)) != 0) {
            return false;
        }
        return true;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        return false;
    }
}

inline bool hash_module_file(HMODULE module, unsigned char (&digest)[32]) {
    wchar_t path[MAX_PATH]{};
    if (!module || !GetModuleFileNameW(module, path, MAX_PATH)) return false;
    HANDLE file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (file == INVALID_HANDLE_VALUE) return false;
    BCRYPT_ALG_HANDLE alg = nullptr;
    BCRYPT_HASH_HANDLE hash = nullptr;
    bool ok = BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, nullptr, 0) >= 0;
    if (ok) ok = BCryptCreateHash(alg, &hash, nullptr, 0, nullptr, 0, 0) >= 0;
    unsigned char buffer[65536]{};
    DWORD read = 0;
    while (ok) {
        if (!ReadFile(file, buffer, sizeof(buffer), &read, nullptr)) { ok = false; break; }
        if (!read) break;
        ok = BCryptHashData(hash, buffer, read, 0) >= 0;
    }
    if (ok) ok = BCryptFinishHash(hash, digest, sizeof(digest), 0) >= 0;
    if (hash) BCryptDestroyHash(hash);
    if (alg) BCryptCloseAlgorithmProvider(alg, 0);
    CloseHandle(file);
    return ok;
}

inline const char* runtime_tag() {
    return g_runtime_tag;
}

} // namespace ac8_bridge

inline bool compatible_lua_runtime() {
    HMODULE module = GetModuleHandleW(L"UE4SS.dll");
    if (!module) {
        std::snprintf(ac8_bridge::g_runtime_tag, sizeof(ac8_bridge::g_runtime_tag), "missing-UE4SS.dll");
        return false;
    }
    unsigned char digest[32]{};
    if (!ac8_bridge::hash_module_file(module, digest)) {
        std::snprintf(ac8_bridge::g_runtime_tag, sizeof(ac8_bridge::g_runtime_tag), "hash-read-failed");
        return false;
    }
    if (std::memcmp(digest, ac8_bridge::kUe4ss301_1152_Sha256, 32) == 0) {
        std::snprintf(ac8_bridge::g_runtime_tag, sizeof(ac8_bridge::g_runtime_tag),
                      "UE4SS-3.0.1-1152-ge3ba1016 (pinned-sha256)");
        return true;
    }
    if (std::memcmp(digest, ac8_bridge::kUe4ss400_Sha256, 32) == 0) {
        std::snprintf(ac8_bridge::g_runtime_tag, sizeof(ac8_bridge::g_runtime_tag),
                      "UE4SS-4.0.0 (verified-sha256)");
        return true;
    }
    if (ac8_bridge::verify_live_exports_and_abi(module)) {
        std::snprintf(ac8_bridge::g_runtime_tag, sizeof(ac8_bridge::g_runtime_tag),
                      "UE4SS-user-installed (abi-opcode-verified sha256=%02x%02x%02x%02x...)",
                      digest[0], digest[1], digest[2], digest[3]);
        return true;
    }
    std::snprintf(ac8_bridge::g_runtime_tag, sizeof(ac8_bridge::g_runtime_tag),
                  "refused-incompatible-UE4SS (sha256=%02x%02x%02x%02x...)",
                  digest[0], digest[1], digest[2], digest[3]);
    return false;
}

using LuaView = RC::LuaMadeSimple::Lua;
// Verified identically in UE4SS 3.0.1-1152 and UE4SS 4.0.0: registry reference at +0xA0, total 0xA8.
static_assert(sizeof(LuaView) == 0xA8 && alignof(LuaView) == 8, "UE4SS Lua wrapper ABI changed");

template<size_t N>
bool read_numbers(const LuaView& lua, double (&args)[N]) {
    if (lua.get_stack_size() != N) return false;
    // get_number removes the value, so pop in reverse order.
    for (size_t i = N; i > 0; --i) {
        if (!lua.is_number(-1)) return false;
        args[i - 1] = lua.get_number(-1);
        if (!std::isfinite(args[i - 1])) return false;
    }
    return true;
}

inline bool live_pointer_number(double n) {
    return n >= 65536 && n <= static_cast<double>(0x00007fffffff0000ull) &&
           n == std::floor(n) && (static_cast<uintptr_t>(n) & 7) == 0;
}

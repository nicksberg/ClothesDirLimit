// ClothesDirLimit - raises the GTA San Andreas player.img directory limit from 550 to 1024 entries
// Copyright (C) 2026 nicksberg and Claude
// SPDX-License-Identifier: GPL-3.0-only
//
// This program is free software: you can redistribute it and/or modify it under the terms of the
// GNU General Public License version 3 as published by the Free Software Foundation.
// It is distributed WITHOUT ANY WARRANTY; see <https://www.gnu.org/licenses/gpl-3.0.html>.
// Additional term under section 7(b): keep the original authors' names (nicksberg and Claude)
// in the source and in the documentation of copies and modified versions.

#include <windows.h>

#include <cstdint>
#include <cstring>

namespace
{
    constexpr std::uint32_t kEntries = 1024;       // the new limit
    constexpr std::uint32_t kOldEntries = 550;
    constexpr std::uint32_t kOldTable = 0xBBCDC8;
    constexpr std::size_t kEntrySize = 32;

    // The two places of GTA SA 1.0 US that create the directory of player.img: "push table", "push 550".
    constexpr std::uintptr_t kSites[] = {0x5A4190, 0x5A69E3};

#pragma pack(push, 1)
    struct Code
    {
        std::uint8_t pushTable;
        std::uint32_t table;
        std::uint8_t pushEntries;
        std::uint32_t entries;
    };
#pragma pack(pop)
    static_assert(sizeof(Code) == 10);

    constexpr std::uint8_t kPush = 0x68;

    alignas(16) std::uint8_t g_table[kEntries * kEntrySize];

    bool IsReadable(std::uintptr_t address)
    {
        MEMORY_BASIC_INFORMATION info{};
        if (!VirtualQuery(reinterpret_cast<const void*>(address), &info, sizeof(info)) || info.State != MEM_COMMIT ||
            (info.Protect & (PAGE_NOACCESS | PAGE_GUARD)))
        {
            return false;
        }
        return address + sizeof(Code) <= reinterpret_cast<std::uintptr_t>(info.BaseAddress) + info.RegionSize;
    }

    // Another version of the game, or another mod has changed it: leave it alone.
    bool IsOriginal(std::uintptr_t address)
    {
        if (!IsReadable(address))
        {
            return false;
        }
        Code code{};
        std::memcpy(&code, reinterpret_cast<const void*>(address), sizeof(code));
        return code.pushTable == kPush && code.table == kOldTable && code.pushEntries == kPush && code.entries == kOldEntries;
    }

    void Patch(std::uintptr_t address)
    {
        const Code code{kPush, static_cast<std::uint32_t>(reinterpret_cast<std::uintptr_t>(g_table)), kPush, kEntries};
        void* target = reinterpret_cast<void*>(address);
        DWORD protection = 0;
        if (VirtualProtect(target, sizeof(code), PAGE_EXECUTE_READWRITE, &protection))
        {
            std::memcpy(target, &code, sizeof(code));
            VirtualProtect(target, sizeof(code), protection, &protection);
            FlushInstructionCache(GetCurrentProcess(), target, sizeof(code));
        }
    }
}

BOOL WINAPI DllMain(HINSTANCE module, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH)
    {
        DisableThreadLibraryCalls(module);
        if (IsOriginal(kSites[0]) && IsOriginal(kSites[1]))
        {
            Patch(kSites[0]);
            Patch(kSites[1]);
        }
    }
    return TRUE;
}
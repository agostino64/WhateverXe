# Deep Idle wake on a Dell Tiger Lake laptop

This branch combines WhateverXe 0.8.7 with the CSB restoration patch and the optional ACPI table for power-button wake. The hardware results below were recorded with the [patched 0.8.6 build](https://github.com/agostino64/WhateverXe/tree/296ead2dd84d0d5f82cad70e25871f5bb7788454) on a Dell Latitude 3420 with an Intel Core i5-1135G7, Intel Iris Xe (8086:9A49), macOS Tahoe 26.7.3 (25G342), OpenCore 1.0.8, and S0ixStandby 0.5.19. The 0.8.7 integration still needs a sleep and wake test on this hardware.

## What changed

- **Graphics restoration.** [WhateverXe #203](https://github.com/b00t0x/WhateverXe/issues/203) preserves the integrated GPU's retained command status buffer (CSB) state across Deep Idle. This branch includes [91270's 0.8.6 port](https://github.com/91270/WhateverXe/commit/89ee0b8962a2c1a0a4a4ac2086a6082b5f458010) and [labrouss's two kernel-stack adjustments](https://github.com/b00t0x/WhateverXe/issues/203#issuecomment-7235639150). S0ixStandby 0.5.19 recognizes the routed hook and skips its own GPU reset on resume.
- **Power-button wake.** The Dell firmware exposes the power button as `\_SB.PBTN` and declares GPE `0x18` through `_PRW`. During the failed button-wake tests, macOS resumed at the RTC alarm and the embedded controller reported a pending event on GPE `0x6e`. The [optional SSDT](acpi/SSDT-PBTN-PRW0.dsl) registers that embedded-controller event as a Deep Idle wake source through `PBTN.PRW0`. The method is adapted from the [Dell G15 investigation in WhateverXe #80](https://github.com/b00t0x/WhateverXe/issues/80).

## Apply on matching hardware

1. Build the branch using the [WhateverXe build instructions](../README.md#build-and-test). Use the resulting release `WhateverXe.kext` and add `-wex-tgl-s0-csb-resync` to the existing OpenCore boot arguments.
2. With [S0ixStandby 0.5.19](https://github.com/labrouss/S0ixStandby/releases/tag/v0.5.19) and its Deep Idle SSDT configured, verify that your machine has `\_SB.PBTN` and that its embedded controller exposes GPE `0x6e`. The table is specific to that wiring.
3. Compile the table with `iasl -we docs/acpi/SSDT-PBTN-PRW0.dsl`. Put the generated AML in OpenCore's ACPI folder and enable it under `ACPI → Add`.
4. After rebooting, verify `TGLS0SleepHookRouted = Yes` and `acpi-wake-s0-gpe = 110` for `PBTN`.

```sh
ioreg -lw0 -d1 | grep TGLS0SleepHookRouted
ioreg -p IODeviceTree -rn PBTN -d1 -lw0 | grep acpi-wake
```

For an initial test, save your work and use an RTC alarm as a fallback. Schedule `sudo pmset relative wake 120`, enter sleep, and briefly press the power button well before the deadline. In the power log, look for `Wake from Deep Idle` with `PBTN/User` or `PBTN/UserActivity Assertion`.

## Observed result with patched 0.8.6

Before the SSDT, three controlled cycles recovered at the scheduled RTC alarm while the button test failed. The ACPI table made GPE `0x6e` visible as a Deep Idle wake source and three short tests on AC power resumed through `PBTN`, after 8, 6 and 9 seconds. S0ixStandby reported sleep type 7 and `GPE 0x6e (EC)` as the last wake source.

The successful configuration used the CSB flag and the SSDT with the firmware's `_DSM` calls enabled. The measured `SLP_S0` residency was zero. Lid, keyboard, touchpad and long-duration wake need their own validation.

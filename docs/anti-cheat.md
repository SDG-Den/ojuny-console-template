# Anti-cheat

Linux support for Easy Anti-Cheat (EAC) and BattlEye is a per-game decision made
by the developer. No local setting makes an unsupported game work. The console
page has two layers: runtime preparation for all anti-cheat games, and an
optional EACv2 boot mode that uses the CachyOS-signed kernel.

## Runtime preparation

- **Unprivileged user namespaces**: `user.max_user_namespaces = 2147483647`.
  Proton and the EAC/BattlEye runtimes create user namespaces.
- **32-bit graphics**: 32-bit libraries for Proton and the Windows anti-cheat
  client inside the prefix.
- **Max map count**: `vm.max_map_count = 1048576`.
- **PROTON_LOG**: optional `PROTON_LOG=1` diagnostic.

Steam-side requirements:

1. Launch through Steam, not a direct executable.
2. Install `Proton EasyAntiCheat Runtime` and `Proton BattlEye Runtime` from
   Library > Tools.
3. Select a Proton version per game under Properties > Compatibility.
4. Verify files or delete `steamapps/compatdata/<appid>` after a failed start.

The developer must enable Linux support and ship the Linux anti-cheat module.
The page does not install EAC or BattlEye itself.

## EACv2 boot mode

Epic's EACv2 does not load a kernel module. It uses eBPF and verifies how the
system booted. The CachyOS EAC kernel and signed systemd-boot provide the chain.
The Anti-cheat page's **EACv2 boot mode** switch installs them through the
`nix-cachyos-kernel` input and creates an `eac-gaming` specialisation. The
normal boot entry keeps the regular kernel.

### Requirements

- UEFI x86_64 with Secure Boot, TPM 2.0 and IOMMU enabled in firmware. AMD
  IOMMU is AMD-Vi; Intel is VT-d.
- Secure Boot must trust the CachyOS EAC CA. The page places
  `cachyos-eac-ca.der` in `/var/lib/sbctl/keys/custom`; it does not enroll it.
- systemd-boot. The CachyOS signed systemd-boot is used while EACv2 is on;
  Lanzaboote is disabled.
- Measured boot into TPM 2.0 by the signed systemd-boot.
- Kernel lockdown in integrity mode, signed modules only, kexec disabled and
  BPF LSM active. The CachyOS EAC module sets:

  ```text
  lockdown=integrity
  lsm=landlock,lockdown,yama,integrity,bpf
  iommu.passthrough=0
  intel_iommu=on
  module.sig_enforce=1
  sysctl.kernel.kexec_load_disabled=1
  kernel.kexec_load_disabled=1
  ```

- NVIDIA: Turing or newer uses the open module (`hardware.nvidia.open = true`
  on the Graphics page); Maxwell, Pascal and Volta use the proprietary module
  (`false`). Leave `hardware.nvidia.package` unset; the EAC kernel package
  selects the matching signed userspace and module. AMD and Intel use their
  normal drivers.
- No unsigned DKMS or arbitrary out-of-tree modules in the EAC boot. Only the
  signed CachyOS NVIDIA, Realtek r8125 and ZFS modules are supported.

### Setup

1. Back up boot files and keep a recovery method. Keep the LUKS passphrase or
   BitLocker recovery key available.
2. Enable Secure Boot, TPM 2.0 and IOMMU in firmware. Reboot to firmware with
   `systemctl reboot --firmware-setup`.
3. Enable **EACv2 boot mode** on the Anti-cheat page and rebuild.
4. The CA is staged at `/var/lib/sbctl/keys/custom/cachyos-eac-ca.der`. In
   Setup Mode, enroll it together with your own keys:

   ```console
   sudo sbctl enroll-keys --append --partial db --custom --ignore-immutable
   ```

   Do not replace existing keys. Enroll the CachyOS EAC CA alongside them.
5. Enable Secure Boot in firmware.
6. Reboot and select the `eac-gaming` specialisation in systemd-boot. It uses
   the CachyOS-signed EAC kernel and the stricter kernel parameters.
7. For Epic's installer, the `epic-eac` service is enabled. Run the game
   through Epic's official launcher and approve its authorization prompt.

Do not re-sign the EAC kernel or the CachyOS signed systemd-boot. Do not
generate a self-signed UKI for the EAC entry; EAC no longer recognizes it.

### Diagnostics

- EAC service log:
  `steamapps/compatdata/<appid>/pfx/drive_c/users/steamuser/AppData/Roaming/EasyAntiCheat/service.log`
- Proton log: enable the `PROTON_LOG` switch, reproduce the failure, then read
  `steam-<appid>.log` in the home directory.
- Secure Boot and CA state: `sbctl status`, `mokutil --sb-state`.
- TPM state: `systemd-analyze has-tpm2` or `tpm2_getcap properties-fixed`.
- IOMMU: `dmesg | grep -e DMAR -e IOMMU` or check `/sys/kernel/iommu_groups`.

### Limits

- EACv2 boot mode is experimental. It is not a general compatibility switch and
  no game is guaranteed to work.
- The CachyOS signed kernel is x86_64 only and requires systemd-boot. GRUB and
  rEFInd are not supported for the EAC entry.
- Secure Boot, TPM 2.0, IOMMU and TPM measured boot are firmware features. The
  template can set the OS side but cannot enable them.
- The page cannot enroll keys or change firmware trust. That is a manual,
  one-time operation with a recovery path.

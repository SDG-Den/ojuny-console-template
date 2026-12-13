# PLAN
# Control: the Secure Boot page (05-System, order 80): Lanzaboote, the Other
#   systems rEFInd entry and the recovery UKI.
# Installs: sbctl, the Lanzaboote modules, rEFInd and the recovery boot entry.
# Tools: lanzaboote, refind-nix, sbctl, efibootmgr, the backend shell helpers.
# Wiring: custom. Keeps the UEFI/systemd-boot assertions and the stale-payload
#   cleanup service.
# How: port the mainline secureboot front module; gated logic stays in the
#   boot/recovery backends, and the cleanup script is referenced from
#   modules/backend/05-system/.
# Backends: modules/backend/05-system/11-boot.nix (system-multiboot-backend,
#   system-bootorder), 13-recovery-backend.nix (system-recovery-backend),
#   lanzaboote-cleanup.sh, multiboot.sh, multiboot-cleanup.sh, recovery-uki.sh,
#   recovery-cleanup.sh, bootorder.sh.

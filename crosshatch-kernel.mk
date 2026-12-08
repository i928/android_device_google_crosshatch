# CROSSHATCH_KERNEL selects the kernel for both the board config (kernel
# source/config/dtb) and the product config (files that name msm-4.19 vs
# msm-4.14 sysfs nodes). 4.19 = kernel/google/msm-4.19 (lineage-24.0_pr-b1c1),
# 4.14 = kernel/google/msm-4.14 (b1c1_defconfig).
CROSSHATCH_KERNEL ?= 4.19

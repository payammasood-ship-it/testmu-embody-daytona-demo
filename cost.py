# cost.py: Daytona on-demand rates (daytona.io/pricing, daytona.com/pricing, 24 Dec 2026)
VCPU_H, MEM_H, DISK_H, FREE_DISK = 0.0504, 0.0162, 0.000108, 5

def per_hour(vcpu, gib, disk_gib):
    return vcpu * VCPU_H + gib * MEM_H + max(0, disk_gib - FREE_DISK) * DISK_H

for name, size in [("default", (1, 1, 3)), ("playwright-noble", (2, 4, 8))]:
    h = per_hour(*size)
    print(f"{name}: ${h:.4f}/h  ${h/60:.5f}/min")

run_s = 8.8                      # median of 5 runs, create call to last test
idle_s = 15 * 60                 # default auto-stop: 15 idle minutes
h = per_hour(2, 4, 8)
print(f"one run, deleted:   ${h * run_s / 3600:.6f}")
print(f"one run, left idle: ${h * (run_s + idle_s) / 3600:.5f}")
print(f"month, 4,400 runs deleted:   ${4400 * h * run_s / 3600:.2f}")
print(f"month, 4,400 runs left idle: ${4400 * h * (run_s + idle_s) / 3600:.2f}")

# Mac, Apple M4, 10 cores, 16 GiB: one core = 2 vCPUs, plus a macOS licence per core
mac_h = 10 * 2 * VCPU_H + 16 * MEM_H + 10 * 0.0082
print(f"Daytona Mac: ${mac_h:.4f}/h  one 24-hour period: ${mac_h * 24:.2f}")

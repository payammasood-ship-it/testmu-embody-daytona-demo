# cost_e2b.py: E2B per second vs TestMu Embody Linux per minute
# Rates: e2b.dev/pricing and testmuai.com/embody/, read 25 Dec 2026
VCPU_S, GIB_S = 0.000014, 0.0000045      # E2B, $ per second
EMBODY_MIN = 0.2 * 0.01                  # 0.2 credits a minute, 100 credits = $1

SIZES = {"base": (2, 0.5), "2 vCPU 4 GiB": (2, 4), "4 vCPU 8 GiB": (4, 8)}
rate = {n: c * VCPU_S + g * GIB_S for n, (c, g) in SIZES.items()}

for n, r in rate.items():
    print(f"E2B {n}: ${r * 3600:.4f}/h  ${r * 60:.6f}/min")
print(f"TestMu Embody Linux: ${EMBODY_MIN * 60:.2f}/h  ${EMBODY_MIN:.6f}/min")

for s in (9.1, 46):                      # two published TestMu AI Linux runs
    for n in ("base", "2 vCPU 4 GiB"):
        print(f"{s} s on E2B {n}: ${s * rate[n]:.6f}")
    print(f"{s} s on TestMu Embody Linux, if it counts as one minute: ${EMBODY_MIN:.6f}")

print(f"never killed, E2B base, 5 min default timeout: ${300 * rate['base']:.5f}")
print(f"never released, TestMu Embody Linux, 10 idle min: ${10 * EMBODY_MIN:.5f}")

for n in ("base", "2 vCPU 4 GiB"):
    print(f"month, 3000 runs of 46 s, E2B {n}: ${3000 * 46 * rate[n]:.2f}")
print(f"month, 3000 runs, TestMu Embody Linux at one minute each: ${3000 * EMBODY_MIN:.2f} = 600 credits")
print(f"Hobby $100 credit = {100 / rate['base'] / 3600:.0f} h on base, {100 / rate['2 vCPU 4 GiB'] / 3600:.0f} h on 2 vCPU 4 GiB")

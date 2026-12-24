"""Print what Daytona charges your organization for one Mac reservation period.

Read only: it asks for the Mac catalog and cannot reserve or buy anything.
"""
from daytona import Daytona

try:
    catalog = Daytona().v2.mac_models.catalog()
except Exception as e:
    raise SystemExit(f"no catalog for this key: {type(e).__name__}: {e}")

for region in catalog.regions:
    print(f"\n{region.id} (default model: {region.default_model})")
    for m in region.models:
        name = m.model.id
        p = m.price
        if p is None:
            print(f"  {name:<20} no price for this organization")
        else:
            print(f"  {name:<20} {p.period_cents / 100:.2f} {p.currency.upper()} "
                  f"for {p.period_seconds / 3600:g} hours, {m.available} free")

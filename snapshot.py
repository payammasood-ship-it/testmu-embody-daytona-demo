from daytona import Daytona
from daytona.v0 import CreateSnapshotParams, Resources

daytona = Daytona()  # reads DAYTONA_API_KEY
daytona.v0.snapshot.create(CreateSnapshotParams(
    name="playwright-noble",
    image="mcr.microsoft.com/playwright:v1.66.0-noble",
    resources=Resources(cpu=2, memory=4, disk=8),
), on_logs=print)

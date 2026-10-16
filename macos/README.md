# NextPlan macOS app

This directory contains the native macOS wrapper for the existing NextPlan web UI.
The app bundles the frontend files and continues to read the deployed Railway API:

`https://backend-production-7612.up.railway.app`

Build from the frontend repository root:

```bash
./macos/build.sh
```

The generated `.app` and `.dmg` are written to `../outputs/` by default.

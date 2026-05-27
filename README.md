# Amanda's Dash Tracker

A local-first web app for tracking DoorDash shifts, mileage, earnings, tips, orders, expenses, and photo-assisted OCR. The active version is optimized for Chrome on iOS and can also run from any modern desktop browser.

## Current Build

This build implements the Phase 1 foundation:

- Modern five-tab mobile web shell: Today, Shifts, Expenses, Dashboard, Settings.
- Local browser storage for shifts, expenses, and app settings.
- Start Shift and End Shift workflow with validation.
- Shift records can be opened and edited while active or after completion.
- Manual expense entry plus receipt/gas pump photo capture.
- Photo-assisted OCR parsing for odometers, receipts, and gas pump screens when browser text detection is available.
- Vendor/category/amount/gallons/price-per-gallon suggestions from OCR raw text.
- Dashboard calculations for earnings, hours, miles, orders, expenses, mileage deduction estimate, net estimate, and profitability score.
- Day-of-week performance breakdown.
- Sample week loader in Settings for previewing the UI with realistic data.
- PWA manifest and service worker for offline-friendly browser use.

## Requirements

- Chrome on iOS, Safari on iOS, or any modern desktop browser.
- A simple local web server for full PWA behavior.

## Open The App

From the `web` folder, run a local server:

```powershell
python -m http.server 5173
```

Then open:

```text
http://localhost:5173
```

You can also open `web/index.html` directly, but offline caching requires `http://` or `https://`.

Chrome on iOS opens the camera through the photo fields. Browser OCR is attempted when the browser exposes text detection; otherwise the photo is saved locally in the record and the fields remain editable for manual correction.

## MVP Guardrails

The app intentionally does not include GPS mileage, delivery zones, cash tips, peak pay, cloud image backup, or advanced tax logic. Mileage deductions are estimates only and the mileage rate is editable in Settings.

## Next Milestones

1. Add Google Sheets export or sync.
2. Add a stronger OCR engine if Chrome on iOS does not expose browser text detection.
3. Add receipt image retention controls and storage warnings.
4. Add reminder scheduling for long active shifts and weekly review.
5. Move storage to IndexedDB if receipt images are retained locally.

## Legacy Native App

The earlier SwiftUI scaffold remains in `DoorDashDriverTracker/` as reference, but the web app in `web/` is now the usable target.

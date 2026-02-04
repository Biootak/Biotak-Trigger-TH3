# Installation & Migration Guide
## Biotak Trigger TH3 - MT5 Version

---

## 📋 Table of Contents
1. [System Requirements](#system-requirements)
2. [Fresh Installation](#fresh-installation)
3. [Migration from MT4](#migration-from-mt4)
4. [Verification](#verification)
5. [Troubleshooting](#troubleshooting)
6. [Uninstallation](#uninstallation)

---

## 💻 System Requirements

### Minimum Requirements
- **Platform**: MetaTrader 5 (Build 3000+)
- **OS**: Windows 7/8/10/11, macOS, Linux (via Wine)
- **RAM**: 4 GB (8 GB recommended)
- **Disk**: 50 MB free space
- **Display**: 1024x768 (1920x1080 recommended)

### Recommended Requirements
- **Platform**: MetaTrader 5 (Latest Build)
- **OS**: Windows 10/11 64-bit
- **RAM**: 8 GB or more
- **Disk**: 100 MB free space (for data and logs)
- **Display**: 1920x1080 or higher
- **CPU**: Multi-core processor (for better performance)

---

## 🆕 Fresh Installation

### Step 1: Download Files

Clone or download the repository:
```bash
git clone https://github.com/Biootak/Biotak-Trigger-TH3.git
cd Biotak-Trigger-TH3
```

Or download ZIP and extract to a temporary folder.

### Step 2: Locate MT5 Data Folder

1. Open MetaTrader 5
2. Click **File → Open Data Folder**
3. This opens your MT5 data directory (e.g., `C:\Users\YourName\AppData\Roaming\MetaQuotes\Terminal\[ID]\`)

### Step 3: Copy Files

Copy files from the repository to MT5:

**From Repository:**
```
MT5/
├── Biotak Trigger TH3.mq5
└── Biotak/
    ├── BuildConfig.mqh
    ├── PropertiesAndInputs.mqh
    └── ... (all .mqh files)
```

**To MT5 Data Folder:**
```
MQL5/
├── Indicators/
│   └── Biotak Trigger TH3.mq5
└── Include/
    └── Biotak/
        ├── BuildConfig.mqh
        ├── PropertiesAndInputs.mqh
        └── ... (all .mqh files)
```

**Detailed Steps:**
1. Copy `MT5/Biotak Trigger TH3.mq5` → `[MT5_Data]/MQL5/Indicators/`
2. Copy entire `MT5/Biotak/` folder → `[MT5_Data]/MQL5/Include/Biotak/`

### Step 4: Compile

1. In MT5, press **F4** to open MetaEditor
2. Navigate to **Indicators** folder in Navigator
3. Double-click **Biotak Trigger TH3.mq5** to open
4. Press **F7** to compile
5. Check **Toolbox → Errors** tab at bottom
   - Should show: `0 error(s), 0 warning(s)`
   - If errors appear, see [Troubleshooting](#troubleshooting)

### Step 5: Attach to Chart

1. In MT5 terminal, press **Ctrl+N** to open Navigator
2. Expand **Indicators** section
3. Find **Biotak Trigger TH3**
4. Drag it to any chart
5. Input settings dialog appears - configure or click OK

### Step 6: Verify Installation

See [Verification](#verification) section below.

---

## 🔄 Migration from MT4

### Option A: Fresh Installation (Recommended)

If you don't have many custom settings:

1. Note your current MT4 settings (or save a template)
2. Follow [Fresh Installation](#fresh-installation) steps above
3. Apply the same settings in MT5 version
4. Compare output with MT4 (should be identical)

### Option B: Side-by-Side Comparison

Keep both MT4 and MT5 versions running:

1. Install MT5 version (see Fresh Installation)
2. Keep MT4 version running
3. Open same symbol/timeframe in both
4. Apply same settings to both
5. Verify output matches (should be identical)

### Settings Migration

**All 222 input parameters are identical between MT4 and MT5.**

**To save/load settings:**

MT4:
1. Right-click indicator in chart
2. **Indicator List → Properties**
3. Click **Save** button (save as template)

MT5:
1. Right-click indicator in chart
2. **Indicators List → Properties**
3. Click **Load** (if template is compatible)
4. Or manually enter settings

**Tip:** Take a screenshot of MT4 settings for easy reference.

### Key Differences

| Feature | MT4 | MT5 | Impact |
|---------|-----|-----|--------|
| File Extension | .mq4 | .mq5 | None - just different platforms |
| Variables | Digits, Point | _Digits, _Point | None - handled internally |
| Object API | ObjectCreate() | ObjectCreate() | None - compatible signatures |
| Performance | Good | Better | Slightly faster on MT5 |
| Timeframes | Standard | More options | More flexibility in MT5 |

**Important:** Calculations, formulas, and output are **100% identical**.

---

## ✅ Verification

After installation, verify everything works:

### 1. Visual Verification

- [ ] Indicator loads without errors
- [ ] TH levels display on chart (horizontal lines)
- [ ] Labels show at correct positions
- [ ] Colors match your configuration
- [ ] Lines extend across the visible chart
- [ ] No overlapping or missing levels

### 2. Functional Verification

Test each hotkey:

| Key | Expected Result | Status |
|-----|----------------|--------|
| **F** | Hide/Show all levels | [ ] |
| **G** | Lock/Unlock timeframe | [ ] |
| **C** | Set custom price (dialog appears) | [ ] |
| **T** | Toggle trigger levels | [ ] |
| **E** | Cycle through step modes (TH→SS/LS→M→TP→COMBO→FACTOR) | [ ] |
| **R** | Reset to default settings | [ ] |
| **V** | Toggle TH3 Tool | [ ] |

### 3. Performance Verification

Check Experts tab for:
```
🚀 Biotak Trigger TH3 - Version 5.00 (MT5)
Build Mode: PRODUCTION
✅ PRODUCTION BUILD - Optimized for performance
```

**No errors should appear.**

### 4. Calculation Verification

Compare with MT4 (if available):
- Same symbol (e.g., EURUSD)
- Same timeframe (e.g., H1)
- Same base price
- TH levels should match exactly

### 5. Alert Verification (if enabled)

If alerts are enabled:
- [ ] Price approaching level triggers alert
- [ ] Sound plays (if enabled)
- [ ] Notification appears (if enabled)
- [ ] Email sent (if enabled)

---

## 🔧 Troubleshooting

### Problem: Compilation Errors

**Error: 'BuildConfig.mqh' file not found**
- **Solution**: Ensure `MT5/Biotak/` folder is copied to `[MT5_Data]/MQL5/Include/Biotak/`
- Verify folder structure is correct

**Error: Identifier expected**
- **Solution**: Make sure you copied ALL .mqh files from `MT5/Biotak/`
- Missing files will cause compilation errors

**Error: Array out of range**
- **Solution**: This shouldn't happen. If it does, report as bug.

### Problem: Indicator Not Appearing

**Indicator loads but nothing displays**
- Check if hidden (press **F** to toggle visibility)
- Verify input setting `inpShowLines = true`
- Check if price is within visible range
- Try different timeframe/symbol

**Indicator in Navigator but can't attach**
- Compile again (F7 in MetaEditor)
- Restart MT5
- Check for errors in Experts tab

### Problem: Wrong Calculations

**TH levels don't match expected values**
- Verify input parameters (especially Base Price)
- Check calculation basis (TH vs ATR)
- Ensure Base Price updates are enabled
- Compare with MT4 version (if available)

**Levels appear random or chaotic**
- Check input `inpCustomTHStartPrice`
- Verify `inpCalculationBasis` setting
- Reset to defaults (press **R**)

### Problem: Performance Issues

**Indicator slow or laggy**
- Check OnCalculate time in Experts tab
- If > 100ms, reduce number of levels:
  - Decrease `inpMaxTHLevelsAbove`
  - Decrease `inpMaxTHLevelsBelow`
- Try Production build (not Debug)

**Too many objects on chart**
- Reduce max levels settings
- Clear old objects manually
- Restart MT5

### Problem: Hotkeys Not Working

**Pressing keys does nothing**
- Ensure chart has focus (click on chart)
- Check if keys are mapped correctly in inputs
- Try default keys (F, G, C, T, E, R)
- Restart MT5

### Common Error Messages

| Error | Meaning | Solution |
|-------|---------|----------|
| `Invalid price` | Base price is 0 or negative | Check base price calculation |
| `Array out of range` | Index error (bug) | Report to developer |
| `Division by zero` | Invalid calculation inputs | Reset to defaults |
| `Too many objects` | Object limit reached | Reduce max levels |

---

## 🗑️ Uninstallation

### Complete Removal

1. **Remove from charts:**
   - Right-click indicator in chart
   - **Indicators List → Delete**

2. **Delete compiled file:**
   - Navigate to `[MT5_Data]/MQL5/Indicators/`
   - Delete `Biotak Trigger TH3.ex5`
   - Delete `Biotak Trigger TH3.mq5`

3. **Delete source files:**
   - Navigate to `[MT5_Data]/MQL5/Include/`
   - Delete entire `Biotak/` folder

4. **Clean up objects (optional):**
   - On any chart: Right-click → **Objects → Delete All**
   - Confirm deletion

5. **Restart MT5**

### Keeping Settings

If you want to reinstall later:
- Save indicator settings as template before uninstalling
- Templates are stored separately and won't be deleted

---

## 📞 Support

### Getting Help

1. **Check Documentation:**
   - `README_MT5.md` - Overview
   - `DOCUMENTATION_FA_MT5.md` - Detailed architecture (Persian)
   - This file - Installation guide

2. **Enable Debug Mode:**
   - Edit `MT5/Biotak/BuildConfig.mqh`
   - Uncomment `#define DEBUG_BUILD`
   - Recompile (F7)
   - Check Experts tab for detailed logs

3. **Contact Developer:**
   - Telegram: @biotak
   - Include:
     - MT5 build number
     - Error messages from Experts tab
     - Steps to reproduce issue
     - Screenshot if visual problem

---

## ✨ Tips for Best Experience

### General Tips
- Use **Production build** for live trading (faster, smaller)
- Use **Debug build** only for troubleshooting
- Save your settings as template for easy restore
- Keep MT5 updated to latest build

### Performance Tips
- Limit max levels (500 above/below is usually enough)
- Use TH basis (faster than ATR basis)
- Close unused charts to free resources
- Restart MT5 periodically (clears memory)

### Visual Tips
- Adjust font size for your screen (8-12 recommended)
- Use contrasting colors for easy visibility
- Hide levels you don't use (T key for triggers)
- Use hotkeys for quick adjustments

---

**Document Version:** 1.0  
**Last Updated:** 2026-02-04  
**Platform:** MetaTrader 5  
**Indicator Version:** 5.00

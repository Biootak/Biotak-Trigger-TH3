# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

**Biotak Trigger TH3** is a MetaTrader 4 (MT4) custom indicator written in MQL4 that draws trading levels based on Professor Saeed Khakestar's formula. The indicator calculates and displays TH (Technical Harmonic) levels, structure lines, and provides multiple calculation modes for forex trading analysis.

**Version:** 3.01  
**Language:** MQL4 (MetaQuotes Language 4)  
**Platform:** MetaTrader 4 Terminal  
**License:** © Formula by Professor Saeed Khakestar, Indicator by Biotak (@biotak)

## Build & Compilation

### Compiling the Indicator

MT4 indicators are compiled using the MetaEditor integrated with MetaTrader 4:

```powershell
# Open MetaEditor (typically located in MT4 installation directory)
& "C:\Program Files\MetaTrader 4\metaeditor.exe" "Biotak Trigger TH3.mq4"

# Or compile via command line if MetaEditor supports it
# Note: Standard MT4 MetaEditor doesn't have CLI compilation
# Manual compilation through MetaEditor GUI is required
```

**Manual Compilation Steps:**
1. Open MetaTrader 4
2. Press F4 or click Tools → MetaQuotes Language Editor
3. Open `Biotak Trigger TH3.mq4`
4. Press F7 or click Compile button
5. Check for errors in the Toolbox window
6. Compiled file (`Biotak Trigger TH3.ex4`) will be created in the same directory

### Installation

After compilation, the indicator can be installed by:
1. Copying `Biotak Trigger TH3.ex4` to `MT4_DATA_FOLDER\MQL4\Indicators\`
2. Restarting MT4 or refreshing the Navigator (right-click → Refresh)
3. Dragging the indicator from Navigator onto a chart

## Architecture & Code Structure

### Main Entry Point

- **`Biotak Trigger TH3.mq4`** - Main indicator file that implements MT4's standard indicator lifecycle:
  - `OnInit()` - Initialization handler
  - `OnDeinit()` - Cleanup handler
  - `OnCalculate()` - Main calculation loop (runs on each tick/bar)
  - `OnChartEvent()` - User interaction handler (keyboard, mouse events)

### Modular Architecture

The codebase follows a modular architecture with functionality separated into specialized `.mqh` include files located in the `Biotak/` directory:

#### Core Configuration & State
- **`PropertiesAndInputs.mqh`** - All user-configurable input parameters organized into logical groups:
  - General settings (object prefix, hide/show hotkey)
  - Display options (levels, labels, timeframes)
  - Visual settings (fonts, colors, line styles)
  - TH calculation modes (TH, SS/LS, M, E/TP)
  - Historical data configuration
  - Alert settings
  - Advanced positioning controls

- **`ConstantsAndEnums.mqh`** - Defines:
  - Performance limits (`MAX_SAFE_LEVELS`, `MAX_SAFE_OBJECTS`, `CRITICAL_OBJECT_LIMIT`)
  - CPU monitoring thresholds (`CPU_WARNING_MS`, `CPU_CRITICAL_MS`)
  - Fractal timeframe arrays and percentages
  - Enumerations for calculation modes (`ENUM_STEP_CALCULATION_MODE`, `ENUM_TH_START_POINT_TYPE`, etc.)

- **`GlobalVariables.mqh`** - Global state management:
  - Historical high/low tracking
  - Custom price selection state
  - Alert tracking to prevent spam
  - Cache structures (`CacheEntry`, `TimeframeTH`, `LabelPosition`)

#### Calculation Engine
- **`THCalculations.mqh`** - Core TH calculation functions:
  - `CalculateTH()` - Main TH calculation with caching
  - `CalculateTHPoints()` - Convert TH to point units
  - `CalculateEStep()` - E-step mode (0.75 × TH)
  - `CalculateTPStep()` - TP-step mode (3 × E)
  - `CalculateControlValue()` - Control value for M-step ((SS + LS) / 2)
  - `CalculateMDistance()` - M distance (3 × Control)
  - `CalculateFractalValues()` - Calculate Structure/Pattern/Trigger values

- **`TimeframeFunctions.mqh`** - Timeframe utilities and fractal timeframe mapping

- **`FractalTimeframes.mqh`** - Fractal-based TH calculations for different timeframes

- **`StandardTimeframes.mqh`** - Standard timeframe (D1, W1, MN1) TH calculations

#### Event Handling & Logic
- **`EventHandlers.mqh`** - Central event processing hub (~758 lines):
  - `OnInitHandler()` - Validates parameters, initializes state, loads persistent settings
  - `OnDeinitHandler()` - Cleanup objects and global variables
  - `OnCalculateHandler()` - Main calculation loop with performance monitoring
  - `OnChartEventHandler()` - Handles keyboard shortcuts and custom price selection:
    - **F key** - Toggle indicator visibility
    - **C key** - Enter custom price mode (drag horizontal line to set TH start point)
    - **ESC key** - Cancel custom price mode
  - `RedrawAllObjects()` - Orchestrates redrawing of all chart elements with throttling
  - `DrawLevelsBasedOnMode()` - Routes level drawing to appropriate mode handler
  - `GetAdaptiveLevelCounts()` - Auto-adjusts level count (10 for custom price, 1000 for historical)

#### Drawing & Visual Elements
- **`ObjectFunctions.mqh`** - Low-level chart object creation and management
- **`ExtendedDrawingFunctions.mqh`** - High-level drawing logic:
  - `DrawTHLevels()` - Traditional TH mode
  - `DrawSSLSLevels()` - SS/LS alternating mode (Short Step = 1.5×TH, Long Step = 2.0×TH)
  - `DrawMLevels()` - M-step C-based mode (draws C, C, C, M pattern)
  - `DrawMEqualLevels()` - M-step equal spacing mode
  - `DrawTHLevelsWithStep()` - Generic step-based drawing (used for E and TP modes)
  - Structure level drawing (5 structure levels with different colors)

- **`LabelFunctions.mqh`** - Chart label creation and positioning
- **`DynamicColorFunctions.mqh`** - Color management utilities
- **`HistoricalDataFunctions.mqh`** - Historical high/low calculation

#### Alerts & Utilities
- **`AlertFunctions.mqh`** - Price level alert logic (sound, push, email)
- **`AlertManager.mqh`** - Alert state management
- **`UtilityFunctions.mqh`** - Shared utilities:
  - Point/pip calculations
  - Array operations
  - Midpoint price calculation
  - Global variable management

### Calculation Modes

The indicator supports 4 distinct step calculation modes (`inpStepCalculationMode`):

1. **TH_STEP** (Traditional) - Standard TH levels based on fractal percentages
2. **SS_LS_STEP** - Alternating Short Step (1.5×Structure) and Long Step (2.0×Structure)
3. **M_STEP** - Control/Major levels with two sub-modes:
   - `MSTEP_BASIS_C_BASED` - Draws C ladder with every 3rd as M (C, C, C, M, C, C, C, M...)
   - `MSTEP_BASIS_M_EQUAL` - Equal M spacing at M distance intervals
4. **E_STEP** - E levels (0.75×TH) or TP levels (3×E = 2.25×TH) via `inpUseTPForEStep` toggle

### Performance & Safety

The codebase includes extensive performance monitoring:
- **Object count warnings** at 5,000 objects (MAX_SAFE_OBJECTS)
- **Critical alerts** at 50,000 objects (approaching MT4's ~64K limit)
- **CPU time monitoring** with warnings at 100ms, critical at 500ms
- **Adaptive level limiting** - automatically adjusts between 10 (custom price) and 1000 (historical) levels
- **Throttled redraws** - updates only on new bar formation (not every tick) unless custom price is active
- **Static caching** in calculation functions to reduce redundant computations

### State Persistence

Uses MT4 global variables with `GlobalVariableTemp()` for persistent storage (30 days):
- **Indicator visibility state**: `Biotak_isHidden_{ChartID}` - Persists hide/show toggle (F key)
- **Custom price setting**: `Biotak_CustomPrice_{Symbol}` - Persists custom TH start price (C key)

These persist across:
- ✅ Terminal restarts (MT4 close/open)
- ✅ Timeframe changes
- ✅ Indicator reloads
- ✅ Chart changes

Cleanup occurs on:
- ❌ Indicator removal (REASON_REMOVE)
- ❌ ESC key (custom price only)
- ❌ After 30 days of inactivity (auto-expiration)

### Recent Changes (v3.01)

**Persistent Storage Enhancement:**
- Switched from temporary GlobalVariables to `GlobalVariableTemp()` for 30-day persistence
- Custom price and visibility state now survive terminal restarts
- Added error checking for all GlobalVariableTemp() calls
- Removed unused file-based storage code (PersistentStorage.mqh)

**Code Cleanup:**
- Removed unused `DeleteCustomPriceGlobalVariables()` function
- Improved error handling and logging
- Updated version to 3.01 across all files

## Development Workflow

### Making Changes

1. **Edit MQL4 files** - Modify `.mq4` or `.mqh` files using any text editor or MetaEditor
2. **Compile** - Use MetaEditor (F7) to compile and check for syntax errors
3. **Test in MT4** - Attach indicator to a chart and verify behavior
4. **Check performance** - Monitor Experts tab for performance warnings
5. **Version control** - Commit changes with descriptive messages

### Adding New Calculation Modes

To add a new step calculation mode:
1. Add enum value to `ENUM_STEP_CALCULATION_MODE` in `ConstantsAndEnums.mqh`
2. Implement calculation function in `THCalculations.mqh`
3. Create drawing function in `ExtendedDrawingFunctions.mqh`
4. Add case to `DrawLevelsBasedOnMode()` switch in `EventHandlers.mqh`
5. Update input parameters in `PropertiesAndInputs.mqh` if needed

### Debugging

MT4's built-in debugging is limited. Primary debugging approach:
- Use `Print()` statements (output appears in Experts tab)
- Check compilation errors in MetaEditor Toolbox
- Monitor object counts and CPU warnings in Experts log
- Test across multiple timeframes (M1, H1, D1, etc.)

## Common Issues

### Indicator Not Appearing
- Check if hidden via F key (press F again to show)
- Verify `inpShowTHLevels` is enabled in inputs
- Check Experts tab for initialization errors

### Performance Degradation
- Reduce `inpMaxTHLevelsAbove` and `inpMaxTHLevelsBelow` (default 1000 may be too high)
- Switch from Historical mode to Custom Price mode (uses only 10 levels)
- Disable unused features (standard timeframes, structure lines, labels)
- Check for object count warnings in Experts tab

### Custom Price Not Working
- Ensure you pressed C key to activate mode
- Drag the horizontal line (appears at current price)
- Double-click line to confirm selection
- Press ESC to cancel and return to input parameter mode
- Line persists across timeframe changes (drag to adjust anytime)

### Merge Conflict Errors
The codebase has active merge conflicts that must be resolved before compilation:
```
<<<<<<< HEAD
[version A code]
=======
[version B code]
>>>>>>> [commit hash]
```
Choose the correct version and remove conflict markers.

## Testing

No automated test framework exists. Testing is manual:
1. Load indicator on chart
2. Test each calculation mode (TH, SS/LS, M, E, TP)
3. Verify level drawing at different price ranges
4. Test custom price selection (C key workflow)
5. Verify hide/show toggle (F key)
6. Test across multiple symbols (forex pairs with different digit counts)
7. Monitor performance warnings in Experts tab

## File Encoding & Compatibility

MQL4 files should be:
- UTF-8 encoded (supports Unicode characters including Persian comments)
- Windows-style line endings (CRLF) for MT4 compatibility
- Avoid special characters in file paths

## Additional Notes

- The indicator includes Persian (Farsi) comments throughout the code
- Main formula credit: Professor Saeed Khakestar
- Implementation: Biotak (@biotak)
- The `.ex4` compiled file is platform-specific (MT4 Windows build)
- Source code (`.mq4`/`.mqh`) is portable across MT4 installations

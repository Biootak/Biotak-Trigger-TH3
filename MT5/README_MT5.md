# Biotak Trigger TH3 - MetaTrader 5 Version

**MetaTrader 5 Custom Indicator** implementing Professor Saeed Khakestar's TH (Time Harmonic) levels formula.

## Version
**5.00** - Complete MT5 Port with Modular Architecture

## Features
- ✅ **Complete MT5 Port** - All MT4 functionality ported to MT5
- ✅ **Modular Architecture** - Clean separation of concerns
- ✅ **TH Level Display** with multiple step modes (TH, SS/LS, M, TP, Combo, Factor)
- ✅ **Fractal Timeframes** (M1, M4, M16, H1+M4, H4+M16, etc.)
- ✅ **30-minute Base Price Updates** - Automatic price management
- ✅ **Custom Price Selection** - Manual price override
- ✅ **Performance Monitoring** - Real-time performance tracking
- ✅ **Alert System** - Price level alerts
- ✅ **Security Enhanced** - Multiple security audits passed
- ✅ **Memory Safe** - No memory leaks
- ✅ **Production Ready** - Optimized for live trading

---

## 🆕 What's New in MT5 Version

### Platform Improvements
- **Native MT5 API** - Uses MT5-specific functions where beneficial
- **Better Performance** - MT5's optimized engine for calculations
- **Enhanced Objects** - MT5's improved object management
- **More Timeframes** - Support for all MT5 timeframes
- **Better Precision** - MT5's improved floating-point handling

### Code Quality
- **Modern Architecture** - Follows MT5 best practices
- **Cleaner Code** - Removed MT4-specific workarounds
- **Better Logging** - Enhanced debug and error reporting
- **Improved Testing** - MT5-compatible test suite

---

## 🔧 Build Configuration (Debug/Production)

### Quick Start

| Mode | Action |
|------|--------|
| **Production** 🚀 | Default - no changes needed |
| **Debug** 🔧 | Uncomment `#define DEBUG_BUILD` in `MT5/Biotak/BuildConfig.mqh` |

### How to Switch Modes

Edit `MT5/Biotak/BuildConfig.mqh`:

```mql5
// ══════════════════════════════════════════════════════════════════
// 🔧 UNCOMMENT FOR DEBUG BUILD | برای حالت توسعه آنکامنت کنید
// ══════════════════════════════════════════════════════════════════
//#define DEBUG_BUILD    // ← Uncomment this line for Debug mode
```

### What's Different?

| Feature | Production 🚀 | Debug 🔧 |
|---------|--------------|----------|
| Debug logs | ❌ Removed at compile | ✅ Active |
| Performance tracking | ❌ Removed | ✅ Active |
| Assertions | ❌ Removed | ✅ Active |
| Binary size | Smaller | Larger |
| Speed | Faster | Normal |

### How to Know Which Mode?

Check the Experts tab when indicator loads:

```
// Production:
🚀 Biotak Trigger TH3 - Version 5.00 (MT5)
Build Mode: PRODUCTION
✅ PRODUCTION BUILD - Optimized for performance

// Debug:
🔧 Biotak Trigger TH3 - Version 5.00 (MT5)
Build Mode: DEBUG
⚠️ DEBUG BUILD - Not for production use!
```

---

## 📦 Installation

### Method 1: MetaEditor (Recommended)

1. Open MetaEditor in MT5 (F4 from MetaTerminal)
2. Copy all files from `MT5/` folder:
   ```
   MT5/
   ├── Biotak Trigger TH3.mq5      → MT5_Data/MQL5/Indicators/
   └── Biotak/                      → MT5_Data/MQL5/Include/Biotak/
       ├── BuildConfig.mqh
       ├── PropertiesAndInputs.mqh
       ├── ConstantsAndEnums.mqh
       └── ... (all other .mqh files)
   ```
3. Open `Biotak Trigger TH3.mq5` in MetaEditor
4. Compile (F7) - should compile without errors
5. Attach to chart from Navigator window

### Method 2: Manual File Copy

1. Locate your MT5 Data Folder:
   - In MT5: File → Open Data Folder
2. Copy files:
   - `Biotak Trigger TH3.mq5` → `MQL5/Indicators/`
   - `Biotak/` folder → `MQL5/Include/Biotak/`
3. Compile in MetaEditor (F7)
4. Restart MT5 or refresh Navigator

### Verification

After installation:
1. Open Navigator in MT5 (Ctrl+N)
2. Expand "Indicators" section
3. Look for "Biotak Trigger TH3"
4. Drag to any chart to attach

---

## 📁 File Structure

```
MT5/
├── Biotak Trigger TH3.mq5          # Main indicator file (MT5)
└── Biotak/
    ├── BuildConfig.mqh             # 🆕 Build configuration (Debug/Production)
    ├── PropertiesAndInputs.mqh     # Input parameters (all 222 inputs)
    ├── ConstantsAndEnums.mqh       # Constants and enums
    ├── GlobalVariables.mqh         # Global state
    │
    ├── Core Calculations/
    │   ├── THCalculations.mqh      # TH calculation logic
    │   ├── ATRCalculations.mqh     # ATR calculations
    │   ├── BasePriceManager.mqh    # 30-min base price updates
    │   ├── TimeframeFunctions.mqh  # Timeframe utilities
    │   ├── FractalTimeframes.mqh   # Fractal timeframe system
    │   └── StandardTimeframes.mqh  # Standard timeframes
    │
    ├── UI & Visualization/
    │   ├── ObjectFunctions.mqh     # Chart object creation
    │   ├── LabelFunctions.mqh      # Label management
    │   ├── ExtendedDrawingFunctions.mqh  # Advanced drawing
    │   ├── ZoneRenderer.mqh        # Zone rendering
    │   ├── ZoneFactory.mqh         # Zone factory
    │   └── DrawingPipeline.mqh     # Drawing orchestration
    │
    ├── Event Handlers/
    │   ├── EventHandlers.mqh       # Event processing
    │   └── AlertFunctions.mqh      # Alert system
    │
    ├── Advanced Features/
    │   ├── TH3Tool.mqh             # TH3 tool with AB=CD
    │   ├── FrequencyLearning.mqh   # ML frequency selection
    │   ├── UnifiedZoneSystem.mqh   # Unified zones
    │   ├── ZoneCalculator.mqh      # Zone calculations
    │   └── ZoneValidator.mqh       # Zone validation
    │
    ├── Utilities/
    │   ├── UtilityFunctions.mqh    # General utilities
    │   ├── FloatingPointHelper.mqh # FP precision helpers
    │   ├── ValidationUtilities.mqh # Validation functions
    │   ├── HistoricalDataFunctions.mqh  # Historical data
    │   ├── BasePriceHistoryManager.mqh  # Price history
    │   ├── MarketHoursDetector.mqh # Market session detection
    │   ├── DynamicTradingDayDetector.mqh  # Trading day logic
    │   ├── MemoryManager.mqh       # Memory tracking
    │   ├── EnhancedLogging.mqh     # Logging system
    │   ├── ErrorCodes.mqh          # Error management
    │   ├── LogLevels.mqh           # Log level definitions
    │   └── ProjectConstants.mqh    # Project constants
    │
    ├── Security & Performance/
    │   ├── InputValidator.mqh      # Input validation
    │   ├── InputValidationEnhanced.mqh  # Enhanced validation
    │   ├── ObjectCountManager.mqh  # Object tracking
    │   └── PerformanceOptimizations.mqh  # Performance tuning
    │
    └── Tests/
        ├── SecurityAuditTests.mqh  # Security tests
        ├── AuditFixesTests.mqh     # Audit validation
        └── TestPowerBaseHierarchy.mqh  # Unit tests
```

---

## ⌨️ Hotkeys

| Key | Action |
|-----|--------|
| F | Hide/Show indicator |
| G | Lock/Unlock timeframe |
| C | Set custom price |
| T | Toggle trigger levels |
| E | Cycle step modes |
| R | Reset to defaults |
| V | Toggle TH3 Tool |
| Q | Quick reset |

---

## 🔄 Migration from MT4 to MT5

### For Users

The MT5 version is **100% compatible** with MT4 settings:
- ✅ Same inputs (all 222 parameters)
- ✅ Same calculations (identical formulas)
- ✅ Same visual output (identical drawing)
- ✅ Same hotkeys (same keyboard shortcuts)

**To migrate:**
1. Note your MT4 settings (or save a template)
2. Install MT5 version (see Installation above)
3. Apply the same settings to MT5 indicator
4. Verify output matches MT4 (it will!)

### For Developers

Key MT5 code differences:
- `Digits` → `_Digits` (built-in variable)
- `Point` → `_Point` (built-in variable)
- `Symbol()` → `_Symbol` (built-in variable)
- `Bid/Ask` → `SymbolInfoTick()` (use tick structure)
- `#property strict` → removed (not needed in MT5)

All business logic, formulas, and algorithms remain **100% identical**.

---

## 🏗️ Architecture Principles

### 1. Modular Design (Single Responsibility)
Each module has ONE clear purpose:
- **THCalculations.mqh** - Only TH calculations
- **ObjectFunctions.mqh** - Only object creation
- **EventHandlers.mqh** - Only event processing

### 2. Separation of Concerns
Three distinct layers:
```
UI Layer (Drawing/Objects/Labels)
    ↓
Business Logic Layer (TH/ATR Calculations)
    ↓
Data Layer (Price/History Management)
```

### 3. Dependency Injection
Functions receive dependencies explicitly:
```mql5
// ✅ Good: Dependencies as parameters
double CalculateTH(const double price, const int digits, const double percentage)

// ❌ Bad: Hidden global dependency
double CalculateTH() { return g_price * g_percentage / 100; }
```

### 4. Immutable Data Flow
Data flows ONE WAY (no circular dependencies):
```
Configuration → Calculation → Rendering
```

### 5. Error Handling Strategy
```
L0: Success → Full functionality
L1: Partial data → Show available levels
L2: Calculation error → Use cached values
L3: Critical failure → Safe shutdown
```

---

## 🛡️ Security Features

### Input Validation
- ✅ All 222 inputs validated on init
- ✅ Range checks (min/max bounds)
- ✅ Type validation
- ✅ Dependency validation (related inputs)

### Memory Safety
- ✅ No memory leaks (RAII pattern)
- ✅ Proper resource cleanup
- ✅ Safe array access (bounds checking)
- ✅ Object count monitoring

### Calculation Safety
- ✅ Division by zero protection
- ✅ Integer overflow prevention
- ✅ Floating-point precision handling
- ✅ NaN/Infinity detection

### Security Audit Results
- ✅ **5/5 tests passed** (SecurityAuditTests.mqh)
- ✅ **Memory leak prevention** - Verified
- ✅ **Race condition prevention** - Verified
- ✅ **Buffer overflow prevention** - Verified
- ✅ **Integer overflow protection** - Verified

---

## ⚡ Performance Optimization

### Caching Strategy
```
Memory Cache (static vars) < 1ms 
→ Global Variables < 10ms 
→ Recalculation < 100ms
```

### Calculation Optimization
- TH calculations cached (same price = cache hit)
- ATR weighted calculation (batch processing)
- Timeframe TH cached (per timeframe)
- Factor step cached (invalidated on change)

### Drawing Optimization
- Batch object updates (reduce redraws)
- Object count monitoring (max 50K objects)
- Periodic cleanup (every 5 minutes)
- Throttled redraws (10 seconds minimum)

### Performance Thresholds
- ✅ OnCalculate < 100ms (Warning at 100ms)
- ✅ OnCalculate < 500ms (Critical at 500ms)
- ✅ Objects < 5000 (Warning)
- ✅ Objects < 50000 (Critical)

---

## 🧪 Testing

### Test Categories

1. **Unit Tests** (TestPowerBaseHierarchy.mqh)
   - Power base hierarchy validation
   - Edge case testing
   - Formula verification

2. **Security Tests** (SecurityAuditTests.mqh)
   - Memory leak detection
   - Race condition prevention
   - Buffer overflow protection
   - Integer overflow prevention

3. **Integration Tests** (AuditFixesTests.mqh)
   - Multi-module interaction
   - End-to-end workflows
   - Security audit validation

### Running Tests

Debug mode must be enabled:
```mql5
// In MT5/Biotak/BuildConfig.mqh
#define DEBUG_BUILD
```

Tests run automatically on indicator initialization in debug mode.

---

## 📚 Documentation

### Available Documentation
- **README_MT5.md** (this file) - MT5 version overview
- **DOCUMENTATION_FA.md** - Persian documentation (original)
- **TH_Formula_Analysis.md** - TH formula deep dive
- **Code Comments** - Inline documentation in all modules

### Learning Path
1. Start with this README for overview
2. Read DOCUMENTATION_FA.md for detailed architecture
3. Review TH_Formula_Analysis.md for formula details
4. Explore code comments for implementation details

---

## 🤝 Contributing

### Development Guidelines
1. **Follow existing architecture** - Maintain modularity
2. **Single responsibility** - One purpose per module
3. **Explicit dependencies** - No hidden global state
4. **Write tests** - Especially for calculations
5. **Document changes** - Update relevant docs

### Code Quality Standards
- Functions: Max 50 lines
- Parameters: Max 5 per function
- Naming: Clear, descriptive names
- Comments: Explain WHY, not WHAT

---

## 📝 License

© Formula by Professor Saeed Khakestar, Indicator by Biotak.

---

## 🔗 Links

- **Telegram**: @biotak
- **Repository**: Check git remote
- **MT4 Version**: See root directory

---

## ✅ Verification Checklist

After installation, verify:
- [ ] Indicator compiles without errors
- [ ] Indicator loads on chart
- [ ] TH levels display correctly
- [ ] Hotkeys work (F, G, C, T, E, R)
- [ ] Mode switching works (E key)
- [ ] Alerts trigger (if enabled)
- [ ] Performance is good (< 100ms OnCalculate)
- [ ] No errors in Experts tab

---

**Version:** 5.00  
**Platform:** MetaTrader 5  
**Status:** Production Ready ✅  
**Last Updated:** 2026-02-04

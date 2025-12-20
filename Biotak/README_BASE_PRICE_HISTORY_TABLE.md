# Base Price History Table

## Overview

MT4 version now generates formatted history tables matching the Java/MotiveWave implementation. The system automatically rebuilds complete history from the start of the trading day using M1 (1-minute) candle data.

## Features

### 1. Console Table Output
When the indicator is loaded or reloaded, it prints a formatted table to the MT4 Experts log:

```
╔═══════════════════════════════════════════════════════════════════════════════╗
║  BASE PRICE HISTORY TODAY - 23 entries                                        ║
╠═══════════════════════════════════════════════════════════════════════════════╣
║  Time  │ 30-Min Price    │ Ref Price (Used)      │ Status/Δ%           │ M1 Old     │ M1 New     ║
╠═══════════════════════════════════════════════════════════════════════════════╣
║  00:00 │ 4071.37012      │ 4071.37012 (INITIAL)  │ -                   │ 0.84684    │ -          ║
║  00:30 │ 4076.81006      │ 4076.81006 (+5.43994) │ ⏸️ SKIP Δ=0.135%    │ 0.84684    │ 0.84798    ║
║  06:00 │ 4088.81494      │ 4088.81494 (+13.44)   │ ✅ OK Δ=0.429%      │ 0.84684    │ 0.85047    ║
║  10:30 │ 4113.46484      │ 4113.46484 (+24.64)   │ ✅ OK Δ=0.603%      │ 0.85047    │ 0.85560    ║
╚═══════════════════════════════════════════════════════════════════════════════╝
```

### 2. File Output
History is automatically saved to a log file in the MT4 `Files` directory:

**Filename format:** `base_price_history_log_SYMBOL_YYYY_DDD.txt`

Examples:
- `base_price_history_log_EURUSD_2025_323.txt`
- `base_price_history_log_GBPUSD_2025_323.txt`
- `base_price_history_log_XAUUSD_2025_323.txt`

**File location:** `<MT4 Data Folder>/MQL4/Files/`

**Multi-Chart Support:** Each symbol maintains its own independent history file, allowing the indicator to run on multiple charts simultaneously without conflicts.

### 3. Automatic Updates
The history table is saved to file:
- On indicator initialization (chart reopened)
- After every base price update (✅ OK)
- After every base price skip (⏸️ SKIP)

## File Contents

The log file contains:
1. **Header** - Date and day of year
2. **Table** - All 30-minute updates for the day
3. **Summary** - Current base price, M1 power, last processed block

Example:
```
╔═══════════════════════════════════════════════════════════════════════════════╗
║  BASE PRICE HISTORY - 2025.11.19 (Day 323 of 2025)                           ║
╠═══════════════════════════════════════════════════════════════════════════════╣
║  Time  │ 30-Min Price    │ Ref Price (Used)      │ Status/Δ%           │ M1 Old     │ M1 New     ║
╠═══════════════════════════════════════════════════════════════════════════════╣
[... table rows ...]
╚═══════════════════════════════════════════════════════════════════════════════╝

Current Base Price: 4113.46484
Current M1 Power: 0.85560
Last Processed Block: 2025.11.19 10:30
```

## Comparison with Java

The MT4 table format matches the Java implementation:

**Java Log:**
```
[INFO] BiotakTrigger.drawFigures() - BASE PRICE HISTORY TODAY (23 entries):
│  Time  │ 30-Min Price    │ Ref Price (Used)      │ Status/D%           │ Ref M1     │ M1 Old     │ M1 New     │
│  00:00 │      4071.37012 │ 4071.37012 (INITIAL)  │ -                     │          - │    0.84684 │          - │
```

**MT4 Log:**
```
║  Time  │ 30-Min Price    │ Ref Price (Used)      │ Status/Δ%           │ M1 Old     │ M1 New     ║
║  00:00 │ 4071.37012      │ 4071.37012 (INITIAL)  │ -                   │ 0.84684    │ -          ║
```

## Functions

### PrintBasePriceHistory()
Prints formatted table to MT4 Experts log.

### SaveBasePriceHistoryToFile()
Saves formatted table to text file in MT4 Files directory.

## Usage

The history table is automatically generated. No manual action required.

To view the log file:
1. Open MT4
2. File → Open Data Folder
3. Navigate to `MQL4/Files/`
4. Open `base_price_history_log_YYYY_DDD.txt`

## Debugging

If history table is not generated:
1. Check MT4 Experts log for errors
2. Verify file permissions in MT4 Data Folder
3. Check that indicator is running (not stopped)
4. Verify base price updates are occurring (every 30 minutes)

## History Rebuild Feature

### Automatic Rebuild from Start of Day

When the indicator is loaded mid-day, it automatically rebuilds the complete history from 00:00 GMT using M1 candle data:

**Process:**
1. Determines current day start time (00:00 GMT)
2. Calculates all completed 30-minute blocks
3. For each block:
   - Finds last M1 candle in the block using `FindLastM1CandleInBlock()`
   - Calculates base price from candle close
   - Applies 10% sanity check validation
   - Calculates M1 power and delta
   - Creates history entry
4. Merges rebuilt entries with any existing history (deduplicates)
5. Saves complete history to file

**Example Output:**
```
╔═══════════════════════════════════════════════════════════════╗
║  REBUILD HISTORY FROM START OF DAY                           ║
╚═══════════════════════════════════════════════════════════════╝
[BasePriceManager] Start of day: 2025.11.19 00:00
[BasePriceManager] Current block: 2025.11.19 11:00
[BasePriceManager] Total completed blocks to rebuild: 22
...
╔═══════════════════════════════════════════════════════════════╗
║  REBUILD STATISTICS                                           ║
╠═══════════════════════════════════════════════════════════════╣
║  Total Blocks: 22
║  Success: 18
║  Skipped: 3
║  Missing Data: 1
║  Rebuilt Entries: 21
║  Existing Entries: 0
╚═══════════════════════════════════════════════════════════════╝
```

### Performance

- **Time Complexity:** O(blocks × M1_bars) = O(48 × 1000) = ~48,000 operations
- **Expected Time:** < 1 second for full day rebuild
- **Memory Usage:** ~5 KB per day (negligible)

### Missing M1 Data Handling

The system gracefully handles missing M1 data:
- Logs warning for each missing block
- Continues processing subsequent blocks
- Displays partial history with gaps
- No errors or crashes

### Deduplication

When merging existing and rebuilt history:
- Existing entries always take precedence
- Duplicate time blocks are removed
- Entries are sorted by time (oldest first)

## Day of Year Fix

**Important:** MT4 `day_of_year` is 0-based, but Java uses 1-based indexing.

All day calculations add +1 to match Java:
```mql4
int dayOfYear = dt.day_of_year + 1;  // Convert from 0-based to 1-based
```

This ensures MT4 and Java use the same history file:
- MT4: `base_price_history_EURUSD_2025_323.txt`
- Java: `base_price_history_EURUSD_2025_323.txt` ✅ Match!

## Multi-Chart Support

### Symbol-Specific State

Each symbol/chart maintains completely independent state:
- **Separate history arrays** - No cross-contamination between charts
- **Separate file storage** - Each symbol has its own history file
- **Separate base price tracking** - Each symbol tracks its own base price
- **Separate M1 power reference** - Each symbol maintains its own M1 reference

### How It Works

The system uses a `BasePriceState` structure for each symbol:

```mql4
struct BasePriceState
{
    string symbol;                    // Symbol name (e.g., "EURUSD")
    double basePriceCached;           // Current base price
    datetime lastProcessedBlockTimestamp;
    double referenceM1Power;
    string basePriceHistory[];        // History entries
    int historyCount;
    // ... other fields
};
```

When you load the indicator on multiple charts:
- **EURUSD chart** → Uses `BasePriceState` for EURUSD
- **GBPUSD chart** → Uses `BasePriceState` for GBPUSD
- **XAUUSD chart** → Uses `BasePriceState` for XAUUSD

### File Storage

Each symbol gets its own files:
- **Persistent storage:** `.biotak/history/base_price_history_EURUSD_2025_323.txt`
- **Log file:** `base_price_history_log_EURUSD_2025_323.txt`

### Benefits

1. **No Conflicts:** Multiple charts can run simultaneously without interfering
2. **Independent Rebuild:** Each chart rebuilds its own history independently
3. **Symbol-Specific Data:** Each symbol's base price is calculated from its own M1 data
4. **Clean Separation:** No shared global state between charts

## Testing

### Unit Tests

Run unit tests for individual components:

```
// Test FindLastM1CandleInBlock()
TestFindLastM1CandleInBlock.mq4

// Test MergeHistoryLists()
TestMergeHistoryLists.mq4

// Test RebuildHistoryFromStartOfDay() properties
TestRebuildProperties.mq4
```

### Property-Based Tests

The rebuild feature includes comprehensive property-based tests:

1. **Property 1:** Complete history reconstruction
2. **Property 2:** History entry completeness (6 fields)
3. **Property 3:** Sanity check application
4. **Property 4:** Status marking correctness
5. **Property 5:** M1 power reference tracking
6. **Property 7:** Deduplication on merge
7. **Property 8:** Format consistency
8. **Property 9:** Graceful degradation
9. **Property 11:** Correct M1 candle selection

### Manual Testing

1. Load indicator on fresh chart at mid-day
2. Check console for rebuild log messages
3. Verify history table shows all blocks from day start
4. Verify status markers (✅ OK, ⏸️ SKIP, ⚠️ SKIP) are correct
5. Verify M1 power deltas are calculated correctly
6. Reload indicator and verify history persists
7. Wait for next 30-minute block and verify live update appends

## Troubleshooting

### No History Rebuilt

**Symptoms:** History table is empty or has only 1-2 entries

**Causes:**
- No M1 data available for the symbol
- Indicator loaded on weekend (no trading data)
- M1 data not downloaded in MT4

**Solutions:**
1. Verify M1 data exists: Open M1 chart for the symbol
2. Download M1 history: Tools → History Center → Download
3. Wait for trading hours (Monday-Friday)

### Incomplete History

**Symptoms:** History has gaps or fewer entries than expected

**Causes:**
- M1 data gaps (broker issue)
- Weekend or holiday (no trading)
- Indicator loaded during low-liquidity hours

**Solutions:**
- This is normal behavior - system handles missing data gracefully
- Check broker's M1 data quality
- Gaps will fill as new data arrives

### Sanity Check Rejections

**Symptoms:** Many entries marked with ⚠️ SKIP ?=X.XX%

**Causes:**
- Stale M1 data (old candles)
- Large price gaps (news events)
- Broker data quality issues

**Solutions:**
- Sanity check is working correctly (rejecting invalid prices)
- Check M1 data quality in History Center
- Verify broker provides clean data

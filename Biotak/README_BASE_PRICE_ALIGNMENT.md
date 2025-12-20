# Base Price Alignment - MT4 Implementation

## Overview

This implementation aligns the MetaTrader 4 (MT4) base price management system with the Java/MotiveWave version to ensure both platforms behave identically.

## Key Features

### 1. File-Based History Persistence
- History is now saved to files in `.biotak/history/` directory
- Format: `base_price_history_YYYY_DDD.txt` (e.g., `base_price_history_2024_325.txt`)
- UTF-8 encoding preserves Unicode characters (✅, ⏸️, Δ)
- History survives platform restarts

### 2. Duplicate Prevention
- Tracks last processed 30-minute block timestamp
- Prevents duplicate entries when indicator redraws multiple times
- Checks for existing entries before adding new ones

### 3. Dual Price Display
- Shows both captured 30-minute candle close and reference price
- Format: `HH:mm|30minClose|refPrice (±change)|status|oldM1|newM1`
- For ACCEPT: both prices are identical
- For SKIP: shows candidate price vs. unchanged reference price

### 4. Reference M1 Power Tracking
- Correctly tracks M1 power of last accepted base price
- Comparisons use `g_referenceM1Power` (not initial day start M1)
- Updates only on ACCEPT, remains unchanged on SKIP

### 5. Deduplication & Migration
- Automatically deduplicates corrupted history files
- Migrates old format (5 fields) to new format (6 fields)
- Uses last-entry-wins strategy for duplicates

### 6. Automatic Cleanup
- Deletes history files older than 30 days
- Runs automatically on initialization
- Prevents disk space waste

## File Structure

```
Mt4-Project/Biotak/
├── BasePriceHistoryManager.mqh    ← NEW: File I/O operations
├── BasePriceManager.mqh            ← UPDATED: Uses history manager
├── EventHandlers.mqh               ← UPDATED: Calls InitializeBasePriceSystem()
└── Tests/
    └── TestBasePriceHistoryManager.mqh  ← NEW: Property-based tests
```

## History Entry Format

### New Format (6 fields)
```
HH:mm|30minClose|refPrice (±change)|status Δ=X.XXX%|M1:oldM1|M1:newM1
```

### Example Entries
```
08:00|4088.60498|4088.60498 (+0.00000)|✅ INIT Δ=0.000%|M1:0.00000|M1:0.85047
08:30|4095.14502|4088.60498 (±0.00000)|⏸️ SKIP Δ=0.155%|M1:0.85047|M1:0.85179
09:00|4102.50000|4102.50000 (+13.89502)|✅ OK Δ=0.429%|M1:0.85047|M1:0.85350
```

## Cross-Platform Compatibility

The MT4 implementation now matches the Java version exactly:

1. **Same history format**: Both use 6-field format
2. **Same file naming**: `base_price_history_YYYY_DDD.txt`
3. **Same logic flow**: Check processed → Find bar → Calculate M1 → Apply gating → Add history → Mark processed
4. **Same M1 tracking**: Both use reference M1 power from last accepted base price
5. **Same duplicate prevention**: Both check for existing entries before adding

## Testing

### Property-Based Tests

Run tests by including `TestBasePriceHistoryManager.mqh` and calling:
```mql4
RunAllPropertyTestsUpdated();
```

Tests verify:
- ✅ Property 1: Single entry per time block
- ✅ Property 2: Idempotent processing
- ✅ Property 3: Dual price display
- ✅ Property 5: Deduplication correctness
- ✅ Property 6: Reference M1 power tracking
- ✅ Property 7: M1 comparison uses correct reference
- ✅ Property 9: Format migration
- ✅ Property 11: Cross-platform format consistency

### Manual Testing

1. **File Persistence**: Run indicator for full day, verify file created
2. **History Loading**: Restart MT4, verify history loads correctly
3. **Deduplication**: Create file with duplicates, verify cleanup
4. **Migration**: Create old format file, verify migration to new format
5. **Cleanup**: Create old files, verify deletion after 30 days
6. **Cross-Platform**: Compare MT4 and Java history files

## Migration from Old Version

If you have existing history in old format (5 fields), the system will:
1. Automatically detect old format entries
2. Migrate them to new format (duplicates price field)
3. Save migrated history back to file
4. Log migration count

No manual intervention required!

## Troubleshooting

### History file not created
- Check MQL4/Files/.biotak/history/ directory exists
- Verify file permissions
- Check logs for error messages

### Duplicate entries appearing
- Verify `g_lastProcessedBlockTimestamp` is being updated
- Check `HistoryEntryExists()` is being called before adding entries
- Review logs for duplicate detection warnings

### M1 gating not working correctly
- Verify `g_referenceM1Power` is being updated on ACCEPT
- Check that comparisons use `g_referenceM1Power` (not initial M1)
- Review logs for M1 delta calculations

### Large delta percentage on first update
- This is normal when `oldPowerM1` is zero or very small
- System uses 999.99% as a safe indicator for "first real update"
- Subsequent updates will show correct percentage values

### History not loading on restart
- Check file exists in correct location
- Verify file is not corrupted (valid UTF-8)
- Check logs for load errors

## Performance

- File I/O is minimal (append on each update, load on init)
- Deduplication is O(n) where n = entries per day (typically < 50)
- Memory usage: ~5 KB for history array
- No performance impact on indicator calculations

## Compatibility

- **MT4 Build**: 1380+
- **MQL4 Version**: Any
- **File System**: Requires MQL4/Files/ directory access
- **Encoding**: UTF-8 (ANSI fallback for older builds)

## Credits

- **Original Formula**: Professor Saeed Khakestar
- **Java Implementation**: Biotak (MotiveWave version)
- **MT4 Alignment**: Biotak (November 2024)

## Version History

- **v3.03**: Base price alignment with Java version
  - Added file-based history persistence
  - Implemented duplicate prevention
  - Added dual price display
  - Fixed reference M1 power tracking
  - Added deduplication and migration
  - Added automatic cleanup

---

For questions or issues, contact @biotak

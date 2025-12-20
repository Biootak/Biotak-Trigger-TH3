# Base Price Sanity Check

## Overview

This feature adds validation logic to prevent the MT4 indicator from accepting stale or invalid base prices when restoring from history files.

## Problem

Previously, when the indicator was reloaded, it would blindly restore the base price from the history file without checking if it was reasonable for current market conditions. This caused issues like:

- Restoring a base price of 0.91 when current gold price is 4087.77
- Absurd delta percentages (450516%)
- Immediate base price updates that defeat the purpose of persistence

## Solution

Added a sanity check that validates restored base prices against the current bid price:

1. **10% Threshold**: If the restored price differs from current bid by more than 10%, it's rejected
2. **Fallback to Bid**: When rejected, the system uses the current bid price instead
3. **Comprehensive Logging**: All validation decisions are logged for debugging
4. **Edge Case Handling**: Handles zero/negative prices gracefully

## Implementation

### New Function: `ValidateRestoredBasePrice()`

```mql4
bool ValidateRestoredBasePrice(
    const double restoredPrice,
    const double currentBid,
    double &validatedPrice
)
```

**Logic:**
- Calculates percentage difference between restored and current prices
- Accepts if difference ≤ 10%
- Rejects if difference > 10%
- Handles edge cases (zero/negative prices)

### Modified Function: `InitializeBasePriceSystem()`

Now includes validation step:
1. Load history from file
2. Extract restored base price
3. **NEW**: Validate against current bid
4. Use validated price (either restored or bid)
5. Recalculate M1 power from validated price

## Testing

### Property-Based Tests

**Property 1: Validation Threshold Enforcement**
- Tests 100 random price pairs
- Verifies acceptance/rejection based on 10% threshold
- Validates that correct price is returned

**Property 2: M1 Power Consistency**
- Tests 100 random base prices
- Verifies M1 power = basePrice × 0.0208
- Ensures consistency after validation

### Unit Tests

- Zero bid price handling
- Zero restored price handling
- Negative price handling
- Boundary case (exactly 10% difference)

### Running Tests

```bash
# Compile and run test script in MT4
TestBasePriceValidation.mq4
```

## Log Examples

### Initialization with Valid Restoration
```
╔═══════════════════════════════════════════════════════════════╗
║  BASE PRICE SYSTEM INITIALIZATION                             ║
╚═══════════════════════════════════════════════════════════════╝
[BasePriceManager] InitializeBasePriceSystem() - Current date: 2025/323 (2025.11.19)
[BasePriceManager] InitializeBasePriceSystem() - Attempting to load history from file...
[BasePriceHistoryManager] LoadHistory: Loaded 22 history entries from .biotak\history\base_price_history_2025_323.txt
[BasePriceManager] InitializeBasePriceSystem() - Loaded 22 entries from history file
[BasePriceManager] InitializeBasePriceSystem() - Processing loaded history...
[BasePriceManager] InitializeBasePriceSystem() - Extracting base price from last history entry...
[BasePriceManager] InitializeBasePriceSystem() - Last entry: 11:00|4112.33984|4112.33984 (-1.12500)|⏸️ SKIP Δ=0.027%|0.85560|0.85560|0.85537
[BasePriceManager] InitializeBasePriceSystem() - Parsed 6 fields from entry
[BasePriceManager] InitializeBasePriceSystem() - Extracted restored price: 4112.33984
[BasePriceManager] InitializeBasePriceSystem() - Current market bid: 4112.12
[BasePriceManager] InitializeBasePriceSystem() - Starting sanity check validation...
[BasePriceManager] ValidateRestoredBasePrice() - Starting validation
[BasePriceManager] ValidateRestoredBasePrice() - Input: restoredPrice=4112.33984, currentBid=4112.12
[BasePriceManager] ValidateRestoredBasePrice() - Calculated difference: 0.005% (threshold: 10.0%)
[BasePriceManager] ValidateRestoredBasePrice() - ✅ VALIDATION PASSED
[BasePriceManager] ValidateRestoredBasePrice() - Restored price is within acceptable range
[BasePriceManager] ValidateRestoredBasePrice() - Validated price: 4112.33984
╔═══════════════════════════════════════════════════════════════╗
║  ✅ BASE PRICE RESTORATION SUCCESSFUL                         ║
╠═══════════════════════════════════════════════════════════════╣
║  Restored Price: 4112.33984
║  M1 Power: 0.85537
║  Source: History file (validated)
╚═══════════════════════════════════════════════════════════════╝
[BasePriceManager] InitializeBasePriceSystem() - Cleaning up old history files...
[BasePriceHistoryManager] CleanupOldHistory: Deleted 1 old history files (older than 30 days)
╔═══════════════════════════════════════════════════════════════╗
║  BASE PRICE SYSTEM INITIALIZATION COMPLETE                    ║
╚═══════════════════════════════════════════════════════════════╝
```

### Rejected Stale Price
```
[BasePriceManager] ValidateRestoredBasePrice() - Starting validation
[BasePriceManager] ValidateRestoredBasePrice() - Input: restoredPrice=0.91, currentBid=4087.77
[BasePriceManager] ValidateRestoredBasePrice() - Calculated difference: 449999.780% (threshold: 10.0%)
[BasePriceManager] ValidateRestoredBasePrice() - ⚠️ VALIDATION FAILED
[BasePriceManager] ValidateRestoredBasePrice() - Difference (449999.780%) exceeds threshold (10.0%)
[BasePriceManager] ValidateRestoredBasePrice() - Rejecting stale price, using current bid instead
[BasePriceManager] ValidateRestoredBasePrice() - Validated price: 4087.77
╔═══════════════════════════════════════════════════════════════╗
║  ⚠️ BASE PRICE RESTORATION REJECTED                           ║
╠═══════════════════════════════════════════════════════════════╣
║  Stale Price: 0.91 (rejected)
║  New Price: 4087.77 (current bid)
║  M1 Power: 0.85025
║  Reason: Price difference exceeded 10% threshold
╚═══════════════════════════════════════════════════════════════╝
```

### Base Price Update (Accepted)
```
[BasePriceManager] UpdateBasePrice() - Checking for base price update at 2025.11.19 10:30
[BasePriceManager] UpdateBasePrice() - Current block: 11:00, Previous block: 10:30
[BasePriceManager] UpdateBasePrice() - New block detected, proceeding with update check...
[BasePriceManager] UpdateBasePrice() - Searching for last bar in previous 30-min block...
✓ Found bar #5 at 10:29 in previous block [10:00-10:30]
[BasePriceManager] UpdateBasePrice() - Found bar at index 5, close price: 4113.46484
[BasePriceManager] UpdateBasePrice() - Calculating M1 power delta for gating...
[BasePriceManager] UpdateBasePrice() - Old M1 power: 0.85047
[BasePriceManager] UpdateBasePrice() - New M1 power: 0.85560
[BasePriceManager] UpdateBasePrice() - Calculated delta: 0.603%
[BasePriceManager] UpdateBasePrice() - Threshold: 0.33%
[BasePriceManager] UpdateBasePrice() - Delta exceeds threshold, ACCEPTING update
╔═══════════════════════════════════════════════════════════════╗
║  ✅ BASE PRICE UPDATED                                        ║
╠═══════════════════════════════════════════════════════════════╣
║  Old Price: 4088.81494
║  New Price: 4113.46484
║  Change: 24.64990
║  Delta: 0.603%
║  Old M1: 0.85047
║  New M1: 0.85560
║  Block: 10:30
╚═══════════════════════════════════════════════════════════════╝
```

### Base Price Update (Skipped)
```
[BasePriceManager] UpdateBasePrice() - Delta below threshold, SKIPPING update
╔═══════════════════════════════════════════════════════════════╗
║  ⏸️ BASE PRICE UNCHANGED (SKIPPED)                            ║
╠═══════════════════════════════════════════════════════════════╣
║  Current Price: 4088.81494
║  Candidate Price: 4088.60498
║  Delta: 0.005% (threshold: 0.33%)
║  Reason: Change too small to warrant update
║  Block: 08:00
╚═══════════════════════════════════════════════════════════════╝
```

## Configuration

The validation threshold is defined as a constant:

```mql4
#define SANITY_CHECK_THRESHOLD_PERCENT 10.0  // 10% threshold
```

This can be adjusted if needed, but 10% provides a good balance:
- Normal 30-minute volatility: 0.1-0.5%
- Catches stale data while allowing reasonable price moves
- Prevents false rejections during normal trading

## Files Modified

- `Mt4-Project/Biotak/BasePriceManager.mqh` - Added validation logic
- `Mt4-Project/Biotak/Tests/TestBasePriceValidation.mqh` - Property and unit tests
- `Mt4-Project/TestBasePriceValidation.mq4` - Test runner

## Spec Location

`.kiro/specs/mt4-base-price-sanity-check/`
- `requirements.md` - User stories and acceptance criteria
- `design.md` - Technical design and correctness properties
- `tasks.md` - Implementation tasks

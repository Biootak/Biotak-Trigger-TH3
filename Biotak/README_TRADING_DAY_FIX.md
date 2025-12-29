# Trading Day Start Time - Complete Solution

## مشکل (Problem)

قبلاً همه بازارها از ساعت **00:00 GMT** شروع می‌شدند، ولی این برای Forex و Metals اشتباه است.
همچنین ساعات بازار ممکن است تغییر کند (DST، تغییر broker، تعطیلات).

Previously, all markets started at **00:00 GMT**, but this is incorrect for Forex and Metals.
Also, market hours can change (DST, broker changes, holidays).

## راه حل (Solution)

### ساعات معاملاتی صحیح (Correct Trading Hours)

| Market Type | Start Time | End Time | Notes |
|-------------|-----------|----------|-------|
| **Forex** | 22:00 GMT Sunday | 22:00 GMT Friday | 5 days/week |
| **Metals** (Gold/Silver) | 22:00 GMT Sunday | 21:00 GMT Friday | Almost 24/5 |
| **Crypto** | 00:00 GMT | 24/7 | Continuous |
| **Stocks** | 00:00 GMT | Varies | Market-specific |

### تغییرات (Changes)

#### 1. فایل جدید: `DynamicTradingDayDetector.mqh` ⭐ NEW

تشخیص خودکار شروع session از gap‌های دیتا:

```mql4
datetime FindCurrentSessionStart(int timeframe = PERIOD_M1)
bool IsMarketOpen()
string GetSessionStatistics()
void GetAllBlocksForCurrentSession(datetime &blocks[], datetime currentTime)
```

**مزایا:**
- ✅ خودکار و هوشمند
- ✅ سازگار با تغییرات broker
- ✅ DST را خودکار handle می‌کنه
- ✅ تعطیلات را تشخیص میده

#### 2. فایل جدید: `MarketHoursDetector.mqh`

تشخیص خودکار نوع بازار و ساعت شروع:

```mql4
ENUM_MARKET_TYPE DetectMarketType(string symbol)
int GetTradingDayStartHour(string symbol)
datetime GetStartOfTradingDay(string symbol, datetime currentTime)
```

**مثال‌ها:**
- `EURUSD`, `GBPUSD` → FOREX → Start: 22:00 GMT
- `XAUUSD`, `GOLD` → METALS → Start: 22:00 GMT
- `BTCUSD` → CRYPTO → Start: 00:00 GMT
- `US30`, `AAPL` → STOCKS → Start: 00:00 GMT

#### 3. آپدیت `BasePriceManager.mqh`

تابع `RebuildHistoryFromStartOfDay()` حالا:
- **اول:** Dynamic detection را امتحان می‌کند (پیشنهادی)
- **دوم:** اگه موفق نشد، از market type default استفاده می‌کند
- برای Forex/Metals از 22:00 شروع می‌کند

```mql4
// New strategy:
if(useDynamic)
{
    // Dynamic detection from data gaps
    startOfDayGMT = FindCurrentSessionStart(PERIOD_M1);
}
else
{
    // Market type default
    int startHour = GetTradingDayStartHour(Symbol());
    dtGMT.hour = startHour;
}
```

### تست (Testing)

#### تست 1: Dynamic Detection (پیشنهادی)

```
TestDynamicDetection.mq4
```

این اسکریپت:
- Dynamic detection را تست می‌کند
- با static detection مقایسه می‌کند
- وضعیت بازار را نمایش می‌دهد
- آمار session را نشان می‌دهد
- تعداد بلاک‌های 30 دقیقه‌ای را محاسبه می‌کند

#### تست 2: Market Type Detection

```
TestMarketHours.mq4
```

این اسکریپت:
- نوع بازار فعلی را تشخیص می‌دهد
- ساعت شروع پیش‌فرض را نمایش می‌دهد
- چندین symbol را تست می‌کند

### مثال خروجی (Example Output)

```
╔═══════════════════════════════════════════════════════════════╗
║  MARKET HOURS DETECTION TEST                                 ║
╚═══════════════════════════════════════════════════════════════╝

Current Symbol: XAUUSD
Market Type: METALS
Trading Day Start Hour: 22:00 GMT
Current Time (GMT): 2025.11.23 13:30:00
Start of Trading Day: 2025.11.21 22:00:00
Expected 30-min blocks: 47

EURUSD         -> FOREX      (Start: 22:00 GMT)
XAUUSD         -> METALS     (Start: 22:00 GMT)
BTCUSD         -> CRYPTO     (Start: 00:00 GMT)
US30           -> STOCKS     (Start: 00:00 GMT)
```

### نتیجه (Result)

✅ Forex/Metals: 47-48 blocks per day (22:00 to 21:30)
✅ Stocks/Crypto: 48 blocks per day (00:00 to 23:30)
✅ No missing blocks
✅ Correct base price history

## سازگاری (Compatibility)

این تغییرات با نسخه Java/MotiveWave هماهنگ است:
- `MarketHoursDetector.java` ↔ `MarketHoursDetector.mqh`
- `BiotakTrigger.rebuildHistoryFromStartOfDay()` ↔ `RebuildHistoryFromStartOfDay()`

## یادداشت‌ها (Notes)

1. **History Files**: فایل‌های history قدیمی ممکن است نیاز به rebuild داشته باشند
2. **Weekend**: در آخر هفته (شنبه/یکشنبه)، آخرین روز معاملاتی (جمعه) نمایش داده می‌شود
3. **Missing Data**: اگر دیتای M1 برای بلاک‌های اول موجود نباشد، با قیمت بعدی پر می‌شود (FILLED)

## نسخه (Version)

- **Date**: 2025-11-23
- **Version**: 1.0
- **Author**: Biotak Team

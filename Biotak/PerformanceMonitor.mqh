//+------------------------------------------------------------------+
//|                                           PerformanceMonitor.mqh |
//| Performance measurement and monitoring utilities                 |
//+------------------------------------------------------------------+
#property copyright "© Biotak"
#property strict

//+------------------------------------------------------------------+
//| Performance measurement helpers                                   |
//+------------------------------------------------------------------+

// Start a performance timer
ulong StartTimer()
{
    return GetTickCount();
}

// End timer and return elapsed milliseconds
ulong EndTimer(const ulong startTime)
{
    return GetTickCount() - startTime;
}

// Log performance metrics with operation name
void LogPerformanceMetrics(const string operation, const ulong elapsedMs, const int objectCount = 0)
{
    if(elapsedMs > CPU_WARNING_MS)
    {
        if(elapsedMs > CPU_CRITICAL_MS)
        {
            Print("🔴 CRITICAL PERFORMANCE: ", operation, " took ", elapsedMs, "ms (objects: ", objectCount, ")");
        }
        else
        {
            Print("⚠️ WARNING PERFORMANCE: ", operation, " took ", elapsedMs, "ms (objects: ", objectCount, ")");
        }
    }
    else
    {
        #ifdef ENABLE_DEBUG_LOGS
        Print("✅ PERFORMANCE OK: ", operation, " took ", elapsedMs, "ms (objects: ", objectCount, ")");
        #endif
    }
}

//+------------------------------------------------------------------+
//| Memory tracking helpers                                           |
//+------------------------------------------------------------------+

// Get current chart object count
int GetCurrentObjectCount()
{
    return ObjectsTotal(0, -1, -1);
}

// Get object count with specific prefix
int GetObjectCountWithPrefix(const string prefix)
{
    int count = 0;
    int total = ObjectsTotal(0, -1, -1);
    
    for(int i = 0; i < total; i++)
    {
        string name = ObjectName(0, i, -1, -1);
        if(StringFind(name, prefix) == 0)
        {
            count++;
        }
    }
    
    return count;
}

// Log memory usage with context
void LogMemoryUsage(const string context)
{
    int objectCount = GetCurrentObjectCount();
    
    if(objectCount > CRITICAL_OBJECT_LIMIT)
    {
        Print("🔴 CRITICAL MEMORY: ", context, " - Objects: ", objectCount, " (CRITICAL LIMIT EXCEEDED!)");
    }
    else if(objectCount > MAX_SAFE_OBJECTS)
    {
        Print("⚠️ WARNING MEMORY: ", context, " - Objects: ", objectCount, " (exceeds safe limit)");
    }
    else
    {
        #ifdef ENABLE_DEBUG_LOGS
        Print("✅ MEMORY OK: ", context, " - Objects: ", objectCount);
        #endif
    }
}

// Validate array cleanup (check if arrays are properly freed)
bool ValidateArrayCleanup()
{
    // This is a helper for manual verification
    // In MQL4, we can't directly check if arrays are freed
    // But we can check if they're empty after cleanup
    
    if(ArraySize(g_thCache) > 0)
    {
        Print("⚠️ WARNING: g_thCache not freed (size: ", ArraySize(g_thCache), ")");
        return false;
    }
    
    if(ArraySize(g_storedTHs) > 0)
    {
        Print("⚠️ WARNING: g_storedTHs not freed (size: ", ArraySize(g_storedTHs), ")");
        return false;
    }
    
    if(ArraySize(g_labelPositions) > 0)
    {
        Print("⚠️ WARNING: g_labelPositions not freed (size: ", ArraySize(g_labelPositions), ")");
        return false;
    }
    
    Print("✅ Array cleanup validated successfully");
    return true;
}

// Check if object is being reused (exists before creation attempt)
bool IsObjectReused(const string name)
{
    return (ObjectFind(0, name) >= 0);
}

// Performance statistics structure
struct PerformanceStats
{
    string operation;
    ulong totalTime;
    int callCount;
    ulong minTime;
    ulong maxTime;
    ulong avgTime;
};

// Global performance tracking (optional, for detailed profiling)
static PerformanceStats g_perfStats[];
static int g_perfStatsCount = 0;

// Record performance stat
void RecordPerformanceStat(const string operation, const ulong elapsedMs)
{
    // Find existing stat
    int index = -1;
    for(int i = 0; i < g_perfStatsCount; i++)
    {
        if(g_perfStats[i].operation == operation)
        {
            index = i;
            break;
        }
    }
    
    // Create new stat if not found
    if(index < 0)
    {
        ArrayResize(g_perfStats, g_perfStatsCount + 1);
        index = g_perfStatsCount;
        g_perfStats[index].operation = operation;
        g_perfStats[index].totalTime = 0;
        g_perfStats[index].callCount = 0;
        g_perfStats[index].minTime = ULONG_MAX;
        g_perfStats[index].maxTime = 0;
        g_perfStatsCount++;
    }
    
    // Update stats
    g_perfStats[index].totalTime += elapsedMs;
    g_perfStats[index].callCount++;
    if(elapsedMs < g_perfStats[index].minTime) g_perfStats[index].minTime = elapsedMs;
    if(elapsedMs > g_perfStats[index].maxTime) g_perfStats[index].maxTime = elapsedMs;
    g_perfStats[index].avgTime = g_perfStats[index].totalTime / g_perfStats[index].callCount;
}

// Print performance statistics summary
void PrintPerformanceStats()
{
    if(g_perfStatsCount == 0)
    {
        Print("No performance statistics recorded");
        return;
    }
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  PERFORMANCE STATISTICS SUMMARY                               ║");
    Print("╠═══════════════════════════════════════════════════════════════╣");
    
    for(int i = 0; i < g_perfStatsCount; i++)
    {
        Print("║  Operation: ", g_perfStats[i].operation);
        Print("║    Calls: ", g_perfStats[i].callCount);
        Print("║    Total: ", g_perfStats[i].totalTime, "ms");
        Print("║    Avg: ", g_perfStats[i].avgTime, "ms");
        Print("║    Min: ", g_perfStats[i].minTime, "ms");
        Print("║    Max: ", g_perfStats[i].maxTime, "ms");
        Print("╠═══════════════════════════════════════════════════════════════╣");
    }
    
    Print("╚═══════════════════════════════════════════════════════════════╝");
}

// Clear performance statistics
void ClearPerformanceStats()
{
    ArrayFree(g_perfStats);
    g_perfStatsCount = 0;
}

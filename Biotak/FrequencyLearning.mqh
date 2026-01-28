//+------------------------------------------------------------------+
//|                                          FrequencyLearning.mqh   |
//|                     Machine Learning for Frequency Selection     |
//|                     سیستم یادگیری ماشین برای انتخاب فرکانس       |
//+------------------------------------------------------------------+
#property strict

//+------------------------------------------------------------------+
//| Pattern Learning Data Structure                                  |
//| ساختار داده یادگیری الگو                                         |
//+------------------------------------------------------------------+
struct PatternLearningData {
    // شناسه‌ها
    string patternName;
    datetime timestamp;
    string symbol;
    int timeframe;
    
    // ویژگی‌های موج (Wave features)
    double XA_Pips;
    double AB_Pips;
    double BC_Pips;
    int XA_Minutes;
    int AB_Minutes;
    int BC_Minutes;
    
    // ویژگی‌های محاسبه شده (Calculated features)
    double AB_Speed;              // سرعت موج AB (pips/min)
    double AB_Angle;              // زاویه Gann موج AB
    double speedConsistency;      // ثبات سرعت (0-1)
    double AB_XA_Ratio;           // نسبت Fibonacci
    double BC_AB_Ratio;           // نسبت BC به AB
    double timeSymmetry;          // تقارن زمانی
    double consolidationFactor;   // ضریب consolidation
    int requiredRestCandles;      // کندل‌های استراحت مورد نیاز
    double dailyATR;              // ATR روزانه
    
    // انتخاب فرکانس (Frequency selection)
    double suggestedFrequency;    // فرکانس پیشنهادی سیستم
    int suggestedFreqIndex;       // ایندکس فرکانس پیشنهادی
    int targetStep;               // گام هدف (3, 5, or 7)
    double errorPercent;          // درصد خطا
    double totalScore;            // امتیاز کل
    
    // بازخورد کاربر (User feedback)
    bool feedbackReceived;        // آیا بازخورد دریافت شده؟
    bool userApproved;            // آیا کاربر تایید کرد؟
    double userSelectedFrequency; // فرکانس انتخابی کاربر
    int userSelectedFreqIndex;    // ایندکس فرکانس انتخابی کاربر
    int userSelectedStep;         // گام انتخابی کاربر
    double actualErrorPercent;    // خطای واقعی بعد از تایید کاربر
    
    // اسکرین‌شات (Screenshot)
    string screenshotFilename;
};

// ذخیره‌سازی داده‌های یادگیری
PatternLearningData g_learningData[];
int g_learningDataCount = 0;

// الگوی فعلی در انتظار بازخورد
string g_currentPatternForFeedback = "";
int g_currentPatternIndex = -1;

// حالت تنظیم دستی
bool g_adjustmentMode = false;
int g_adjustmentPatternIndex = -1;

// سیستم یادگیری هوشمند (بدون دکمه)
// Smart learning system (no buttons)
double g_lastSuggestedFrequency = 0.0;      // آخرین فرکانس پیشنهادی
int g_lastSuggestedFreqIndex = 0;           // آخرین ایندکس پیشنهادی
datetime g_patternCreationTime = 0;         // زمان ایجاد پترن
bool g_waitingForFeedback = false;          // آیا منتظر بازخورد هستیم؟
int g_pendingPatternIndex = -1;             // ایندکس پترن در انتظار

// پوشه گزارشات (Reports folder)
string REPORTS_FOLDER = "BiotakReports";    // پوشه اصلی گزارشات

// وزن‌های یادگیری شده (Learned weights)
struct LearnedWeights {
    double stepPriorityWeight;      // وزن اولویت گام
    double errorWeight;             // وزن خطای ریاضی
    double speedConsistencyWeight;  // وزن ثبات سرعت
    double timeSymmetryWeight;      // وزن تقارن زمانی
    double fibonacciWeight;         // وزن Fibonacci
    double freqDeviationWeight;     // وزن انحراف از فرکانس پیشنهادی
    double consolidationWeight;     // وزن consolidation
    
    // تنظیمات اولویت گام
    double step5Priority;           // اولویت Step 5
    double step3_7Priority;         // اولویت Step 3 و 7
    double step1Priority;           // اولویت Step 1
    
    // آمار یادگیری
    int totalPatterns;
    int approvedPatterns;
    int rejectedPatterns;
    datetime lastUpdate;
};

LearnedWeights g_weights;

// مسیر فایل‌ها (در پوشه پروژه)
// File paths (in project folder)
string LEARNING_CSV_FILE = "Biotak_Learning_Data.csv";
string WEIGHTS_FILE = "Biotak_Learned_Weights.txt";

//+------------------------------------------------------------------+
//| Initialize Learning System                                       |
//| مقداردهی اولیه سیستم یادگیری                                     |
//+------------------------------------------------------------------+
void InitializeLearningSystem()
{
    // ایجاد پوشه گزارشات اگر وجود نداره
    // Create reports folder if it doesn't exist
    CreateReportsFolder();
    
    // بارگذاری وزن‌های ذخیره شده
    LoadLearnedWeights();
    
    // بارگذاری داده‌های یادگیری قبلی
    LoadLearningDataFromCSV();
    
    Print("========================================");
    Print("🎓 LEARNING SYSTEM INITIALIZED");
    Print("========================================");
    Print("Total Patterns: ", g_learningDataCount);
    Print("Approved: ", g_weights.approvedPatterns);
    Print("Rejected: ", g_weights.rejectedPatterns);
    Print("Accuracy: ", g_weights.totalPatterns > 0 ? 
          DoubleToString(100.0 * g_weights.approvedPatterns / g_weights.totalPatterns, 1) : "N/A", "%");
    Print("Last Update: ", TimeToString(g_weights.lastUpdate));
    Print("Reports Folder: ", REPORTS_FOLDER);
    Print("========================================");
}

//+------------------------------------------------------------------+
//| Create Reports Folder                                            |
//| ایجاد پوشه گزارشات                                               |
//+------------------------------------------------------------------+
void CreateReportsFolder()
{
    // MT4 automatically creates folders when FileOpen is called
    // Just verify by trying to create a test file
    string testFile = REPORTS_FOLDER + "\\test.txt";
    int handle = FileOpen(testFile, FILE_WRITE|FILE_TXT|FILE_ANSI);
    if(handle != INVALID_HANDLE) {
        FileClose(handle);
        FileDelete(testFile);
        Print("✅ Reports folder ready: MQL4/Files/", REPORTS_FOLDER);
    } else {
        Print("⚠️ Could not create reports folder (Error: ", GetLastError(), ")");
    }
}

//+------------------------------------------------------------------+
//| Load Learned Weights from File                                   |
//| بارگذاری وزن‌های یادگیری شده از فایل                             |
//+------------------------------------------------------------------+
void LoadLearnedWeights()
{
    // مقادیر پیش‌فرض
    g_weights.stepPriorityWeight = 0.50;
    g_weights.errorWeight = 0.40;
    g_weights.speedConsistencyWeight = 0.20;
    g_weights.timeSymmetryWeight = 0.15;
    g_weights.fibonacciWeight = 0.15;
    g_weights.freqDeviationWeight = 0.10;
    g_weights.consolidationWeight = 0.05;
    
    g_weights.step5Priority = 0.5;
    g_weights.step3_7Priority = 0.7;
    g_weights.step1Priority = 0.9;
    
    g_weights.totalPatterns = 0;
    g_weights.approvedPatterns = 0;
    g_weights.rejectedPatterns = 0;
    g_weights.lastUpdate = 0;
    
    // تلاش برای بارگذاری از فایل
    int handle = FileOpen(WEIGHTS_FILE, FILE_READ|FILE_TXT|FILE_ANSI);
    if(handle == INVALID_HANDLE) {
        Print("ℹ️ No saved weights found, using defaults");
        return;
    }
    
    while(!FileIsEnding(handle)) {
        string line = FileReadString(handle);
        if(StringLen(line) == 0) continue;
        
        string parts[];
        int count = StringSplit(line, '=', parts);
        if(count != 2) continue;
        
        string key = parts[0];
        double value = StringToDouble(parts[1]);
        
        if(key == "stepPriorityWeight") g_weights.stepPriorityWeight = value;
        else if(key == "errorWeight") g_weights.errorWeight = value;
        else if(key == "speedConsistencyWeight") g_weights.speedConsistencyWeight = value;
        else if(key == "timeSymmetryWeight") g_weights.timeSymmetryWeight = value;
        else if(key == "fibonacciWeight") g_weights.fibonacciWeight = value;
        else if(key == "freqDeviationWeight") g_weights.freqDeviationWeight = value;
        else if(key == "consolidationWeight") g_weights.consolidationWeight = value;
        else if(key == "step5Priority") g_weights.step5Priority = value;
        else if(key == "step3_7Priority") g_weights.step3_7Priority = value;
        else if(key == "step1Priority") g_weights.step1Priority = value;
        else if(key == "totalPatterns") g_weights.totalPatterns = (int)value;
        else if(key == "approvedPatterns") g_weights.approvedPatterns = (int)value;
        else if(key == "rejectedPatterns") g_weights.rejectedPatterns = (int)value;
        else if(key == "lastUpdate") g_weights.lastUpdate = (datetime)value;
    }
    
    FileClose(handle);
    Print("✅ Learned weights loaded from file");
}

//+------------------------------------------------------------------+
//| Save Learned Weights to File                                     |
//| ذخیره وزن‌های یادگیری شده در فایل                                |
//+------------------------------------------------------------------+
void SaveLearnedWeights()
{
    int handle = FileOpen(WEIGHTS_FILE, FILE_WRITE|FILE_TXT|FILE_ANSI);
    if(handle == INVALID_HANDLE) {
        Print("❌ Failed to save weights file");
        return;
    }
    
    FileWriteString(handle, "stepPriorityWeight=" + DoubleToString(g_weights.stepPriorityWeight, 4) + "\n");
    FileWriteString(handle, "errorWeight=" + DoubleToString(g_weights.errorWeight, 4) + "\n");
    FileWriteString(handle, "speedConsistencyWeight=" + DoubleToString(g_weights.speedConsistencyWeight, 4) + "\n");
    FileWriteString(handle, "timeSymmetryWeight=" + DoubleToString(g_weights.timeSymmetryWeight, 4) + "\n");
    FileWriteString(handle, "fibonacciWeight=" + DoubleToString(g_weights.fibonacciWeight, 4) + "\n");
    FileWriteString(handle, "freqDeviationWeight=" + DoubleToString(g_weights.freqDeviationWeight, 4) + "\n");
    FileWriteString(handle, "consolidationWeight=" + DoubleToString(g_weights.consolidationWeight, 4) + "\n");
    FileWriteString(handle, "step5Priority=" + DoubleToString(g_weights.step5Priority, 4) + "\n");
    FileWriteString(handle, "step3_7Priority=" + DoubleToString(g_weights.step3_7Priority, 4) + "\n");
    FileWriteString(handle, "step1Priority=" + DoubleToString(g_weights.step1Priority, 4) + "\n");
    FileWriteString(handle, "totalPatterns=" + IntegerToString(g_weights.totalPatterns) + "\n");
    FileWriteString(handle, "approvedPatterns=" + IntegerToString(g_weights.approvedPatterns) + "\n");
    FileWriteString(handle, "rejectedPatterns=" + IntegerToString(g_weights.rejectedPatterns) + "\n");
    FileWriteString(handle, "lastUpdate=" + IntegerToString((int)TimeCurrent()) + "\n");
    
    FileClose(handle);
    Print("✅ Learned weights saved to file");
}

//+------------------------------------------------------------------+
//| Load Learning Data from CSV                                      |
//| بارگذاری داده‌های یادگیری از CSV                                 |
//+------------------------------------------------------------------+
void LoadLearningDataFromCSV()
{
    int handle = FileOpen(LEARNING_CSV_FILE, FILE_READ|FILE_CSV|FILE_ANSI, ',');
    if(handle == INVALID_HANDLE) {
        Print("ℹ️ No previous learning data found");
        return;
    }
    
    // خواندن header
    string header = FileReadString(handle);
    
    // خواندن داده‌ها
    ArrayResize(g_learningData, 0);
    g_learningDataCount = 0;
    
    while(!FileIsEnding(handle)) {
        PatternLearningData data;
        
        // خواندن یک ردیف
        string timestamp = FileReadString(handle);
        if(StringLen(timestamp) == 0) break;
        
        data.timestamp = StringToTime(timestamp);
        data.symbol = FileReadString(handle);
        data.timeframe = (int)StringToInteger(FileReadString(handle));
        
        data.XA_Pips = StringToDouble(FileReadString(handle));
        data.AB_Pips = StringToDouble(FileReadString(handle));
        data.BC_Pips = StringToDouble(FileReadString(handle));
        
        data.XA_Minutes = (int)StringToInteger(FileReadString(handle));
        data.AB_Minutes = (int)StringToInteger(FileReadString(handle));
        data.BC_Minutes = (int)StringToInteger(FileReadString(handle));
        
        data.AB_Speed = StringToDouble(FileReadString(handle));
        data.AB_Angle = StringToDouble(FileReadString(handle));
        data.speedConsistency = StringToDouble(FileReadString(handle));
        
        data.AB_XA_Ratio = StringToDouble(FileReadString(handle));
        data.BC_AB_Ratio = StringToDouble(FileReadString(handle));
        data.timeSymmetry = StringToDouble(FileReadString(handle));
        
        data.consolidationFactor = StringToDouble(FileReadString(handle));
        data.requiredRestCandles = (int)StringToInteger(FileReadString(handle));
        data.dailyATR = StringToDouble(FileReadString(handle));
        
        data.suggestedFrequency = StringToDouble(FileReadString(handle));
        data.targetStep = (int)StringToInteger(FileReadString(handle));
        data.errorPercent = StringToDouble(FileReadString(handle));
        
        string approved = FileReadString(handle);
        data.feedbackReceived = (approved != "PENDING");
        data.userApproved = (approved == "YES");
        
        data.userSelectedFrequency = StringToDouble(FileReadString(handle));
        data.userSelectedStep = (int)StringToInteger(FileReadString(handle));
        data.screenshotFilename = FileReadString(handle);
        
        // افزودن به آرایه
        ArrayResize(g_learningData, g_learningDataCount + 1);
        g_learningData[g_learningDataCount] = data;
        g_learningDataCount++;
    }
    
    FileClose(handle);
    Print("✅ Loaded ", g_learningDataCount, " patterns from CSV");
}

//+------------------------------------------------------------------+
//| Save Pattern for Learning                                        |
//| ذخیره الگو برای یادگیری                                          |
//+------------------------------------------------------------------+
bool SavePatternForLearning(string patternName, 
                            datetime tX, double pX,
                            datetime tA, double pA,
                            datetime tB, double pB,
                            datetime tC, double pC,
                            double suggestedFreq,
                            int suggestedFreqIdx,
                            int targetStep,
                            double errorPercent,
                            double totalScore,
                            WaveAnalysis &waves,
                            double consolidationFactor)
{
    // ========================================
    // اگر پترن قبلی در انتظار بود، اون رو نادیده بگیر
    // If previous pattern was waiting, ignore it (user didn't press key 5)
    // ========================================
    if(g_waitingForFeedback && g_pendingPatternIndex >= 0) {
        Print("========================================");
        Print("⚠️ NEW PATTERN CREATED");
        Print("========================================");
        Print("Previous pattern (Index: ", g_pendingPatternIndex, ") was not finalized");
        Print("Previous pattern will remain as PENDING in CSV");
        Print("Starting new pattern...");
        Print("========================================");
        
        // ریست state برای پترن جدید
        ResetSmartFeedbackState();
    }
    
    // ایجاد ساختار داده
    PatternLearningData data;
    
    // شناسه‌ها
    data.patternName = patternName;
    data.timestamp = TimeCurrent();
    data.symbol = Symbol();
    data.timeframe = Period();
    
    // ویژگی‌های موج
    double pipSize = (Digits == 3 || Digits == 5) ? Point * 10 : Point;
    data.XA_Pips = waves.XA_Distance / pipSize;
    data.AB_Pips = waves.AB_Distance / pipSize;
    data.BC_Pips = waves.BC_Distance / pipSize;
    data.XA_Minutes = waves.XA_Minutes;
    data.AB_Minutes = waves.AB_Minutes;
    data.BC_Minutes = waves.BC_Minutes;
    
    // ویژگی‌های محاسبه شده
    data.AB_Speed = waves.AB_Speed;
    data.AB_Angle = waves.AB_Angle;  // استفاده از زاویه محاسبه شده در struct
    data.speedConsistency = waves.speedConsistency;
    data.AB_XA_Ratio = waves.AB_XA_Ratio;
    data.BC_AB_Ratio = waves.BC_AB_Ratio;
    data.timeSymmetry = waves.timeSymmetry;  // استفاده از مقدار محاسبه شده در struct
    data.consolidationFactor = consolidationFactor;
    data.requiredRestCandles = CalculateRequiredRestCandles(data.AB_Angle, data.AB_Minutes);
    data.dailyATR = GetCachedDailyATR() / pipSize;  // استفاده از cache
    
    // انتخاب فرکانس
    data.suggestedFrequency = suggestedFreq;
    data.suggestedFreqIndex = suggestedFreqIdx;
    data.targetStep = targetStep;
    data.errorPercent = errorPercent;
    data.totalScore = totalScore;
    
    // بازخورد (هنوز دریافت نشده)
    data.feedbackReceived = false;
    data.userApproved = false;
    data.userSelectedFrequency = 0;
    data.userSelectedFreqIndex = 0;
    data.userSelectedStep = 0;
    data.actualErrorPercent = 0;
    
    // آماده‌سازی نام فایل‌ها (اسکرین‌شات بعداً گرفته میشه)
    // Prepare filenames (screenshot will be taken later)
    string timestamp = TimeToString(data.timestamp, TIME_DATE) + "_" + 
                       IntegerToString(TimeHour(data.timestamp)) + 
                       IntegerToString(TimeMinute(data.timestamp)) + 
                       IntegerToString(TimeSeconds(data.timestamp));
    StringReplace(timestamp, ".", "_");
    StringReplace(timestamp, ":", "_");
    StringReplace(timestamp, " ", "_");
    
    // ایجاد پوشه برای این پترن
    // Create folder for this pattern
    string patternFolder = REPORTS_FOLDER + "\\Pattern_" + 
                           IntegerToString(g_learningDataCount + 1) + "_" + 
                           Symbol() + "_" + timestamp;
    
    // نام فایل اسکرین‌شات در پوشه پترن
    // Screenshot filename in pattern folder
    data.screenshotFilename = patternFolder + "\\screenshot.gif";
    
    // ⚠️ اسکرین‌شات الان گرفته نمیشه - وقتی کاربر کلید 5 زد گرفته میشه
    // Screenshot NOT taken now - will be taken when user presses key 5
    
    // افزودن به آرایه
    ArrayResize(g_learningData, g_learningDataCount + 1);
    g_learningData[g_learningDataCount] = data;
    g_currentPatternIndex = g_learningDataCount;
    g_learningDataCount++;
    
    // تنظیم الگوی فعلی برای بازخورد
    g_currentPatternForFeedback = patternName;
    
    // ذخیره فوری در CSV
    AppendToLearningCSV(data);
    
    // ========================================
    // تولید گزارش جداگانه برای این پترن
    // Generate separate report for this pattern
    // ========================================
    GeneratePatternReport(data, g_currentPatternIndex, patternFolder);
    
    // ========================================
    // سیستم یادگیری هوشمند (بدون دکمه)
    // Smart Learning System (No Buttons)
    // ========================================
    // ذخیره فرکانس پیشنهادی برای مقایسه بعدی
    g_lastSuggestedFrequency = suggestedFreq;
    g_lastSuggestedFreqIndex = suggestedFreqIdx;
    g_patternCreationTime = TimeCurrent();
    g_waitingForFeedback = true;
    g_pendingPatternIndex = g_currentPatternIndex;
    
    Print("========================================");
    Print("📊 PATTERN SAVED FOR LEARNING");
    Print("========================================");
    Print("Pattern: ", patternName);
    Print("Pattern Index: ", g_currentPatternIndex);
    Print("Suggested: ", DoubleToString(suggestedFreq, 3), "% → Step ", targetStep);
    Print("Error: ", DoubleToString(errorPercent, 3), "%");
    Print("Score: ", DoubleToString(totalScore, 2));
    Print("========================================");
    Print("🔧 DEBUG INFO:");
    Print("   g_waitingForFeedback: ", g_waitingForFeedback);
    Print("   g_pendingPatternIndex: ", g_pendingPatternIndex);
    Print("   g_learningDataCount: ", g_learningDataCount);
    Print("========================================");
    Print("⌨️  Press [5] to approve & save report");
    Print("========================================");
    
    return true;
}

//+------------------------------------------------------------------+
//| Append to Learning CSV File                                      |
//| افزودن به فایل CSV یادگیری                                       |
//+------------------------------------------------------------------+
void AppendToLearningCSV(PatternLearningData &data)
{
    int handle = FileOpen(LEARNING_CSV_FILE, FILE_READ|FILE_WRITE|FILE_CSV|FILE_ANSI, ',');
    
    if(handle == INVALID_HANDLE) {
        Print("❌ Failed to open learning CSV file");
        return;
    }
    
    // بررسی اینکه فایل خالی است (نوشتن header)
    if(FileSize(handle) == 0) {
        FileWrite(handle, 
            "Timestamp", "Symbol", "Timeframe",
            "XA_Pips", "AB_Pips", "BC_Pips",
            "XA_Min", "AB_Min", "BC_Min",
            "AB_Speed", "AB_Angle", "SpeedConsistency",
            "AB_XA_Ratio", "BC_AB_Ratio", "TimeSymmetry",
            "Consolidation", "RequiredRest", "DailyATR",
            "SuggestedFreq", "TargetStep", "ErrorPercent", "TotalScore",
            "UserApproved", "UserFreq", "UserFreqIdx", "UserStep", "ActualError",
            "Screenshot");
    }
    
    // رفتن به انتهای فایل
    FileSeek(handle, 0, SEEK_END);
    
    // نوشتن ردیف داده
    FileWrite(handle,
        TimeToString(data.timestamp, TIME_DATE|TIME_SECONDS),
        data.symbol,
        IntegerToString(data.timeframe),
        DoubleToString(data.XA_Pips, 1),
        DoubleToString(data.AB_Pips, 1),
        DoubleToString(data.BC_Pips, 1),
        IntegerToString(data.XA_Minutes),
        IntegerToString(data.AB_Minutes),
        IntegerToString(data.BC_Minutes),
        DoubleToString(data.AB_Speed, 3),
        DoubleToString(data.AB_Angle, 2),
        DoubleToString(data.speedConsistency, 3),
        DoubleToString(data.AB_XA_Ratio, 3),
        DoubleToString(data.BC_AB_Ratio, 3),
        DoubleToString(data.timeSymmetry, 3),
        DoubleToString(data.consolidationFactor, 3),
        IntegerToString(data.requiredRestCandles),
        DoubleToString(data.dailyATR, 1),
        DoubleToString(data.suggestedFrequency, 3),
        IntegerToString(data.targetStep),
        DoubleToString(data.errorPercent, 3),
        DoubleToString(data.totalScore, 2),
        data.userApproved ? "YES" : (data.feedbackReceived ? "NO" : "PENDING"),
        DoubleToString(data.userSelectedFrequency, 3),
        IntegerToString(data.userSelectedFreqIndex),
        IntegerToString(data.userSelectedStep),
        DoubleToString(data.actualErrorPercent, 3),
        data.screenshotFilename);
    
    FileClose(handle);
}

//+------------------------------------------------------------------+
//| Show Feedback Buttons                                            |
//| نمایش دکمه‌های بازخورد                                           |
//+------------------------------------------------------------------+
void ShowFeedbackButtons()
{
    int baseY = 100;
    int buttonWidth = 120;
    int buttonHeight = 35;
    int spacing = 10;
    
    // دکمه تایید
    CreateButton("LEARN_Approve", "✅ Correct", 
                 10, baseY, buttonWidth, buttonHeight, clrGreen, clrWhite);
    
    // دکمه رد
    CreateButton("LEARN_Reject", "❌ Wrong", 
                 10 + buttonWidth + spacing, baseY, buttonWidth, buttonHeight, clrRed, clrWhite);
    
    // دکمه تنظیم
    CreateButton("LEARN_Adjust", "🔧 Adjust", 
                 10 + (buttonWidth + spacing) * 2, baseY, buttonWidth, buttonHeight, clrOrange, clrWhite);
    
    // لیبل اطلاعات
    CreateLabel("LEARN_Info", "Review frequency selection", 
                10, baseY - 25, clrYellow, 10);
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Hide Feedback Buttons                                            |
//| مخفی کردن دکمه‌های بازخورد                                       |
//+------------------------------------------------------------------+
void HideFeedbackButtons()
{
    ObjectDelete(0, "LEARN_Approve");
    ObjectDelete(0, "LEARN_Reject");
    ObjectDelete(0, "LEARN_Adjust");
    ObjectDelete(0, "LEARN_Info");
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Create Button Helper                                             |
//+------------------------------------------------------------------+
void CreateButton(string name, string text, int x, int y, int width, int height, 
                  color bgColor, color textColor)
{
    if(ObjectFind(0, name) >= 0) ObjectDelete(0, name);
    
    ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, name, OBJPROP_XSIZE, width);
    ObjectSetInteger(0, name, OBJPROP_YSIZE, height);
    ObjectSetString(0, name, OBJPROP_TEXT, text);
    ObjectSetInteger(0, name, OBJPROP_COLOR, textColor);
    ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bgColor);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
}

//+------------------------------------------------------------------+
//| Create Label Helper                                              |
//+------------------------------------------------------------------+
void CreateLabel(string name, string text, int x, int y, color clr, int fontSize)
{
    if(ObjectFind(0, name) >= 0) ObjectDelete(0, name);
    
    ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetString(0, name, OBJPROP_TEXT, text);
    ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
}

//+------------------------------------------------------------------+
//| Handle Feedback Button Click                                     |
//| مدیریت کلیک دکمه بازخورد                                         |
//+------------------------------------------------------------------+
void OnFeedbackButtonClick(string buttonName)
{
    if(g_currentPatternForFeedback == "") {
        Print("⚠️ No pattern awaiting feedback");
        return;
    }
    
    // پیدا کردن الگو در داده‌های یادگیری
    int patternIndex = g_currentPatternIndex;
    
    if(patternIndex < 0 || patternIndex >= g_learningDataCount) {
        Print("❌ Pattern index invalid");
        return;
    }
    
    if(buttonName == "LEARN_Approve") {
        // کاربر فرکانس پیشنهادی را تایید کرد
        g_learningData[patternIndex].feedbackReceived = true;
        g_learningData[patternIndex].userApproved = true;
        g_learningData[patternIndex].userSelectedFrequency = g_learningData[patternIndex].suggestedFrequency;
        g_learningData[patternIndex].userSelectedFreqIndex = g_learningData[patternIndex].suggestedFreqIndex;
        g_learningData[patternIndex].userSelectedStep = g_learningData[patternIndex].targetStep;
        g_learningData[patternIndex].actualErrorPercent = g_learningData[patternIndex].errorPercent;
        
        Print("✅ Frequency approved by user");
        Print("   Pattern: ", g_currentPatternForFeedback);
        Print("   Frequency: ", DoubleToString(g_learningData[patternIndex].suggestedFrequency, 3), "%");
        
        // آپدیت CSV
        UpdateLearningCSVRow(patternIndex);
        
        // تحلیل و آپدیت وزن‌ها
        AnalyzeAndUpdateWeights();
        
        HideFeedbackButtons();
        g_currentPatternForFeedback = "";
        g_currentPatternIndex = -1;
    }
    else if(buttonName == "LEARN_Reject") {
        // کاربر رد کرد
        Print("❌ Frequency rejected by user");
        Print("   Use 'Adjust' button or keys 3/4 to select correct frequency");
        
        // فعال کردن حالت تنظیم
        g_adjustmentMode = true;
        g_adjustmentPatternIndex = patternIndex;
    }
    else if(buttonName == "LEARN_Adjust") {
        // نمایش منوی تنظیم
        Print("🔧 Adjustment Mode Activated");
        Print("   Use keys 3/4 to cycle frequencies");
        Print("   Press ENTER to confirm selection");
        
        g_adjustmentMode = true;
        g_adjustmentPatternIndex = patternIndex;
    }
}

//+------------------------------------------------------------------+
//| Confirm Adjusted Frequency                                       |
//| تایید فرکانس تنظیم شده                                           |
//+------------------------------------------------------------------+
void ConfirmAdjustedFrequency()
{
    if(!g_adjustmentMode || g_adjustmentPatternIndex < 0) return;
    
    int idx = g_adjustmentPatternIndex;
    
    // ذخیره فرکانس فعلی به عنوان انتخاب کاربر
    g_learningData[idx].feedbackReceived = true;
    g_learningData[idx].userApproved = false; // رد شد چون تنظیم شد
    g_learningData[idx].userSelectedFrequency = g_th3FrequencyOverride;
    g_learningData[idx].userSelectedFreqIndex = g_th3FrequencyIndex;
    
    // محاسبه گام واقعی که کاربر انتخاب کرد
    // بر اساس نزدیک‌ترین Step به D
    string patternName = g_learningData[idx].patternName;
    string lineAB = patternName + "_Line_AB";
    string lineBC = patternName + "_Line_BC";
    
    if(ObjectFind(0, lineAB) >= 0 && ObjectFind(0, lineBC) >= 0) {
        datetime tA = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 0);
        double pA = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 0);
        datetime tB = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 1);
        double pB = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 1);
        datetime tC = (datetime)ObjectGetInteger(0, lineBC, OBJPROP_TIME, 1);
        double pC = ObjectGetDouble(0, lineBC, OBJPROP_PRICE, 1);
        
        double AB_Distance = MathAbs(pB - pA);
        bool isBullish = (pB > pA);
        double baseUnit = AB_Distance * (g_th3FrequencyOverride / 100.0);
        
        // محاسبه D
        double pD = isBullish ? (pC + AB_Distance) : (pC - AB_Distance);
        
        // پیدا کردن نزدیک‌ترین Step
        int bestStep = 5;
        double minError = 1000000.0;
        
        for(int step = 1; step <= 10; step++) {
            double stepPrice = isBullish ? (pC + step * baseUnit) : (pC - step * baseUnit);
            double error = MathAbs(pD - stepPrice);
            
            if(error < minError) {
                minError = error;
                bestStep = step;
            }
        }
        
        g_learningData[idx].userSelectedStep = bestStep;
        g_learningData[idx].actualErrorPercent = (minError / AB_Distance) * 100.0;
    }
    
    Print("========================================");
    Print("✅ ADJUSTED FREQUENCY CONFIRMED");
    Print("========================================");
    Print("Pattern: ", g_learningData[idx].patternName);
    Print("Original: ", DoubleToString(g_learningData[idx].suggestedFrequency, 3), "% → Step ", g_learningData[idx].targetStep);
    Print("Adjusted: ", DoubleToString(g_learningData[idx].userSelectedFrequency, 3), "% → Step ", g_learningData[idx].userSelectedStep);
    Print("Error: ", DoubleToString(g_learningData[idx].actualErrorPercent, 3), "%");
    Print("========================================");
    
    // آپدیت CSV
    UpdateLearningCSVRow(idx);
    
    // تحلیل و آپدیت وزن‌ها
    AnalyzeAndUpdateWeights();
    
    // خروج از حالت تنظیم
    g_adjustmentMode = false;
    g_adjustmentPatternIndex = -1;
    HideFeedbackButtons();
    g_currentPatternForFeedback = "";
    g_currentPatternIndex = -1;
}

//+------------------------------------------------------------------+
//| Update Single Row in Learning CSV                                |
//| آپدیت یک ردیف در CSV یادگیری                                     |
//+------------------------------------------------------------------+
void UpdateLearningCSVRow(int index)
{
    // بازنویسی کل فایل (ساده‌ترین روش برای MT4)
    int handle = FileOpen(LEARNING_CSV_FILE, FILE_WRITE|FILE_CSV|FILE_ANSI, ',');
    
    if(handle == INVALID_HANDLE) {
        Print("❌ Failed to update CSV");
        return;
    }
    
    // نوشتن header
    FileWrite(handle, 
        "Timestamp", "Symbol", "Timeframe",
        "XA_Pips", "AB_Pips", "BC_Pips",
        "XA_Min", "AB_Min", "BC_Min",
        "AB_Speed", "AB_Angle", "SpeedConsistency",
        "AB_XA_Ratio", "BC_AB_Ratio", "TimeSymmetry",
        "Consolidation", "RequiredRest", "DailyATR",
        "SuggestedFreq", "TargetStep", "ErrorPercent", "TotalScore",
        "UserApproved", "UserFreq", "UserFreqIdx", "UserStep", "ActualError",
        "Screenshot");
    
    // نوشتن تمام ردیف‌ها
    for(int i = 0; i < g_learningDataCount; i++) {
        PatternLearningData d = g_learningData[i];
        
        FileWrite(handle,
            TimeToString(d.timestamp, TIME_DATE|TIME_SECONDS),
            d.symbol, IntegerToString(d.timeframe),
            DoubleToString(d.XA_Pips, 1), DoubleToString(d.AB_Pips, 1), DoubleToString(d.BC_Pips, 1),
            IntegerToString(d.XA_Minutes), IntegerToString(d.AB_Minutes), IntegerToString(d.BC_Minutes),
            DoubleToString(d.AB_Speed, 3), DoubleToString(d.AB_Angle, 2), DoubleToString(d.speedConsistency, 3),
            DoubleToString(d.AB_XA_Ratio, 3), DoubleToString(d.BC_AB_Ratio, 3), DoubleToString(d.timeSymmetry, 3),
            DoubleToString(d.consolidationFactor, 3), IntegerToString(d.requiredRestCandles), DoubleToString(d.dailyATR, 1),
            DoubleToString(d.suggestedFrequency, 3), IntegerToString(d.targetStep), 
            DoubleToString(d.errorPercent, 3), DoubleToString(d.totalScore, 2),
            d.userApproved ? "YES" : (d.feedbackReceived ? "NO" : "PENDING"),
            DoubleToString(d.userSelectedFrequency, 3), IntegerToString(d.userSelectedFreqIndex),
            IntegerToString(d.userSelectedStep), DoubleToString(d.actualErrorPercent, 3),
            d.screenshotFilename);
    }
    
    FileClose(handle);
    Print("✅ CSV updated");
}

//+------------------------------------------------------------------+
//| Analyze and Update Weights (Machine Learning Core)              |
//| تحلیل و آپدیت وزن‌ها (هسته یادگیری ماشین)                        |
//+------------------------------------------------------------------+
void AnalyzeAndUpdateWeights()
{
    // شمارش الگوهای تایید شده و رد شده
    int approvedCount = 0;
    int rejectedCount = 0;
    int pendingCount = 0;
    
    for(int i = 0; i < g_learningDataCount; i++) {
        if(!g_learningData[i].feedbackReceived) {
            pendingCount++;
            continue;
        }
        
        if(g_learningData[i].userApproved) {
            approvedCount++;
        } else {
            rejectedCount++;
        }
    }
    
    g_weights.totalPatterns = g_learningDataCount;
    g_weights.approvedPatterns = approvedCount;
    g_weights.rejectedPatterns = rejectedCount;
    g_weights.lastUpdate = TimeCurrent();
    
    Print("========================================");
    Print("📊 LEARNING STATISTICS");
    Print("========================================");
    Print("Total: ", g_learningDataCount);
    Print("Approved: ", approvedCount, " (", DoubleToString(100.0 * approvedCount / MathMax(1, g_learningDataCount), 1), "%)");
    Print("Rejected: ", rejectedCount, " (", DoubleToString(100.0 * rejectedCount / MathMax(1, g_learningDataCount), 1), "%)");
    Print("Pending: ", pendingCount);
    Print("========================================");
    
    // اگر داده کافی نداریم، وزن‌ها رو تغییر نمیدیم
    if(approvedCount + rejectedCount < 5) {
        Print("ℹ️ Not enough data for weight adjustment (need 5+)");
        SaveLearnedWeights();
        return;
    }
    
    // ========================================
    // تحلیل الگوهای تایید شده
    // ========================================
    double avgApprovedScore = 0;
    double avgRejectedScore = 0;
    
    for(int i = 0; i < g_learningDataCount; i++) {
        if(!g_learningData[i].feedbackReceived) continue;
        
        if(g_learningData[i].userApproved) {
            avgApprovedScore += g_learningData[i].totalScore;
        } else {
            avgRejectedScore += g_learningData[i].totalScore;
        }
    }
    
    if(approvedCount > 0) avgApprovedScore /= approvedCount;
    if(rejectedCount > 0) avgRejectedScore /= rejectedCount;
    
    Print("Avg Approved Score: ", DoubleToString(avgApprovedScore, 2));
    Print("Avg Rejected Score: ", DoubleToString(avgRejectedScore, 2));
    
    // ========================================
    // تحلیل ویژگی‌های مهم
    // ========================================
    
    // 1. تحلیل Step Priority (سیستم پیشنهاد داده)
    int step1_approved = 0, step3_approved = 0, step4_approved = 0, step5_approved = 0, step7_approved = 0;
    int step1_rejected = 0, step3_rejected = 0, step4_rejected = 0, step5_rejected = 0, step7_rejected = 0;
    
    for(int i = 0; i < g_learningDataCount; i++) {
        if(!g_learningData[i].feedbackReceived) continue;
        
        int step = g_learningData[i].targetStep;
        bool approved = g_learningData[i].userApproved;
        
        if(step == 1) {
            if(approved) step1_approved++; else step1_rejected++;
        } else if(step == 3) {
            if(approved) step3_approved++; else step3_rejected++;
        } else if(step == 4) {
            if(approved) step4_approved++; else step4_rejected++;
        } else if(step == 5) {
            if(approved) step5_approved++; else step5_rejected++;
        } else if(step == 7) {
            if(approved) step7_approved++; else step7_rejected++;
        }
    }
    
    // محاسبه نرخ موفقیت هر Step
    double step1_rate = (step1_approved + step1_rejected > 0) ? 
                        (double)step1_approved / (step1_approved + step1_rejected) : 0.5;
    double step3_rate = (step3_approved + step3_rejected > 0) ? 
                        (double)step3_approved / (step3_approved + step3_rejected) : 0.5;
    double step4_rate = (step4_approved + step4_rejected > 0) ? 
                        (double)step4_approved / (step4_approved + step4_rejected) : 0.5;
    double step5_rate = (step5_approved + step5_rejected > 0) ? 
                        (double)step5_approved / (step5_approved + step5_rejected) : 0.5;
    double step7_rate = (step7_approved + step7_rejected > 0) ? 
                        (double)step7_approved / (step7_approved + step7_rejected) : 0.5;
    
    Print("Step Success Rates (System Suggested):");
    Print("  Step 1: ", DoubleToString(step1_rate * 100, 1), "% (", step1_approved, "/", step1_approved + step1_rejected, ")");
    Print("  Step 3: ", DoubleToString(step3_rate * 100, 1), "% (", step3_approved, "/", step3_approved + step3_rejected, ")");
    Print("  Step 4: ", DoubleToString(step4_rate * 100, 1), "% (", step4_approved, "/", step4_approved + step4_rejected, ")");
    Print("  Step 5: ", DoubleToString(step5_rate * 100, 1), "% (", step5_approved, "/", step5_approved + step5_rejected, ")");
    Print("  Step 7: ", DoubleToString(step7_rate * 100, 1), "% (", step7_approved, "/", step7_approved + step7_rejected, ")");
    
    // ========================================
    // 2. تحلیل Step انتخابی کاربر (User Selected)
    // ========================================
    int userStep1_count = 0, userStep3_count = 0, userStep4_count = 0, userStep5_count = 0, userStep7_count = 0;
    
    for(int i = 0; i < g_learningDataCount; i++) {
        if(!g_learningData[i].feedbackReceived) continue;
        
        int userStep = g_learningData[i].userSelectedStep;
        
        if(userStep == 1) userStep1_count++;
        else if(userStep == 3) userStep3_count++;
        else if(userStep == 4) userStep4_count++;
        else if(userStep == 5) userStep5_count++;
        else if(userStep == 7) userStep7_count++;
    }
    
    int totalFeedback = approvedCount + rejectedCount;
    
    Print("");
    Print("User Step Preferences (What user actually selected):");
    Print("  Step 1: ", userStep1_count, " times (", DoubleToString(100.0 * userStep1_count / MathMax(1, totalFeedback), 1), "%)");
    Print("  Step 3: ", userStep3_count, " times (", DoubleToString(100.0 * userStep3_count / MathMax(1, totalFeedback), 1), "%)");
    Print("  Step 4: ", userStep4_count, " times (", DoubleToString(100.0 * userStep4_count / MathMax(1, totalFeedback), 1), "%)");
    Print("  Step 5: ", userStep5_count, " times (", DoubleToString(100.0 * userStep5_count / MathMax(1, totalFeedback), 1), "%)");
    Print("  Step 7: ", userStep7_count, " times (", DoubleToString(100.0 * userStep7_count / MathMax(1, totalFeedback), 1), "%)");
    
    // پیدا کردن محبوب‌ترین Step
    int maxCount = MathMax(userStep1_count, MathMax(userStep3_count, MathMax(userStep4_count, MathMax(userStep5_count, userStep7_count))));
    
    if(maxCount > 0) {
        Print("");
        Print("🎯 USER PREFERENCE DETECTED:");
        if(userStep4_count == maxCount) {
            Print("   → User prefers Step 4 (", userStep4_count, " times)");
            Print("   → Adjusting priorities to favor Step 4");
            
            // تنظیم اولویت‌ها: Step 4 رو ترجیح بده
            g_weights.step5Priority = 0.6;  // Step 5 کمی کم‌اولویت‌تر
            g_weights.step3_7Priority = 0.55; // Step 3/7 کمی کم‌اولویت‌تر
            
        } else if(userStep5_count == maxCount) {
            Print("   → User prefers Step 5 (", userStep5_count, " times)");
            g_weights.step5Priority = 0.4;  // Step 5 خیلی اولویت‌دار
        } else if(userStep3_count == maxCount || userStep7_count == maxCount) {
            Print("   → User prefers Step 3/7 (", MathMax(userStep3_count, userStep7_count), " times)");
            g_weights.step3_7Priority = 0.5;  // Step 3/7 اولویت‌دار
        }
    }
    
    // تنظیم اولویت‌ها بر اساس نرخ موفقیت (فقط اگر داده کافی داریم)
    if(step5_approved + step5_rejected >= 2) {
        double adjustedPriority = 0.5 * (2.0 - step5_rate);
        g_weights.step5Priority = (g_weights.step5Priority + adjustedPriority) / 2.0; // میانگین
    }
    
    if(step3_approved + step3_rejected >= 2 || step7_approved + step7_rejected >= 2) {
        double adjustedPriority = 0.7 * (2.0 - (step3_rate + step7_rate) / 2.0);
        g_weights.step3_7Priority = (g_weights.step3_7Priority + adjustedPriority) / 2.0; // میانگین
    }
    
    g_weights.step1Priority = 0.9; // ثابت
    
    // محدود کردن به بازه معقول
    if(g_weights.step5Priority < 0.3) g_weights.step5Priority = 0.3;
    if(g_weights.step5Priority > 0.8) g_weights.step5Priority = 0.8;
    if(g_weights.step3_7Priority < 0.5) g_weights.step3_7Priority = 0.5;
    if(g_weights.step3_7Priority > 0.9) g_weights.step3_7Priority = 0.9;
    
    Print("");
    Print("Adjusted Step Priorities:");
    Print("  Step 5: ", DoubleToString(g_weights.step5Priority, 3));
    Print("  Step 3/7: ", DoubleToString(g_weights.step3_7Priority, 3));
    Print("  Step 1: ", DoubleToString(g_weights.step1Priority, 3));
    
    // ========================================
    // 3. تحلیل Consolidation Factor
    // ========================================
    double avgConsolidation_approved = 0;
    double avgConsolidation_rejected = 0;
    
    for(int i = 0; i < g_learningDataCount; i++) {
        if(!g_learningData[i].feedbackReceived) continue;
        
        if(g_learningData[i].userApproved) {
            avgConsolidation_approved += g_learningData[i].consolidationFactor;
        } else {
            avgConsolidation_rejected += g_learningData[i].consolidationFactor;
        }
    }
    
    if(approvedCount > 0) avgConsolidation_approved /= approvedCount;
    if(rejectedCount > 0) avgConsolidation_rejected /= rejectedCount;
    
    // اگر consolidation در approved ها بالاتر باشه، وزنش رو افزایش میدیم
    double consolidationDiff = avgConsolidation_approved - avgConsolidation_rejected;
    g_weights.consolidationWeight += consolidationDiff * 0.02; // تنظیم تدریجی
    
    if(g_weights.consolidationWeight < 0.01) g_weights.consolidationWeight = 0.01;
    if(g_weights.consolidationWeight > 0.15) g_weights.consolidationWeight = 0.15;
    
    Print("Consolidation Analysis:");
    Print("  Approved avg: ", DoubleToString(avgConsolidation_approved, 3));
    Print("  Rejected avg: ", DoubleToString(avgConsolidation_rejected, 3));
    Print("  New weight: ", DoubleToString(g_weights.consolidationWeight, 4));
    
    Print("========================================");
    
    // ذخیره وزن‌های جدید
    SaveLearnedWeights();
}

//+------------------------------------------------------------------+
//| Get Learned Weights for Scoring                                  |
//| دریافت وزن‌های یادگیری شده برای امتیازدهی                        |
//+------------------------------------------------------------------+
LearnedWeights GetLearnedWeights()
{
    return g_weights;
}

//+------------------------------------------------------------------+
//| Get Step Priority from Learned Weights                           |
//| دریافت اولویت گام از وزن‌های یادگیری شده                         |
//+------------------------------------------------------------------+
double GetLearnedStepPriority(int step)
{
    if(step == 5) {
        return g_weights.step5Priority;
    } else if(step == 3 || step == 7) {
        return g_weights.step3_7Priority;
    } else if(step == 1) {
        return g_weights.step1Priority;
    } else {
        return 1.0; // پیش‌فرض
    }
}

//+------------------------------------------------------------------+
//| Generate Learning Report (AI-Readable Format)                    |
//| تولید گزارش یادگیری (فرمت قابل خواندن برای AI)                  |
//+------------------------------------------------------------------+
void GenerateLearningReport()
{
    string timestamp = TimeToString(TimeCurrent(), TIME_DATE);
    StringReplace(timestamp, ".", "_");
    
    string filename = REPORTS_FOLDER + "\\Learning_Report_" + Symbol() + "_" + timestamp + ".txt";
    
    int handle = FileOpen(filename, FILE_WRITE|FILE_TXT|FILE_ANSI);
    if(handle == INVALID_HANDLE) {
        Print("❌ Failed to create report file");
        return;
    }
    
    // ========================================
    // HEADER - AI-Readable Format
    // ========================================
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "BIOTAK TH3 FREQUENCY LEARNING REPORT\n");
    FileWriteString(handle, "AI-READABLE FORMAT FOR ANALYSIS\n");
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "Generated: " + TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS) + "\n");
    FileWriteString(handle, "Symbol: " + Symbol() + "\n");
    FileWriteString(handle, "Timeframe: " + IntegerToString(Period()) + " minutes\n");
    FileWriteString(handle, "Total Patterns: " + IntegerToString(g_learningDataCount) + "\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // STATISTICS SUMMARY
    // ========================================
    FileWriteString(handle, "STATISTICS\n");
    FileWriteString(handle, "----------\n");
    FileWriteString(handle, "Approved: " + IntegerToString(g_weights.approvedPatterns) + 
                    " (" + DoubleToString(100.0 * g_weights.approvedPatterns / MathMax(1, g_learningDataCount), 1) + "%)\n");
    FileWriteString(handle, "Rejected: " + IntegerToString(g_weights.rejectedPatterns) + 
                    " (" + DoubleToString(100.0 * g_weights.rejectedPatterns / MathMax(1, g_learningDataCount), 1) + "%)\n");
    FileWriteString(handle, "Pending: " + IntegerToString(g_learningDataCount - g_weights.approvedPatterns - g_weights.rejectedPatterns) + "\n");
    FileWriteString(handle, "Accuracy: " + DoubleToString(100.0 * g_weights.approvedPatterns / MathMax(1, g_learningDataCount), 2) + "%\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // CURRENT WEIGHTS (For AI to understand current model)
    // ========================================
    FileWriteString(handle, "CURRENT LEARNED WEIGHTS\n");
    FileWriteString(handle, "-----------------------\n");
    FileWriteString(handle, "stepPriorityWeight: " + DoubleToString(g_weights.stepPriorityWeight, 4) + "\n");
    FileWriteString(handle, "errorWeight: " + DoubleToString(g_weights.errorWeight, 4) + "\n");
    FileWriteString(handle, "speedConsistencyWeight: " + DoubleToString(g_weights.speedConsistencyWeight, 4) + "\n");
    FileWriteString(handle, "timeSymmetryWeight: " + DoubleToString(g_weights.timeSymmetryWeight, 4) + "\n");
    FileWriteString(handle, "fibonacciWeight: " + DoubleToString(g_weights.fibonacciWeight, 4) + "\n");
    FileWriteString(handle, "freqDeviationWeight: " + DoubleToString(g_weights.freqDeviationWeight, 4) + "\n");
    FileWriteString(handle, "consolidationWeight: " + DoubleToString(g_weights.consolidationWeight, 4) + "\n");
    FileWriteString(handle, "step5Priority: " + DoubleToString(g_weights.step5Priority, 4) + "\n");
    FileWriteString(handle, "step3_7Priority: " + DoubleToString(g_weights.step3_7Priority, 4) + "\n");
    FileWriteString(handle, "step1Priority: " + DoubleToString(g_weights.step1Priority, 4) + "\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // PATTERN DATA (Structured for AI parsing)
    // ========================================
    FileWriteString(handle, "PATTERN DATA (JSON-like format for AI)\n");
    FileWriteString(handle, "---------------------------------------\n");
    
    for(int i = 0; i < g_learningDataCount; i++) {
        PatternLearningData d = g_learningData[i];
        
        FileWriteString(handle, "\n--- PATTERN #" + IntegerToString(i + 1) + " ---\n");
        FileWriteString(handle, "{\n");
        FileWriteString(handle, "  \"id\": " + IntegerToString(i + 1) + ",\n");
        FileWriteString(handle, "  \"name\": \"" + d.patternName + "\",\n");
        FileWriteString(handle, "  \"timestamp\": \"" + TimeToString(d.timestamp, TIME_DATE|TIME_SECONDS) + "\",\n");
        FileWriteString(handle, "  \"symbol\": \"" + d.symbol + "\",\n");
        FileWriteString(handle, "  \"timeframe\": " + IntegerToString(d.timeframe) + ",\n");
        
        // Wave features
        FileWriteString(handle, "  \"waves\": {\n");
        FileWriteString(handle, "    \"XA_pips\": " + DoubleToString(d.XA_Pips, 2) + ",\n");
        FileWriteString(handle, "    \"AB_pips\": " + DoubleToString(d.AB_Pips, 2) + ",\n");
        FileWriteString(handle, "    \"BC_pips\": " + DoubleToString(d.BC_Pips, 2) + ",\n");
        FileWriteString(handle, "    \"XA_minutes\": " + IntegerToString(d.XA_Minutes) + ",\n");
        FileWriteString(handle, "    \"AB_minutes\": " + IntegerToString(d.AB_Minutes) + ",\n");
        FileWriteString(handle, "    \"BC_minutes\": " + IntegerToString(d.BC_Minutes) + ",\n");
        FileWriteString(handle, "    \"AB_speed\": " + DoubleToString(d.AB_Speed, 4) + ",\n");
        FileWriteString(handle, "    \"AB_angle\": " + DoubleToString(d.AB_Angle, 2) + "\n");
        FileWriteString(handle, "  },\n");
        
        // Calculated features
        FileWriteString(handle, "  \"features\": {\n");
        FileWriteString(handle, "    \"speedConsistency\": " + DoubleToString(d.speedConsistency, 4) + ",\n");
        FileWriteString(handle, "    \"AB_XA_ratio\": " + DoubleToString(d.AB_XA_Ratio, 4) + ",\n");
        FileWriteString(handle, "    \"BC_AB_ratio\": " + DoubleToString(d.BC_AB_Ratio, 4) + ",\n");
        FileWriteString(handle, "    \"timeSymmetry\": " + DoubleToString(d.timeSymmetry, 4) + ",\n");
        FileWriteString(handle, "    \"consolidationFactor\": " + DoubleToString(d.consolidationFactor, 4) + ",\n");
        FileWriteString(handle, "    \"requiredRestCandles\": " + IntegerToString(d.requiredRestCandles) + ",\n");
        FileWriteString(handle, "    \"dailyATR\": " + DoubleToString(d.dailyATR, 2) + "\n");
        FileWriteString(handle, "  },\n");
        
        // Frequency selection
        FileWriteString(handle, "  \"frequency\": {\n");
        FileWriteString(handle, "    \"suggested\": " + DoubleToString(d.suggestedFrequency, 4) + ",\n");
        FileWriteString(handle, "    \"suggestedIndex\": " + IntegerToString(d.suggestedFreqIndex) + ",\n");
        FileWriteString(handle, "    \"targetStep\": " + IntegerToString(d.targetStep) + ",\n");
        FileWriteString(handle, "    \"errorPercent\": " + DoubleToString(d.errorPercent, 4) + ",\n");
        FileWriteString(handle, "    \"totalScore\": " + DoubleToString(d.totalScore, 4) + "\n");
        FileWriteString(handle, "  },\n");
        
        // User feedback
        string status = "PENDING";
        if(d.feedbackReceived) {
            status = d.userApproved ? "APPROVED" : "REJECTED";
        }
        
        FileWriteString(handle, "  \"feedback\": {\n");
        FileWriteString(handle, "    \"status\": \"" + status + "\",\n");
        FileWriteString(handle, "    \"userFrequency\": " + DoubleToString(d.userSelectedFrequency, 4) + ",\n");
        FileWriteString(handle, "    \"userFreqIndex\": " + IntegerToString(d.userSelectedFreqIndex) + ",\n");
        FileWriteString(handle, "    \"userStep\": " + IntegerToString(d.userSelectedStep) + ",\n");
        FileWriteString(handle, "    \"actualError\": " + DoubleToString(d.actualErrorPercent, 4) + "\n");
        FileWriteString(handle, "  },\n");
        
        FileWriteString(handle, "  \"screenshot\": \"" + d.screenshotFilename + "\"\n");
        FileWriteString(handle, "}\n");
    }
    
    FileWriteString(handle, "\n========================================\n");
    FileWriteString(handle, "END OF REPORT\n");
    FileWriteString(handle, "========================================\n");
    
    FileClose(handle);
    
    Print("========================================");
    Print("📄 LEARNING REPORT GENERATED");
    Print("========================================");
    Print("File: ", filename);
    Print("Location: MQL4/Files/", REPORTS_FOLDER);
    Print("Format: AI-readable JSON-like structure");
    Print("========================================");
}

//+------------------------------------------------------------------+
//| Take Pattern Screenshot                                          |
//| گرفتن اسکرین‌شات پترن                                             |
//| Takes screenshot when pattern is complete with all levels       |
//+------------------------------------------------------------------+
void TakePatternScreenshot(int patternIndex)
{
    if(patternIndex < 0 || patternIndex >= g_learningDataCount) return;
    
    PatternLearningData d = g_learningData[patternIndex];
    
    // بررسی اینکه آیا قبلاً اسکرین‌شات گرفته شده
    // Check if screenshot already taken
    if(d.screenshotFilename != "" && d.screenshotFilename != "FAILED") {
        // تلاش برای گرفتن اسکرین‌شات
        Print("📸 Taking screenshot for pattern: ", d.patternName);
        
        // ========================================
        // ایجاد پوشه اگر وجود نداره
        // Create folder if it doesn't exist
        // ========================================
        // MT4 can't create nested folders with ChartScreenShot
        // So we create a dummy file to force folder creation
        string folderPath = StringSubstr(d.screenshotFilename, 0, StringFind(d.screenshotFilename, "\\screenshot.gif"));
        string dummyFile = folderPath + "\\dummy.txt";
        int dummyHandle = FileOpen(dummyFile, FILE_WRITE|FILE_TXT|FILE_ANSI);
        if(dummyHandle != INVALID_HANDLE) {
            FileClose(dummyHandle);
            FileDelete(dummyFile);
            Print("✅ Folder created: ", folderPath);
        } else {
            Print("⚠️ Could not create folder (Error: ", GetLastError(), ")");
        }
        
        // ========================================
        // تنظیم چارت برای اسکرین‌شات بهتر
        // Adjust chart for better screenshot
        // ========================================
        
        // ذخیره تنظیمات فعلی چارت
        int originalFirstVisible = (int)ChartGetInteger(0, CHART_FIRST_VISIBLE_BAR);
        
        // پیدا کردن نقاط پترن برای محاسبه محدوده
        // Find pattern points to calculate range
        string patternName = d.patternName;
        string lineAB = patternName + "_Line_AB";
        
        if(ObjectFind(0, lineAB) >= 0) {
            datetime tA = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 0);
            
            // محاسبه محدوده زمانی پترن
            int patternStartBar = iBarShift(NULL, 0, tA) + 10; // +10 برای فضای اضافی
            int patternEndBar = 0; // فعلی
            int patternBars = patternStartBar - patternEndBar + 30; // +30 برای دیدن لول‌ها
            
            // تنظیم زوم چارت تا پترن کامل دیده بشه
            if(patternBars > 0 && patternBars < 1000) {
                ChartSetInteger(0, CHART_FIRST_VISIBLE_BAR, patternStartBar);
                ChartSetInteger(0, CHART_WIDTH_IN_BARS, patternBars);
            }
        }
        
        // رفرش چارت و صبر برای رندر شدن
        ChartRedraw(0);
        Sleep(300); // 300ms برای رندر کامل تمام لول‌ها
        
        // گرفتن اسکرین‌شات با سایز بزرگتر
        int screenshotWidth = 1920;  // Full HD width
        int screenshotHeight = 1080; // Full HD height
        
        if(ChartScreenShot(0, d.screenshotFilename, screenshotWidth, screenshotHeight, ALIGN_CENTER)) {
            Print("✅ Screenshot saved: ", d.screenshotFilename);
            Print("   Size: ", screenshotWidth, "x", screenshotHeight);
        } else {
            Print("⚠️ Screenshot failed (Error: ", GetLastError(), ")");
            g_learningData[patternIndex].screenshotFilename = "FAILED";
        }
        
        // بازگرداندن تنظیمات چارت
        ChartSetInteger(0, CHART_FIRST_VISIBLE_BAR, originalFirstVisible);
        ChartRedraw(0);
    }
}

//+------------------------------------------------------------------+
//| Quick Approve with Key 5                                         |
//| تایید سریع با کلید 5                                             |
//+------------------------------------------------------------------+
void QuickApprovePattern()
{
    Print("========================================");
    Print("🔑 KEY 5 PRESSED - Quick Approve");
    Print("========================================");
    Print("g_waitingForFeedback: ", g_waitingForFeedback);
    Print("g_pendingPatternIndex: ", g_pendingPatternIndex);
    Print("g_learningDataCount: ", g_learningDataCount);
    
    if(!g_waitingForFeedback || g_pendingPatternIndex < 0) {
        Print("⚠️ No pattern waiting for feedback");
        Print("   Reason: ", !g_waitingForFeedback ? "Not waiting" : "Invalid index");
        return;
    }
    
    Print("✅ Calling AutoApprovePendingPattern...");
    AutoApprovePendingPattern();
    Print("⚡ Quick approved with key [5]");
}

//+------------------------------------------------------------------+
//| Check Smart Feedback (No longer needed - only key 5)            |
//| بررسی بازخورد هوشمند (دیگر لازم نیست - فقط کلید 5)              |
//+------------------------------------------------------------------+
void CheckSmartFeedback()
{
    // این تابع دیگر استفاده نمیشه - فقط کلید 5 کار می‌کنه
    // This function is no longer used - only key 5 works
    return;
}

//+------------------------------------------------------------------+
//| Auto-Approve Pending Pattern                                     |
//| تایید خودکار پترن در انتظار                                      |
//+------------------------------------------------------------------+
void AutoApprovePendingPattern()
{
    if(g_pendingPatternIndex < 0 || g_pendingPatternIndex >= g_learningDataCount) return;
    
    int idx = g_pendingPatternIndex;
    
    // ========================================
    // بررسی اینکه آیا فرکانس تغییر کرده
    // Check if frequency has changed
    // ========================================
    double currentFreq = GetCurrentTH3Frequency();
    bool frequencyChanged = (MathAbs(currentFreq - g_lastSuggestedFrequency) > 0.001);
    
    if(frequencyChanged) {
        // فرکانس تغییر کرده - به عنوان REJECTED ذخیره کن
        Print("⚠️ Frequency changed from ", DoubleToString(g_lastSuggestedFrequency, 3), 
              "% to ", DoubleToString(currentFreq, 3), "%");
        Print("   Saving as REJECTED...");
        
        // رد پترن و ذخیره فرکانس جدید
        g_learningData[idx].feedbackReceived = true;
        g_learningData[idx].userApproved = false;
        g_learningData[idx].userSelectedFrequency = currentFreq;
        g_learningData[idx].userSelectedFreqIndex = g_th3FrequencyIndex;
        
        // محاسبه گام واقعی که کاربر انتخاب کرد
        string patternName = g_learningData[idx].patternName;
        string lineAB = patternName + "_Line_AB";
        string lineBC = patternName + "_Line_BC";
        
        if(ObjectFind(0, lineAB) >= 0 && ObjectFind(0, lineBC) >= 0) {
            datetime tA = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 0);
            double pA = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 0);
            datetime tB = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 1);
            double pB = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 1);
            datetime tC = (datetime)ObjectGetInteger(0, lineBC, OBJPROP_TIME, 1);
            double pC = ObjectGetDouble(0, lineBC, OBJPROP_PRICE, 1);
            
            double AB_Distance = MathAbs(pB - pA);
            bool isBullish = (pB > pA);
            double baseUnit = AB_Distance * (currentFreq / 100.0);
            
            // محاسبه D
            double pD = isBullish ? (pC + AB_Distance) : (pC - AB_Distance);
            
            // پیدا کردن نزدیک‌ترین Step
            int bestStep = 5;
            double minError = 1000000.0;
            
            for(int step = 1; step <= 10; step++) {
                double stepPrice = isBullish ? (pC + step * baseUnit) : (pC - step * baseUnit);
                double error = MathAbs(pD - stepPrice);
                
                if(error < minError) {
                    minError = error;
                    bestStep = step;
                }
            }
            
            g_learningData[idx].userSelectedStep = bestStep;
            g_learningData[idx].actualErrorPercent = (minError / AB_Distance) * 100.0;
        }
        
        // گرفتن اسکرین‌شات
        TakePatternScreenshot(idx);
        
        Print("========================================");
        Print("❌ REJECTED (Frequency Changed)");
        Print("========================================");
        Print("Pattern: ", g_learningData[idx].patternName);
        Print("Original: ", DoubleToString(g_learningData[idx].suggestedFrequency, 3), "% → Step ", g_learningData[idx].targetStep);
        Print("User Selected: ", DoubleToString(g_learningData[idx].userSelectedFrequency, 3), "% → Step ", g_learningData[idx].userSelectedStep);
        Print("Error: ", DoubleToString(g_learningData[idx].actualErrorPercent, 3), "%");
        Print("Screenshot & Report saved");
        Print("========================================");
        
        // آپدیت CSV
        UpdateLearningCSVRow(idx);
        
        // آپدیت گزارش پترن
        UpdatePatternReport(idx, "REJECTED");
        
        // مهندسی معکوس
        PerformReverseEngineering(idx);
        
        // تحلیل و آپدیت وزن‌ها
        AnalyzeAndUpdateWeights();
        
    } else {
        // فرکانس تغییر نکرده - تایید
        // گرفتن اسکرین‌شات قبل از تایید
        TakePatternScreenshot(idx);
        
        // تایید پترن
        g_learningData[idx].feedbackReceived = true;
        g_learningData[idx].userApproved = true;
        g_learningData[idx].userSelectedFrequency = g_learningData[idx].suggestedFrequency;
        g_learningData[idx].userSelectedFreqIndex = g_learningData[idx].suggestedFreqIndex;
        g_learningData[idx].userSelectedStep = g_learningData[idx].targetStep;
        g_learningData[idx].actualErrorPercent = g_learningData[idx].errorPercent;
        
        Print("========================================");
        Print("✅ APPROVED (Key 5 pressed)");
        Print("========================================");
        Print("Pattern: ", g_learningData[idx].patternName);
        Print("Frequency: ", DoubleToString(g_learningData[idx].suggestedFrequency, 3), "%");
        Print("Step: ", g_learningData[idx].targetStep);
        Print("Screenshot & Report saved");
        Print("========================================");
        
        // آپدیت CSV
        UpdateLearningCSVRow(idx);
        
        // آپدیت گزارش پترن
        UpdatePatternReport(idx, "APPROVED");
        
        // تحلیل و آپدیت وزن‌ها
        AnalyzeAndUpdateWeights();
    }
    
    // ========================================
    // ⚠️ CRITICAL: State رو ریست میکنیم - دیگه نمیشه تغییر داد
    // Reset state - pattern is now finalized and cannot be changed
    // ========================================
    ResetSmartFeedbackState();
    
    Print("✅ Pattern finalized. Create new pattern to continue learning.");
}

//+------------------------------------------------------------------+
//| Auto-Reject Pending Pattern (Reverse Engineering)               |
//| رد خودکار پترن در انتظار (مهندسی معکوس)                         |
//| Analyzes which features should change to reach user's frequency |
//+------------------------------------------------------------------+
void AutoRejectPendingPattern()
{
    if(g_pendingPatternIndex < 0 || g_pendingPatternIndex >= g_learningDataCount) return;
    
    int idx = g_pendingPatternIndex;
    
    // ========================================
    // گرفتن اسکرین‌شات قبل از رد
    // Take screenshot before rejection
    // ========================================
    TakePatternScreenshot(idx);
    
    // رد پترن و ذخیره فرکانس جدید
    g_learningData[idx].feedbackReceived = true;
    g_learningData[idx].userApproved = false;
    g_learningData[idx].userSelectedFrequency = g_th3FrequencyOverride;
    g_learningData[idx].userSelectedFreqIndex = g_th3FrequencyIndex;
    
    // محاسبه گام واقعی که کاربر انتخاب کرد
    string patternName = g_learningData[idx].patternName;
    string lineAB = patternName + "_Line_AB";
    string lineBC = patternName + "_Line_BC";
    
    if(ObjectFind(0, lineAB) >= 0 && ObjectFind(0, lineBC) >= 0) {
        datetime tA = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 0);
        double pA = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 0);
        datetime tB = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 1);
        double pB = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 1);
        datetime tC = (datetime)ObjectGetInteger(0, lineBC, OBJPROP_TIME, 1);
        double pC = ObjectGetDouble(0, lineBC, OBJPROP_PRICE, 1);
        
        double AB_Distance = MathAbs(pB - pA);
        bool isBullish = (pB > pA);
        double baseUnit = AB_Distance * (g_th3FrequencyOverride / 100.0);
        
        // محاسبه D
        double pD = isBullish ? (pC + AB_Distance) : (pC - AB_Distance);
        
        // پیدا کردن نزدیک‌ترین Step
        int bestStep = 5;
        double minError = 1000000.0;
        
        for(int step = 1; step <= 10; step++) {
            double stepPrice = isBullish ? (pC + step * baseUnit) : (pC - step * baseUnit);
            double error = MathAbs(pD - stepPrice);
            
            if(error < minError) {
                minError = error;
                bestStep = step;
            }
        }
        
        g_learningData[idx].userSelectedStep = bestStep;
        g_learningData[idx].actualErrorPercent = (minError / AB_Distance) * 100.0;
    }
    
    Print("========================================");
    Print("❌ REJECTED (Frequency Changed)");
    Print("========================================");
    Print("Pattern: ", g_learningData[idx].patternName);
    Print("Original: ", DoubleToString(g_learningData[idx].suggestedFrequency, 3), "% → Step ", g_learningData[idx].targetStep);
    Print("User Changed: ", DoubleToString(g_learningData[idx].userSelectedFrequency, 3), "% → Step ", g_learningData[idx].userSelectedStep);
    Print("Error: ", DoubleToString(g_learningData[idx].actualErrorPercent, 3), "%");
    Print("Screenshot & Report saved");
    Print("========================================");
    
    // ========================================
    // مهندسی معکوس: تحلیل اینکه چه ویژگی‌هایی باید تغییر کنند
    // Reverse Engineering: Analyze which features should change
    // ========================================
    PerformReverseEngineering(idx);
    
    // آپدیت CSV
    UpdateLearningCSVRow(idx);
    
    // ========================================
    // آپدیت گزارش پترن با نتیجه نهایی
    // Update pattern report with final result
    // ========================================
    UpdatePatternReport(idx, "REJECTED");
    
    // تحلیل و آپدیت وزن‌ها (با تاکید بر مهندسی معکوس)
    // Analyze and update weights (emphasizing reverse engineering)
    AnalyzeAndUpdateWeights();
    
    // ریست حالت
    ResetSmartFeedbackState();
}

//+------------------------------------------------------------------+
//| Perform Reverse Engineering Analysis                             |
//| انجام تحلیل مهندسی معکوس                                          |
//| Determines which features should change to reach user's frequency|
//+------------------------------------------------------------------+
void PerformReverseEngineering(int patternIndex)
{
    if(patternIndex < 0 || patternIndex >= g_learningDataCount) return;
    
    PatternLearningData d = g_learningData[patternIndex];
    
    // محاسبه تفاوت فرکانس
    double freqDiff = d.userSelectedFrequency - d.suggestedFrequency;
    double freqDiffPercent = (d.suggestedFrequency > 0) ? 
                             (freqDiff / d.suggestedFrequency * 100.0) : 0;
    
    Print("========================================");
    Print("🔧 REVERSE ENGINEERING ANALYSIS");
    Print("========================================");
    Print("Frequency Difference: ", DoubleToString(freqDiff, 3), "% (", 
          DoubleToString(freqDiffPercent, 1), "%)");
    Print("");
    
    // ========================================
    // تحلیل: چه ویژگی‌هایی باید تغییر کنند تا به فرکانس کاربر برسیم؟
    // Analysis: Which features should change to reach user's frequency?
    // ========================================
    
    Print("FEATURE ANALYSIS:");
    Print("Current pattern features vs. what they should be:");
    Print("");
    
    // 1. تحلیل سرعت موج (Wave Speed)
    Print("1. WAVE SPEED:");
    Print("   Current AB Speed: ", DoubleToString(d.AB_Speed, 3), " pips/min");
    if(freqDiff > 0) {
        // کاربر فرکانس بالاتر خواست → موج باید سریع‌تر باشه
        double targetSpeed = d.AB_Speed * (1.0 + freqDiffPercent / 100.0);
        Print("   → Should be FASTER: ~", DoubleToString(targetSpeed, 3), " pips/min");
        Print("   → Increase: +", DoubleToString((targetSpeed - d.AB_Speed) / d.AB_Speed * 100, 1), "%");
    } else if(freqDiff < 0) {
        // کاربر فرکانس پایین‌تر خواست → موج باید کندتر باشه
        double targetSpeed = d.AB_Speed * (1.0 + freqDiffPercent / 100.0);
        Print("   → Should be SLOWER: ~", DoubleToString(targetSpeed, 3), " pips/min");
        Print("   → Decrease: ", DoubleToString((targetSpeed - d.AB_Speed) / d.AB_Speed * 100, 1), "%");
    }
    Print("");
    
    // 2. تحلیل زاویه Gann (Gann Angle)
    Print("2. GANN ANGLE:");
    Print("   Current AB Angle: ", DoubleToString(d.AB_Angle, 2), " degrees");
    if(freqDiff > 0) {
        double targetAngle = d.AB_Angle * (1.0 + freqDiffPercent / 200.0); // کمتر حساس
        Print("   → Should be STEEPER: ~", DoubleToString(targetAngle, 2), " degrees");
    } else if(freqDiff < 0) {
        double targetAngle = d.AB_Angle * (1.0 + freqDiffPercent / 200.0);
        Print("   → Should be FLATTER: ~", DoubleToString(targetAngle, 2), " degrees");
    }
    Print("");
    
    // 3. تحلیل Consolidation (انرژی جمع شده)
    Print("3. CONSOLIDATION FACTOR:");
    Print("   Current: ", DoubleToString(d.consolidationFactor * 100, 1), "%");
    if(freqDiff > 0 && d.consolidationFactor < 0.5) {
        // فرکانس بالاتر → consolidation بیشتر نیاز داره
        double targetConsolidation = d.consolidationFactor + (freqDiffPercent / 100.0 * 0.3);
        if(targetConsolidation > 1.0) targetConsolidation = 1.0;
        Print("   → Should be HIGHER: ~", DoubleToString(targetConsolidation * 100, 1), "%");
        Print("   → More energy buildup needed for higher frequency");
    } else if(freqDiff < 0 && d.consolidationFactor > 0.3) {
        // فرکانس پایین‌تر → consolidation کمتر
        double targetConsolidation = d.consolidationFactor + (freqDiffPercent / 100.0 * 0.3);
        if(targetConsolidation < 0) targetConsolidation = 0;
        Print("   → Should be LOWER: ~", DoubleToString(targetConsolidation * 100, 1), "%");
        Print("   → Less consolidation for lower frequency");
    } else {
        Print("   → Current level is appropriate");
    }
    Print("");
    
    // 4. تحلیل نسبت Fibonacci
    Print("4. FIBONACCI RATIOS:");
    Print("   Current AB/XA: ", DoubleToString(d.AB_XA_Ratio, 3));
    Print("   Current BC/AB: ", DoubleToString(d.BC_AB_Ratio, 3));
    
    // محاسبه نسبت ایده‌آل بر اساس فرکانس کاربر
    double idealAB_XA = 1.0 + (d.userSelectedFrequency / 100.0); // تقریبی
    Print("   → Ideal AB/XA for ", DoubleToString(d.userSelectedFrequency, 1), "%: ~", DoubleToString(idealAB_XA, 3));
    
    if(MathAbs(d.AB_XA_Ratio - idealAB_XA) > 0.2) {
        if(d.AB_XA_Ratio < idealAB_XA) {
            Print("   → AB should be LONGER relative to XA");
        } else {
            Print("   → AB should be SHORTER relative to XA");
        }
    } else {
        Print("   → Current ratio is close to ideal");
    }
    Print("");
    
    // 5. تحلیل تقارن زمانی (Time Symmetry)
    Print("5. TIME SYMMETRY:");
    Print("   Current: ", DoubleToString(d.timeSymmetry * 100, 1), "%");
    if(d.timeSymmetry < 0.7) {
        Print("   → Should be HIGHER for better prediction");
        Print("   → BC time should match AB time more closely");
    } else {
        Print("   → Good time symmetry");
    }
    Print("");
    
    // 6. تحلیل Step (گام هدف)
    Print("6. TARGET STEP:");
    Print("   System suggested: Step ", d.targetStep, " (", DoubleToString(d.suggestedFrequency, 3), "%)");
    Print("   User selected: Step ", d.userSelectedStep, " (", DoubleToString(d.userSelectedFrequency, 3), "%)");
    
    if(d.userSelectedStep != d.targetStep) {
        int stepDiff = d.userSelectedStep - d.targetStep;
        if(stepDiff > 0) {
            Print("   → User prefers LARGER steps (", stepDiff, " steps more)");
            Print("   → Pattern should show stronger momentum");
        } else {
            Print("   → User prefers SMALLER steps (", MathAbs(stepDiff), " steps less)");
            Print("   → Pattern should show more conservative movement");
        }
    } else {
        Print("   → Step selection matches (frequency adjustment only)");
    }
    Print("");
    
    // ========================================
    // خلاصه و توصیه‌ها
    // Summary & Recommendations
    // ========================================
    Print("SUMMARY & RECOMMENDATIONS:");
    Print("-------------------------");
    
    if(MathAbs(freqDiffPercent) < 5.0) {
        Print("✅ Minor adjustment - system was close");
        Print("   Fine-tune: Speed consistency and time symmetry");
    }
    else if(MathAbs(freqDiffPercent) < 15.0) {
        Print("⚠️ Moderate adjustment needed");
        Print("   Focus on: Wave speed and consolidation factor");
    }
    else {
        Print("❌ Major adjustment required");
        Print("   Review: All features - pattern type may be different");
    }
    
    Print("");
    Print("For similar patterns in the future:");
    if(freqDiff > 0) {
        Print("→ Look for: Faster waves, steeper angles, more consolidation");
        Print("→ Expect: Higher frequency (", DoubleToString(d.userSelectedFrequency, 1), "% range)");
    } else {
        Print("→ Look for: Slower waves, flatter angles, less consolidation");
        Print("→ Expect: Lower frequency (", DoubleToString(d.userSelectedFrequency, 1), "% range)");
    }
    
    Print("========================================");
}

//+------------------------------------------------------------------+
//| Generate Pattern Report (Individual File)                        |
//| تولید گزارش پترن (فایل جداگانه)                                  |
//| Creates a separate report file for each pattern                 |
//+------------------------------------------------------------------+
void GeneratePatternReport(PatternLearningData &data, int patternIndex, string patternFolder)
{
    // نام فایل گزارش در پوشه پترن
    // Report filename in pattern folder
    string filename = patternFolder + "\\report.txt";
    
    int handle = FileOpen(filename, FILE_WRITE|FILE_TXT|FILE_ANSI);
    if(handle == INVALID_HANDLE) {
        Print("❌ Failed to create pattern report");
        return;
    }
    
    // ========================================
    // HEADER
    // ========================================
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "PATTERN LEARNING REPORT\n");
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "Pattern ID: " + IntegerToString(patternIndex + 1) + "\n");
    FileWriteString(handle, "Pattern Name: " + data.patternName + "\n");
    FileWriteString(handle, "Timestamp: " + TimeToString(data.timestamp, TIME_DATE|TIME_SECONDS) + "\n");
    FileWriteString(handle, "Symbol: " + data.symbol + "\n");
    FileWriteString(handle, "Timeframe: " + IntegerToString(data.timeframe) + " minutes\n");
    FileWriteString(handle, "Screenshot: screenshot.gif (in same folder)\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // WAVE DATA
    // ========================================
    FileWriteString(handle, "WAVE DATA\n");
    FileWriteString(handle, "---------\n");
    FileWriteString(handle, "XA: " + DoubleToString(data.XA_Pips, 1) + " pips in " + IntegerToString(data.XA_Minutes) + " minutes\n");
    FileWriteString(handle, "AB: " + DoubleToString(data.AB_Pips, 1) + " pips in " + IntegerToString(data.AB_Minutes) + " minutes\n");
    FileWriteString(handle, "BC: " + DoubleToString(data.BC_Pips, 1) + " pips in " + IntegerToString(data.BC_Minutes) + " minutes\n");
    FileWriteString(handle, "AB Speed: " + DoubleToString(data.AB_Speed, 3) + " pips/min\n");
    FileWriteString(handle, "AB Angle: " + DoubleToString(data.AB_Angle, 2) + " degrees (Gann)\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // CALCULATED FEATURES
    // ========================================
    FileWriteString(handle, "CALCULATED FEATURES\n");
    FileWriteString(handle, "-------------------\n");
    FileWriteString(handle, "Speed Consistency: " + DoubleToString(data.speedConsistency * 100, 1) + "%\n");
    FileWriteString(handle, "AB/XA Ratio: " + DoubleToString(data.AB_XA_Ratio, 3) + " (Fibonacci)\n");
    FileWriteString(handle, "BC/AB Ratio: " + DoubleToString(data.BC_AB_Ratio, 3) + "\n");
    FileWriteString(handle, "Time Symmetry: " + DoubleToString(data.timeSymmetry * 100, 1) + "%\n");
    FileWriteString(handle, "Consolidation Factor: " + DoubleToString(data.consolidationFactor * 100, 1) + "%\n");
    FileWriteString(handle, "Required Rest Candles: " + IntegerToString(data.requiredRestCandles) + "\n");
    FileWriteString(handle, "Daily ATR: " + DoubleToString(data.dailyATR, 1) + " pips\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // SYSTEM SUGGESTION
    // ========================================
    FileWriteString(handle, "SYSTEM SUGGESTION\n");
    FileWriteString(handle, "-----------------\n");
    FileWriteString(handle, "Suggested Frequency: " + DoubleToString(data.suggestedFrequency, 3) + "%\n");
    FileWriteString(handle, "Frequency Index: " + IntegerToString(data.suggestedFreqIndex) + "\n");
    FileWriteString(handle, "Target Step: " + IntegerToString(data.targetStep) + "\n");
    FileWriteString(handle, "Error: " + DoubleToString(data.errorPercent, 3) + "%\n");
    FileWriteString(handle, "Total Score: " + DoubleToString(data.totalScore, 2) + "\n");
    FileWriteString(handle, "\n");
    
    // ========================================
    // CURRENT SYSTEM WEIGHTS (برای مهندسی معکوس)
    // ========================================
    FileWriteString(handle, "SYSTEM WEIGHTS (at time of suggestion)\n");
    FileWriteString(handle, "--------------------------------------\n");
    FileWriteString(handle, "Step Priority Weight: " + DoubleToString(g_weights.stepPriorityWeight, 4) + "\n");
    FileWriteString(handle, "Error Weight: " + DoubleToString(g_weights.errorWeight, 4) + "\n");
    FileWriteString(handle, "Speed Consistency Weight: " + DoubleToString(g_weights.speedConsistencyWeight, 4) + "\n");
    FileWriteString(handle, "Time Symmetry Weight: " + DoubleToString(g_weights.timeSymmetryWeight, 4) + "\n");
    FileWriteString(handle, "Fibonacci Weight: " + DoubleToString(g_weights.fibonacciWeight, 4) + "\n");
    FileWriteString(handle, "Freq Deviation Weight: " + DoubleToString(g_weights.freqDeviationWeight, 4) + "\n");
    FileWriteString(handle, "Consolidation Weight: " + DoubleToString(g_weights.consolidationWeight, 4) + "\n");
    FileWriteString(handle, "Step 5 Priority: " + DoubleToString(g_weights.step5Priority, 4) + "\n");
    FileWriteString(handle, "Step 3/7 Priority: " + DoubleToString(g_weights.step3_7Priority, 4) + "\n");
    FileWriteString(handle, "Step 1 Priority: " + DoubleToString(g_weights.step1Priority, 4) + "\n");
    FileWriteString(handle, "\n");
    FileWriteString(handle, "Learning Statistics:\n");
    FileWriteString(handle, "  Total Patterns: " + IntegerToString(g_weights.totalPatterns) + "\n");
    FileWriteString(handle, "  Approved: " + IntegerToString(g_weights.approvedPatterns) + "\n");
    FileWriteString(handle, "  Rejected: " + IntegerToString(g_weights.rejectedPatterns) + "\n");
    if(g_weights.totalPatterns > 0) {
        FileWriteString(handle, "  Accuracy: " + DoubleToString(100.0 * g_weights.approvedPatterns / g_weights.totalPatterns, 1) + "%\n");
    }
    FileWriteString(handle, "\n");
    
    // ========================================
    // USER FEEDBACK (will be updated later)
    // ========================================
    FileWriteString(handle, "USER FEEDBACK\n");
    FileWriteString(handle, "-------------\n");
    FileWriteString(handle, "Status: PENDING\n");
    FileWriteString(handle, "Waiting for user action...\n");
    FileWriteString(handle, "\n");
    
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "END OF INITIAL REPORT\n");
    FileWriteString(handle, "========================================\n");
    
    FileClose(handle);
    
    Print("📄 Pattern report created: ", filename);
}

//+------------------------------------------------------------------+
//| Update Pattern Report with Final Result                          |
//| آپدیت گزارش پترن با نتیجه نهایی                                   |
//+------------------------------------------------------------------+
void UpdatePatternReport(int patternIndex, string status)
{
    if(patternIndex < 0 || patternIndex >= g_learningDataCount) return;
    
    PatternLearningData d = g_learningData[patternIndex];
    
    // پیدا کردن فایل گزارش
    // Finding report file - must match GeneratePatternReport filename
    string timestamp = TimeToString(d.timestamp, TIME_DATE) + "_" + 
                       IntegerToString(TimeHour(d.timestamp)) + 
                       IntegerToString(TimeMinute(d.timestamp)) + 
                       IntegerToString(TimeSeconds(d.timestamp));
    StringReplace(timestamp, ".", "_");
    StringReplace(timestamp, ":", "_");
    StringReplace(timestamp, " ", "_");
    
    string patternFolder = REPORTS_FOLDER + "\\Pattern_" + 
                           IntegerToString(patternIndex + 1) + "_" + 
                           d.symbol + "_" + timestamp;
    
    string filename = patternFolder + "\\report.txt";
    
    // افزودن بخش آپدیت به انتهای فایل (نه جایگزینی)
    // Append update section to end of file (not replace)
    int handle = FileOpen(filename, FILE_READ|FILE_WRITE|FILE_TXT|FILE_ANSI);
    if(handle == INVALID_HANDLE) {
        Print("⚠️ Could not find pattern report to update");
        return;
    }
    
    // رفتن به انتهای فایل
    FileSeek(handle, 0, SEEK_END);
    
    // نوشتن بخش آپدیت به صورت جدا و واضح
    FileWriteString(handle, "\n");
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "USER FEEDBACK UPDATE\n");
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "Update Time: " + TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS) + "\n");
    FileWriteString(handle, "Status: " + status + "\n");
    FileWriteString(handle, "\n");
    
    if(status == "APPROVED") {
        FileWriteString(handle, "✅ USER APPROVED THE SUGGESTION\n");
        FileWriteString(handle, "--------------------------------\n");
        FileWriteString(handle, "The user accepted the system's suggested frequency without changes.\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "Final Frequency: " + DoubleToString(d.userSelectedFrequency, 3) + "%\n");
        FileWriteString(handle, "Final Frequency Index: " + IntegerToString(d.userSelectedFreqIndex) + "\n");
        FileWriteString(handle, "Final Step: " + IntegerToString(d.userSelectedStep) + "\n");
        FileWriteString(handle, "Final Error: " + DoubleToString(d.actualErrorPercent, 3) + "%\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "CONCLUSION: System suggestion was accurate.\n");
    }
    else if(status == "REJECTED") {
        FileWriteString(handle, "❌ USER CHANGED THE FREQUENCY\n");
        FileWriteString(handle, "------------------------------\n");
        FileWriteString(handle, "The user modified the frequency before approval.\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "COMPARISON:\n");
        FileWriteString(handle, "-----------\n");
        FileWriteString(handle, "System Suggested:\n");
        FileWriteString(handle, "  Frequency: " + DoubleToString(d.suggestedFrequency, 3) + "%\n");
        FileWriteString(handle, "  Frequency Index: " + IntegerToString(d.suggestedFreqIndex) + "\n");
        FileWriteString(handle, "  Target Step: " + IntegerToString(d.targetStep) + "\n");
        FileWriteString(handle, "  Error: " + DoubleToString(d.errorPercent, 3) + "%\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "User Selected:\n");
        FileWriteString(handle, "  Frequency: " + DoubleToString(d.userSelectedFrequency, 3) + "%\n");
        FileWriteString(handle, "  Frequency Index: " + IntegerToString(d.userSelectedFreqIndex) + "\n");
        FileWriteString(handle, "  Actual Step: " + IntegerToString(d.userSelectedStep) + "\n");
        FileWriteString(handle, "  Actual Error: " + DoubleToString(d.actualErrorPercent, 3) + "%\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "DIFFERENCE:\n");
        FileWriteString(handle, "-----------\n");
        FileWriteString(handle, "Frequency Difference: " + DoubleToString(d.userSelectedFrequency - d.suggestedFrequency, 3) + "%\n");
        FileWriteString(handle, "Step Difference: " + IntegerToString(d.userSelectedStep - d.targetStep) + "\n");
        FileWriteString(handle, "Error Improvement: " + DoubleToString(d.errorPercent - d.actualErrorPercent, 3) + "%\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "REVERSE ENGINEERING ANALYSIS:\n");
        FileWriteString(handle, "------------------------------\n");
        FileWriteString(handle, "The system will analyze which features/weights should be adjusted\n");
        FileWriteString(handle, "to reach the user's selected frequency in similar future patterns.\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "Key Questions for AI Analysis:\n");
        FileWriteString(handle, "1. Which wave features (speed, angle, ratios) correlate with this change?\n");
        FileWriteString(handle, "2. Should step priority weights be adjusted?\n");
        FileWriteString(handle, "3. Is consolidation factor more/less important than suggested?\n");
        FileWriteString(handle, "4. Should Fibonacci ratio weights change?\n");
        FileWriteString(handle, "\n");
        FileWriteString(handle, "CONCLUSION: System needs adjustment for similar patterns.\n");
    }
    
    FileWriteString(handle, "\n");
    FileWriteString(handle, "========================================\n");
    FileWriteString(handle, "END OF UPDATE\n");
    FileWriteString(handle, "========================================\n");
    
    FileClose(handle);
    
    Print("✅ Pattern report updated: ", filename);
}

//+------------------------------------------------------------------+
//| Detect New Pattern Creation (for auto-approve)                  |
//| تشخیص ایجاد پترن جدید (برای تایید خودکار)                       |
//| Call this when a new AB=CD pattern is created                   |
//+------------------------------------------------------------------+
void OnNewPatternCreated()
{
    // اگر پترن قبلی در انتظار بود، تایید خودکار
    if(g_waitingForFeedback && g_pendingPatternIndex >= 0) {
        AutoApprovePendingPattern();
    }
}

//+------------------------------------------------------------------+
//| Detect Pattern Deletion (for ignore)                            |
//| تشخیص حذف پترن (برای نادیده گرفتن)                              |
//| Call this when an AB=CD pattern is deleted                      |
//+------------------------------------------------------------------+
void OnPatternDeleted(string patternName)
{
    Print("========================================");
    Print("🗑️ PATTERN DELETION DETECTED");
    Print("========================================");
    Print("Deleted Pattern: ", patternName);
    Print("Current Pattern For Feedback: ", g_currentPatternForFeedback);
    Print("g_waitingForFeedback: ", g_waitingForFeedback);
    Print("g_pendingPatternIndex: ", g_pendingPatternIndex);
    
    // اگر پترن حذف شده همان پترن در انتظار است، نادیده بگیر
    if(g_waitingForFeedback && g_pendingPatternIndex >= 0) {
        // بررسی اینکه آیا این پترن همان پترن در انتظار است
        // Check if deleted pattern matches pending pattern
        if(g_pendingPatternIndex < g_learningDataCount) {
            string pendingPatternName = g_learningData[g_pendingPatternIndex].patternName;
            
            Print("Pending Pattern Name: ", pendingPatternName);
            
            // مقایسه نام پترن‌ها
            if(pendingPatternName == patternName || g_currentPatternForFeedback == patternName) {
                Print("✅ Match found - ignoring this pattern");
                Print("No feedback will be recorded");
                Print("========================================");
                
                // ریست حالت بدون ذخیره
                ResetSmartFeedbackState();
                return;
            }
        }
    }
    
    Print("⚠️ No match - pattern was not pending for feedback");
    Print("========================================");
}

//+------------------------------------------------------------------+
//| Reset Smart Feedback State                                       |
//| ریست حالت بازخورد هوشمند                                         |
//+------------------------------------------------------------------+
void ResetSmartFeedbackState()
{
    g_waitingForFeedback = false;
    g_pendingPatternIndex = -1;
    g_lastSuggestedFrequency = 0.0;
    g_lastSuggestedFreqIndex = 0;
    g_patternCreationTime = 0;
    g_currentPatternForFeedback = "";
    g_currentPatternIndex = -1;
}

//+------------------------------------------------------------------+
//| Cleanup Learning System                                          |
//| پاکسازی سیستم یادگیری                                            |
//+------------------------------------------------------------------+
void CleanupLearningSystem()
{
    // اگر پترن در انتظار هست، تایید خودکار قبل از خروج
    if(g_waitingForFeedback && g_pendingPatternIndex >= 0) {
        AutoApprovePendingPattern();
    }
    
    // حذف دکمه‌های بازخورد (اگر هنوز وجود دارند)
    HideFeedbackButtons();
    
    // ذخیره نهایی وزن‌ها
    SaveLearnedWeights();
    
    // تولید گزارش نهایی
    if(g_learningDataCount > 0) {
        GenerateLearningReport();
    }
    
    Print("🎓 Learning system cleaned up");
}

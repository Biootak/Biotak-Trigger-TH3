//+------------------------------------------------------------------+
//|                                           PersistentStorage.mqh |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "1.0"
#property strict

//+------------------------------------------------------------------+
//| Save custom price to file for persistence                        |
//+------------------------------------------------------------------+
bool SaveCustomPriceToFile(const string symbolName, const double customPrice)
{
    // Create a unique filename for this symbol
    string filename = "BiotakTH3_CustomPrice_" + symbolName + ".dat";
    
    // Open file for writing (binary mode + FILE_COMMON for persistence)
    // FILE_COMMON saves to Common folder - persists across terminal restarts
    int fileHandle = FileOpen(filename, FILE_WRITE|FILE_BIN|FILE_COMMON);
    
    if(fileHandle == INVALID_HANDLE)
    {
        Print("❌ Failed to save custom price to file. Error: ", GetLastError());
        return false;
    }
    
    // Write the custom price to file
    FileWriteDouble(fileHandle, customPrice);
    
    // Close file
    FileClose(fileHandle);
    
    Print("💾 Custom price saved to file: ", DoubleToString(customPrice, Digits));
    return true;
}

//+------------------------------------------------------------------+
//| Load custom price from file                                      |
//+------------------------------------------------------------------+
bool LoadCustomPriceFromFile(const string symbolName, double &customPrice)
{
    // Create a unique filename for this symbol
    string filename = "BiotakTH3_CustomPrice_" + symbolName + ".dat";
    
    // Check if file exists in common folder
    if(!FileIsExist(filename, FILE_COMMON))
    {
        Print("ℹ️ No saved custom price file found for ", symbolName);
        return false;
    }
    
    // Open file for reading (binary mode + FILE_COMMON)
    int fileHandle = FileOpen(filename, FILE_READ|FILE_BIN|FILE_COMMON);
    
    if(fileHandle == INVALID_HANDLE)
    {
        Print("❌ Failed to load custom price from file. Error: ", GetLastError());
        return false;
    }
    
    // Read the custom price from file
    customPrice = FileReadDouble(fileHandle);
    
    // Close file
    FileClose(fileHandle);
    
    // Validate the loaded price
    if(customPrice <= 0 || customPrice == EMPTY_VALUE)
    {
        Print("⚠️ Invalid custom price loaded from file: ", customPrice);
        return false;
    }
    
    Print("📂 Custom price loaded from file: ", DoubleToString(customPrice, Digits));
    return true;
}

//+------------------------------------------------------------------+
//| Delete custom price file                                         |
//+------------------------------------------------------------------+
bool DeleteCustomPriceFile(const string symbolName)
{
    string filename = "BiotakTH3_CustomPrice_" + symbolName + ".dat";
    
    // Check in common folder
    if(!FileIsExist(filename, FILE_COMMON))
    {
        return true; // File doesn't exist, nothing to delete
    }
    
    // Delete from common folder
    if(FileDelete(filename, FILE_COMMON))
    {
        Print("🗑️ Custom price file deleted for ", symbolName);
        return true;
    }
    else
    {
        Print("❌ Failed to delete custom price file. Error: ", GetLastError());
        return false;
    }
}

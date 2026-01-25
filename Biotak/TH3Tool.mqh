//+------------------------------------------------------------------+
//|                                                      TH3Tool.mqh |
//|                     TH3 Structure Tool (Proprietary Logic)       |
//+------------------------------------------------------------------+
#property strict

// Global state for TH3 Tool Drawing Mode
bool g_th3ToolEnabled = false; // Is the TH3 tool currently enabled/active?
bool g_isDrawingTH3 = false; // Is user in "drawing mode" (after pressing V)?
bool g_isDraggingTH3 = false; // Is user currently dragging the mouse (drawing the line)?
string g_currentDrawingObject = ""; // Name of the object currently being drawn
int g_th3DraggingHandle = -1; // -1: None, 0: Start Point, 1: End Point
string g_th3DraggingObject = ""; // Name of the object being modified

//+------------------------------------------------------------------+
//| Get Magnet Price (Snap to High/Low)                              |
//+------------------------------------------------------------------+
bool GetMagnetPrice(double x, double y, datetime &snapTime, double &snapPrice)
{
    int subWindow = 0;
    datetime time = 0;
    double price = 0;
    
    if(!ChartXYToTimePrice(0, (int)x, (int)y, subWindow, time, price)) return false;
    
    // Find nearest bar
    int bar = iBarShift(NULL, 0, time);
    if(bar < 0) return false;
    
    // Get High/Low of that bar
    double high = iHigh(NULL, 0, bar);
    double low = iLow(NULL, 0, bar);
    datetime barTime = iTime(NULL, 0, bar);
    
    // Convert bar points to XY
    int xH, yH, xL, yL;
    if(!ChartTimePriceToXY(0, 0, barTime, high, xH, yH)) return false;
    if(!ChartTimePriceToXY(0, 0, barTime, low, xL, yL)) return false;
    
    // Calculate distances
    double distH = MathSqrt(MathPow(x - xH, 2) + MathPow(y - yH, 2));
    double distL = MathSqrt(MathPow(x - xL, 2) + MathPow(y - yL, 2));
    
    double threshold = 20.0; // Snap radius in pixels
    
    if(distH < threshold && distH <= distL) {
        snapTime = barTime;
        snapPrice = high;
        return true;
    }
    else if(distL < threshold && distL < distH) {
        snapTime = barTime;
        snapPrice = low;
        return true;
    }
    
    // Default to mouse position if no snap
    snapTime = time;
    snapPrice = price;
    return false;
}

//+------------------------------------------------------------------+
//| Update TH3 Pip Range Text                                        |
//+------------------------------------------------------------------+
void UpdateTH3PipRange(string mainObjName, datetime t1, double p1, datetime t2, double p2)
{
    string objName = mainObjName + "_Text";
    
    // Visibility Logic: Show only if Selected OR Creating (Dragging)
    bool isSelected = ObjectGetInteger(0, mainObjName, OBJPROP_SELECTED);
    
    // Also check if we are in the middle of drawing THIS object
    bool isCreatingThis = (g_isDrawingTH3 && mainObjName == g_currentDrawingObject);
    
    if(!isSelected && !isCreatingThis)
    {
        if(ObjectFind(0, objName) >= 0) ObjectDelete(0, objName);
        return;
    }

    // Calculate Pips
    double diff = MathAbs(p1 - p2);
    double pips = diff / Point;
    if(Digits == 3 || Digits == 5) pips /= 10.0;
    
    // Position: At Point 2 (End Point)
    ENUM_ANCHOR_POINT anchor;
    if(p2 >= p1) {
        anchor = ANCHOR_LEFT_LOWER; 
        if(t2 < t1) anchor = ANCHOR_RIGHT_LOWER;
    } else {
        anchor = ANCHOR_LEFT_UPPER;
        if(t2 < t1) anchor = ANCHOR_RIGHT_UPPER;
    }
    
    if(ObjectFind(0, objName) < 0)
    {
        ObjectCreate(0, objName, OBJ_TEXT, 0, t2, p2);
        ObjectSetInteger(0, objName, OBJPROP_COLOR, inpTH3PipTextColor);
        ObjectSetInteger(0, objName, OBJPROP_FONTSIZE, 10);
        ObjectSetInteger(0, objName, OBJPROP_ANCHOR, anchor);
        ObjectSetInteger(0, objName, OBJPROP_HIDDEN, false);
        ObjectSetInteger(0, objName, OBJPROP_SELECTABLE, false); 
    }
    else
    {
        ObjectMove(0, objName, 0, t2, p2);
        ObjectSetInteger(0, objName, OBJPROP_ANCHOR, anchor);
    }
    
    string text = StringFormat("%.1f Pips", pips);
    ObjectSetString(0, objName, OBJPROP_TEXT, text);
}

//+------------------------------------------------------------------+
//| Clear all TH3 Tool objects                                       |
//+------------------------------------------------------------------+
void ClearTH3Tool()
{
    // Deletes ALL TH3 objects
    ObjectsDeleteAll(0, "TH3_Structure_");
    
    g_isDrawingTH3 = false;
    g_isDraggingTH3 = false;
    g_currentDrawingObject = "";
    ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false); 
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Initialize TH3 Object                                            |
//+------------------------------------------------------------------+
void InitializeTH3Object(string name, datetime time, double price)
{
    if(!inpEnableTH3Tool) return;
    
    ObjectCreate(0, name, OBJ_FIBO, 0, time, price, time, price);
    
    // Configure Appearance
    ObjectSetInteger(0, name, OBJPROP_COLOR, inpTH3LevelColor);
    ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DOT);
    ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
    
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
    ObjectSetInteger(0, name, OBJPROP_SELECTED, true);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, false);
    
    // Configure Levels - Basic (0 and 100 only)
    double ratio[] = {0.0, 1.0};
    string levelNames[] = {"0.0%", "100.0%"};
    
    ObjectSetInteger(0, name, OBJPROP_LEVELS, ArraySize(ratio));
    ObjectSetInteger(0, name, OBJPROP_LEVELCOLOR, inpTH3LevelColor);
    ObjectSetInteger(0, name, OBJPROP_LEVELSTYLE, inpTH3LevelStyle);
    ObjectSetInteger(0, name, OBJPROP_LEVELWIDTH, inpTH3LevelWidth);
    
    for(int i = 0; i < ArraySize(ratio); i++)
    {
        ObjectSetDouble(0, name, OBJPROP_LEVELVALUE, i, ratio[i]);
        if(inpShowTH3Labels)
            ObjectSetString(0, name, OBJPROP_LEVELTEXT, i, levelNames[i] + "  %$"); 
        else
            ObjectSetString(0, name, OBJPROP_LEVELTEXT, i, "");
    }
    
    ChartRedraw();
    UpdateTH3PipRange(name, time, price, time, price);
}

//+------------------------------------------------------------------+
//| Cleanup Orphaned TH3 Labels                                      |
//+------------------------------------------------------------------+
void CleanupOrphanedTH3Labels()
{
    // Scan all objects to find orphaned labels
    int total = ObjectsTotal(0, -1, -1);
    for(int i = total - 1; i >= 0; i--)
    {
        string name = ObjectName(0, i, -1, -1);
        
        // Identify potential TH3 text labels
        if(StringFind(name, "TH3_Structure_") == 0 && StringFind(name, "_Text") > 0)
        {
            // Extract parent name (remove "_Text")
            string parentName = StringSubstr(name, 0, StringLen(name) - 5);
            
            // Check if parent object exists
            if(ObjectFind(0, parentName) < 0)
            {
                // Parent is gone, delete the orphan label
                ObjectDelete(0, name);
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Handle TH3 Mouse Events                                          |
//+------------------------------------------------------------------+
void OnTH3MouseEvent(int id, long lparam, double dparam, string sparam)
{
    // Robust Cleanup (Event-Based, No Polling Overhead)
    if(id == CHARTEVENT_OBJECT_DELETE)
    {
        // Check if the deleted object is a TH3 Structure
        if(StringFind(sparam, "TH3_Structure_") == 0)
        {
            // Construct the corresponding text label name
            string textName = sparam + "_Text";
            
            // Blindly try to delete it (O(1) operation)
            // No need to check ObjectFind first, which can be slow or flaky
            ObjectDelete(0, textName);
            
            // Force redraw to update UI immediately
            ChartRedraw();
        }
        return;
    }
    
    // Cleanup on Click (Fallback for rare edge cases, still O(N) but rare)
    if(id == CHARTEVENT_OBJECT_CLICK)
    {
         // Optional: Only run this if we suspect orphans? 
         // For now, let's keep it minimal or remove it to save perf.
         // Actually, let's just do a quick check if the clicked object is a TH3 text without parent.
         if(StringFind(sparam, "_Text") > 0 && StringFind(sparam, "TH3_Structure_") == 0)
         {
             string parentName = StringSubstr(sparam, 0, StringLen(sparam) - 5);
             if(ObjectFind(0, parentName) < 0) {
                 ObjectDelete(0, sparam);
                 ChartRedraw();
             }
         }
    }

    // 0. Handle Selection Change (Click)
    if(id == CHARTEVENT_OBJECT_CLICK)
    {
        if(StringFind(sparam, "TH3_Structure_") == 0)
        {
             bool isSelected = ObjectGetInteger(0, sparam, OBJPROP_SELECTED);
             
             if(isSelected || g_isDrawingTH3)
                 ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
             
             // Update Pip Range visibility
             datetime t1 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 0);
             double p1 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 0);
             datetime t2 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 1);
             double p2 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 1);
             UpdateTH3PipRange(sparam, t1, p1, t2, p2);
             ChartRedraw();
        }
    }

    // 1. Handle Object Drag (Native)
    if(id == CHARTEVENT_OBJECT_DRAG && StringFind(sparam, "TH3_Structure_") == 0)
    {
        datetime t1 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 0);
        double p1 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 0);
        datetime t2 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 1);
        double p2 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 1);
        UpdateTH3PipRange(sparam, t1, p1, t2, p2);
        ChartRedraw();
        return;
    }

    // 2. Continuous Tracking (Modification & Creation)
    if(id == CHARTEVENT_MOUSE_MOVE)
    {
        int mouseState = (int)StringToInteger(sparam);
        bool leftButtonDown = (mouseState & 1) == 1;
        bool ctrlPressed = (mouseState & 8) == 8; // Check if Ctrl is pressed
        double mx = (double)lparam;
        double my = (double)dparam;

        // A. Modification Logic (Dragging existing object handles)
        if(!g_isDrawingTH3 && leftButtonDown)
        {
             // If we haven't identified what we are dragging yet
             if(g_th3DraggingObject == "")
             {
                 // Find selected TH3 objects and check handles
                 // Iterate backwards is safer but slow. 
                 // Optimization: Only check if we are close to a handle?
                 // For now, let's just check the last created/modified one if possible?
                 // Or better: Iterate all objects starting with prefix.
                 
                 int total = ObjectsTotal(0, -1, -1);
                 for(int i = total-1; i >= 0; i--)
                 {
                     string name = ObjectName(0, i, -1, -1);
                     if(StringFind(name, "TH3_Structure_") != 0) continue;
                     if(!ObjectGetInteger(0, name, OBJPROP_SELECTED)) continue;
                     
                     datetime t1 = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
                     double p1 = ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
                     datetime t2 = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 1);
                     double p2 = ObjectGetDouble(0, name, OBJPROP_PRICE, 1);
                     
                     int x1, y1, x2, y2;
                     ChartTimePriceToXY(0, 0, t1, p1, x1, y1);
                     ChartTimePriceToXY(0, 0, t2, p2, x2, y2);
                     
                     if(MathSqrt(MathPow(mx - x1, 2) + MathPow(my - y1, 2)) < 30) {
                         g_th3DraggingObject = name;
                         g_th3DraggingHandle = 0;
                         break;
                     }
                     if(MathSqrt(MathPow(mx - x2, 2) + MathPow(my - y2, 2)) < 30) {
                         g_th3DraggingObject = name;
                         g_th3DraggingHandle = 1;
                         break;
                     }
                 }
             }
             
             // If we are dragging a handle
             if(g_th3DraggingObject != "" && g_th3DraggingHandle != -1)
             {
                 datetime snapT = 0;
                 double snapP = 0.0;
                 bool snapped = false;
                 if(!ctrlPressed) snapped = GetMagnetPrice(mx, my, snapT, snapP);
                 
                 // If not snapped, use raw mouse conversion
                 if(!snapped) {
                     int sub;
                     ChartXYToTimePrice(0, (int)mx, (int)my, sub, snapT, snapP);
                 }
                 
                 if(g_th3DraggingHandle == 0) ObjectMove(0, g_th3DraggingObject, 0, snapT, snapP);
                 else ObjectMove(0, g_th3DraggingObject, 1, snapT, snapP);
                 
                 // Update Pip Range
                 datetime t1 = (datetime)ObjectGetInteger(0, g_th3DraggingObject, OBJPROP_TIME, 0);
                 double p1 = ObjectGetDouble(0, g_th3DraggingObject, OBJPROP_PRICE, 0);
                 datetime t2 = (datetime)ObjectGetInteger(0, g_th3DraggingObject, OBJPROP_TIME, 1);
                 double p2 = ObjectGetDouble(0, g_th3DraggingObject, OBJPROP_PRICE, 1);
                 UpdateTH3PipRange(g_th3DraggingObject, t1, p1, t2, p2);
                 
                 ChartRedraw();
             }
        }
        else if(!leftButtonDown)
        {
            g_th3DraggingObject = "";
            g_th3DraggingHandle = -1;
        }
        
        // B. Creation Logic
        if(g_isDrawingTH3)
        {
            // 1. Start Drawing (First Click)
            if(leftButtonDown && !g_isDraggingTH3)
            {
                datetime snapT = 0;
                double snapP = 0.0;
                bool snapped = false;
                if(!ctrlPressed) snapped = GetMagnetPrice(mx, my, snapT, snapP);

                if(!snapped) {
                    int sub;
                    ChartXYToTimePrice(0, (int)mx, (int)my, sub, snapT, snapP);
                }
                
                // Create unique name
                g_currentDrawingObject = "TH3_Structure_" + IntegerToString((long)GetTickCount());
                
                InitializeTH3Object(g_currentDrawingObject, snapT, snapP);
                g_isDraggingTH3 = true;
            }
            // 2. Dragging (While holding button)
            else if(leftButtonDown && g_isDraggingTH3)
            {
                datetime snapT = 0;
                double snapP = 0.0;
                bool snapped = false;
                if(!ctrlPressed) snapped = GetMagnetPrice(mx, my, snapT, snapP);

                if(!snapped) {
                    int sub;
                    ChartXYToTimePrice(0, (int)mx, (int)my, sub, snapT, snapP);
                }
                
                ObjectMove(0, g_currentDrawingObject, 1, snapT, snapP);
                
                datetime tStart = (datetime)ObjectGetInteger(0, g_currentDrawingObject, OBJPROP_TIME, 0);
                double pStart = ObjectGetDouble(0, g_currentDrawingObject, OBJPROP_PRICE, 0);
                UpdateTH3PipRange(g_currentDrawingObject, tStart, pStart, snapT, snapP);
                ChartRedraw();
            }
            // 3. Finish Drawing (Release)
            else if(!leftButtonDown && g_isDraggingTH3)
            {
                g_isDrawingTH3 = false;
                g_isDraggingTH3 = false;
                g_currentDrawingObject = "";
                
                // Keep Mouse Move active if user wants to modify immediately? 
                // No, standard behavior is stop tracking until selected.
                ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
                ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
                
                // Status Update
                string labelName = "TH3_Status_Label";
                if(ObjectFind(0, labelName) >= 0) {
                    ObjectSetString(0, labelName, OBJPROP_TEXT, "TH3 Tool: Created");
                    EventSetTimer(2);
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Toggle TH3 Tool visibility                                       |
//+------------------------------------------------------------------+
void ToggleTH3Tool()
{
    if(!inpEnableTH3Tool) return;
    
    string labelName = "TH3_Status_Label";

    // 1. If currently drawing, Cancel Drawing
    if(g_isDrawingTH3)
    {
        g_isDrawingTH3 = false;
        g_isDraggingTH3 = false;
        ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
        ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
        
        // Remove partial object if exists
        if(g_currentDrawingObject != "" && ObjectFind(0, g_currentDrawingObject) >= 0) {
            ObjectDelete(0, g_currentDrawingObject);
            ObjectDelete(0, g_currentDrawingObject + "_Text");
        }
        g_currentDrawingObject = "";
        
        ObjectCreate(0, labelName, OBJ_LABEL, 0, 0, 0);
        ObjectSetString(0, labelName, OBJPROP_TEXT, "TH3 Tool: Canceled");
        ObjectSetInteger(0, labelName, OBJPROP_COLOR, inpLabelTextColor);
        ObjectSetInteger(0, labelName, OBJPROP_XDISTANCE, 20);
        ObjectSetInteger(0, labelName, OBJPROP_YDISTANCE, 20);
        ObjectSetInteger(0, labelName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
        ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 12);
        EventSetTimer(2);
        ChartRedraw();
        return;
    }
    
    // 2. Start Creation Mode (Always, unless user wants to clear)
    // NOTE: Previous logic toggled OFF. Now we just enter creation mode.
    // User can delete objects manually.
    
    g_th3ToolEnabled = true;
    g_isDrawingTH3 = true;
    g_isDraggingTH3 = false;
    
    ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
    ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
    
    ObjectCreate(0, labelName, OBJ_LABEL, 0, 0, 0);
    ObjectSetString(0, labelName, OBJPROP_TEXT, "TH3 Tool: Magnet ON - Click & Drag");
    ObjectSetInteger(0, labelName, OBJPROP_COLOR, inpLabelTextColor);
    ObjectSetInteger(0, labelName, OBJPROP_XDISTANCE, 20);
    ObjectSetInteger(0, labelName, OBJPROP_YDISTANCE, 20);
    ObjectSetInteger(0, labelName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 12);
}


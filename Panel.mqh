#ifndef __MMEA_PANEL_MQH__
#define __MMEA_PANEL_MQH__
#include "Config.mqh"
#include "TradeSetup.mqh"

//====================================================================
// Panel
//====================================================================
class CMMPanel
{
 private:
   int m_width, m_height,
       m_gap, m_mini_gap, m_tiny_gap,
       m_width_quarter, m_width_half,
       m_height_fifth,
       m_x_0, m_y_0,
       r1_x, r2_x, r3_x, r4_x,
       r1_y, r2_y, r3_y, r4_y, r5_y;

   int Scale(const int value) const
   {
      return (int)MathRound(value * InpUIScale);
   }
   ENUM_BASE_CORNER BaseCorner() const
   {
      switch (InpPanelCorner)
      {
      case MMEA_PANEL_UPPER_LEFT:
         return CORNER_LEFT_UPPER;
      case MMEA_PANEL_UPPER_RIGHT:
         return CORNER_RIGHT_UPPER;
      case MMEA_PANEL_LOWER_LEFT:
         return CORNER_LEFT_LOWER;
      case MMEA_PANEL_LOWER_RIGHT:
         return CORNER_RIGHT_LOWER;
      }
      return CORNER_LEFT_UPPER;
   }
   int X(const int value) const
   {
      if (InpPanelCorner == MMEA_PANEL_UPPER_RIGHT || InpPanelCorner == MMEA_PANEL_LOWER_RIGHT)
      {
         return Scale(m_x_0 - value);
      }
      return Scale(m_x_0 + value);
   }
   int Y(const int value) const
   {
      if (InpPanelCorner == MMEA_PANEL_LOWER_LEFT || InpPanelCorner == MMEA_PANEL_LOWER_RIGHT)
      {
         return Scale(m_y_0 - value);
      }
      return Scale(m_y_0 + value);
   }
   void ApplyPosition(const string name,
                      const int x,
                      const int y)
   {
      ObjectSetInteger(0, name, OBJPROP_CORNER, BaseCorner());
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, X(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Y(y));
   }
   void CreateLabel(const string name,
                    const string text,
                    const int x,
                    const int y,
                    const int fontSize = 9)
   {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ApplyPosition(name, x, y);
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpPanelTextColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(fontSize));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   void CreateSectionLine(const string name,
                          const int x,
                          const int y,
                          const int width,
                          const color lineColor = clrDimGray)
   {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ApplyPosition(name, x, y);
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(1));
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, lineColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, lineColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_SUNKEN);
      // ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 1);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 100);
   }
   void CreateButton(const string name,
                     const string text,
                     const string tooltip,
                     const int x,
                     const int y,
                     const int width,
                     const int height)
   {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
      ApplyPosition(name, x, y);
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(height));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpButtonTextColor);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpButtonBackgroundColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(9));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 50);
   }
   void CreateEdit(const string name,
                   const string text,
                   const int x,
                   const int y,
                   const int width,
                   const int height)
   {
      ObjectCreate(0, name, OBJ_EDIT, 0, 0, 0);
      ApplyPosition(name, x, y);
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(height));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpEditTextColor);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpEditBackgroundColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(9));
      ObjectSetInteger(0, name, OBJPROP_ALIGN, ALIGN_CENTER);
      //--------------------------------------------------------------
      // Editable
      //--------------------------------------------------------------
      ObjectSetInteger(0, name, OBJPROP_READONLY, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 100);
   }

 public:
   CMMPanel()
   {
      m_width = 200;
      m_height = 130;

      m_gap = (int)MathFloor((double)m_width * 0.05);
      m_mini_gap = (int)MathFloor((double)m_width * 0.02);
      m_tiny_gap = (int)MathFloor((double)m_width * 0.01);

      m_x_0 = m_gap;
      m_y_0 = m_gap;

      m_width_quarter = (int)MathFloor((m_width - 3 * m_mini_gap - 2 * m_gap) / 4);
      m_width_half = m_width_quarter * 2 + m_mini_gap;

      m_height_fifth = (int)MathFloor((m_height - m_mini_gap - 3 * m_gap - 3 * m_tiny_gap - MathCeil(Scale(1))) / 4.5);

      r1_x = m_gap;
      r2_x = r1_x + m_mini_gap + m_width_quarter;
      r3_x = r2_x + m_mini_gap + m_width_quarter;
      r4_x = r3_x + m_mini_gap + m_width_quarter;

      r1_y = m_gap;
      r2_y = r1_y + m_gap + m_height_fifth;
      r3_y = r2_y + m_mini_gap + m_height_fifth;
      r4_y = r3_y + m_gap + m_height_fifth;
      r5_y = r4_y + 2 * m_tiny_gap + m_height_fifth;
   }
   void Create(const ENUM_MMEA_RISK_TYPE riskType, const string risk, const double rr)
   {
      Destroy();
      if (InpPanelCorner == MMEA_PANEL_UPPER_RIGHT || InpPanelCorner == MMEA_PANEL_LOWER_RIGHT)
         m_x_0 = m_gap + m_width;
      if (InpPanelCorner == MMEA_PANEL_LOWER_RIGHT || InpPanelCorner == MMEA_PANEL_LOWER_LEFT)
         m_y_0 = m_gap + m_height;
      //--------------------------------------------------------------
      // Background
      //--------------------------------------------------------------
      ObjectCreate(0, MMEA_PANEL, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ApplyPosition(MMEA_PANEL, 0, 0);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_XSIZE, Scale(m_width));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_YSIZE, Scale(m_height));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_BGCOLOR, InpPanelBackgroundColor);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_ZORDER, 0);
      //--------------------------------------------------------------
      // Risk
      //--------------------------------------------------------------
      CreateLabel(MMEA_RISK_LABEL, riskType == MMEA_RISK_LOTS ? "Risk L" : (riskType == MMEA_RISK_AMOUNT ? "Risk $" : "Risk %"), r1_x, r1_y + m_tiny_gap);
      ObjectSetInteger(0, MMEA_RISK_LABEL, OBJPROP_SELECTABLE, true);
      ObjectSetInteger(0, MMEA_RISK_LABEL, OBJPROP_ZORDER, 101);
      ObjectSetString(0, MMEA_RISK_LABEL, OBJPROP_TOOLTIP, "Click to cycle risk mode. Amount uses account currency.");
      CreateEdit(MMEA_RISK_EDIT, risk, r2_x, r1_y, m_width_quarter, m_height_fifth);
      //--------------------------------------------------------------
      // TP R:R
      //--------------------------------------------------------------
      CreateLabel(MMEA_RR_LABEL, "R:R:", r3_x + m_mini_gap, r1_y + m_tiny_gap);
      CreateEdit(MMEA_RR_EDIT, DoubleToString(rr, 2), r4_x, r1_y, m_width_quarter, m_height_fifth);
      //--------------------------------------------------------------
      // Buttons
      //--------------------------------------------------------------
      CreateButton(MMEA_SL_BUTTON, "SL", InpEnableShortcuts ? "Create/remove Stop Loss [S]" : "Create/remove Stop Loss", r1_x, r2_y, m_width_quarter, m_height_fifth);
      CreateButton(MMEA_ENTRY_BUTTON, "ENT", InpEnableShortcuts ? "Create/remove Entry [E]" : "Create/remove Entry", r2_x, r2_y, m_width_quarter, m_height_fifth);
      CreateButton(MMEA_EXECUTE_BUTTON, "WAITING", InpEnableShortcuts ? "Execute prepared setup [Shift+X]" : "Execute prepared setup", r3_x, r2_y, m_width_half, m_height_fifth);
      //--------------------------------------------------------------
      // Management
      //--------------------------------------------------------------
      CreateButton(MMEA_CLEAN_BUTTON, "CLR", InpEnableShortcuts ? "Clear SL and Entry lines [C]" : "Clear SL and Entry lines", r1_x, r3_y, m_width_quarter, m_height_fifth);
      CreateButton(MMEA_CLOSE_PEND_BUTTON, "DEL", InpEnableShortcuts ? "Delete matching pending orders [D]" : "Delete matching pending orders", r2_x, r3_y, m_width_quarter, m_height_fifth);
      CreateButton(MMEA_CLOSE_POS_BUTTON, "CLS", InpEnableShortcuts ? "Close matching positions [Shift+Q]" : "Close matching positions", r3_x, r3_y, m_width_quarter, m_height_fifth);
      CreateButton(MMEA_CLOSE_HALF_POS_BUTTON, "HLF", InpEnableShortcuts ? "Close approximately half [Ctrl+Shift+Q]" : "Close approximately half", r4_x, r3_y, m_width_quarter, m_height_fifth);
      //--------------------------------------------------------------
      // Information
      //--------------------------------------------------------------
      CreateLabel(MMEA_LOTS_INFO, "Lots: -", r1_x, r4_y);
      CreateLabel(MMEA_SPREAD_INFO, "Sprd: -", r3_x, r4_y);
      //--------------------------------------------------------------
      // Footer
      //--------------------------------------------------------------
      CreateSectionLine(MMEA_SECTION_LINE, 0, r5_y - m_tiny_gap, m_width, InpButtonBackgroundColor);
      CreateLabel(MMEA_TITLE, "MMEA", r4_x, r5_y, 8);
      CreateLabel(MMEA_STATUS_INFO, "Ready.", r1_x, r5_y, 8);
      ChartRedraw(0);
   }
   //=================================================================
   // Risk mode label
   //=================================================================
   void SetRiskType(const ENUM_MMEA_RISK_TYPE riskType)
   {
      if (ObjectFind(0, MMEA_RISK_LABEL) < 0)
         return;
      string label = riskType == MMEA_RISK_LOTS ? "Risk L" : (riskType == MMEA_RISK_AMOUNT ? "Risk $" : "Risk %");
      ObjectSetString(0, MMEA_RISK_LABEL, OBJPROP_TEXT, label);
      ChartRedraw(0);
   }
   //=================================================================
   // Edit value
   //=================================================================
   void SetEditValue(const string name, const string value)
   {
      if (ObjectFind(0, name) < 0)
         return;
      ObjectSetString(0, name, OBJPROP_TEXT, value);
   }
   string GetEditValue(const string name) const
   {
      if (ObjectFind(0, name) < 0)
         return "";
      return ObjectGetString(0, name, OBJPROP_TEXT);
   }
   //=================================================================
   // Dynamic Execute button
   //=================================================================
   void SetExecuteText(const string text)
   {
      if (ObjectFind(0, MMEA_EXECUTE_BUTTON) < 0)
      {
         return;
      }
      ObjectSetString(0, MMEA_EXECUTE_BUTTON, OBJPROP_TEXT, text);
      ObjectSetString(0, MMEA_EXECUTE_BUTTON, OBJPROP_TOOLTIP, InpEnableShortcuts ? text + " [Shift+X]" : text);
   }
   //=================================================================
   // Generic info
   //=================================================================
   void SetInfo(const string name,
                const string text)
   {
      if (ObjectFind(0, name) >= 0)
      {
         ObjectSetString(0, name, OBJPROP_TEXT, text);
      }
   }
   //=================================================================
   // Update panel
   //=================================================================
   void Update(const CMMTradeSetup &setup,
               const string status)
   {
      //--------------------------------------------------------------
      // Lots
      //--------------------------------------------------------------
      string lotsText = "Lots: ";
      if (setup.Lots > 0.0)
      {
         lotsText += DoubleToString(setup.Lots, 2);
      }
      else
      {
         lotsText += "-";
      }
      SetInfo(MMEA_LOTS_INFO, lotsText);
      //--------------------------------------------------------------
      // Spread
      //--------------------------------------------------------------
      SetInfo(MMEA_SPREAD_INFO, "Sprd: " + DoubleToString(setup.SpreadPoints, 1) + " pts");
      //--------------------------------------------------------------
      // Execute button
      //--------------------------------------------------------------
      string executeText = "WAITING";
      switch (setup.OrderType)
      {
      case ORDER_TYPE_BUY:
         executeText = "BUY";
         break;
      case ORDER_TYPE_SELL:
         executeText = "SELL";
         break;
      case ORDER_TYPE_BUY_LIMIT:
         executeText = "BUY LIMIT";
         break;
      case ORDER_TYPE_SELL_LIMIT:
         executeText = "SELL LIMIT";
         break;
      case ORDER_TYPE_BUY_STOP:
         executeText = "BUY STOP";
         break;
      case ORDER_TYPE_SELL_STOP:
         executeText = "SELL STOP";
         break;
      default:
         executeText = "WAITING";
         break;
      }
      SetExecuteText(executeText);
      //--------------------------------------------------------------
      // Status
      //--------------------------------------------------------------
      SetInfo(MMEA_STATUS_INFO, status);
      ChartRedraw(0);
   }
   //=================================================================
   // Destroy
   //=================================================================
   void Destroy()
   {
      string objects[] = {
          MMEA_PANEL,
          MMEA_TITLE,
          MMEA_RISK_LABEL,
          MMEA_RISK_EDIT,
          MMEA_RR_LABEL,
          MMEA_RR_EDIT,
          MMEA_SL_BUTTON,
          MMEA_ENTRY_BUTTON,
          MMEA_EXECUTE_BUTTON,
          MMEA_CLEAN_BUTTON,
          MMEA_CLOSE_POS_BUTTON,
          MMEA_CLOSE_HALF_POS_BUTTON,
          MMEA_CLOSE_PEND_BUTTON,
          MMEA_LOTS_INFO,
          MMEA_SPREAD_INFO,
          MMEA_STATUS_INFO,
          MMEA_SECTION_LINE};
      int count = ArraySize(objects);
      for (int i = 0; i < count; i++)
      {
         ObjectDelete(0, objects[i]);
      }
      ChartRedraw(0);
   }
};
#endif
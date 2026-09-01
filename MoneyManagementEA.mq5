//+------------------------------------------------------------------+
//|                                         MoneyManagementEA.mq5     |
//|                        Risk-Based Manual Order Manager for MT5    |
//+------------------------------------------------------------------+
#property strict
#property version "1.00"
#property description "Manual risk-based market and pending order manager."
#include <Trade/Trade.mqh>

//====================================================================
// INPUTS
//====================================================================
enum ENUM_MMEA_SPREAD_MODE
{
   MMEA_SPREAD_IGNORE = 0,
   MMEA_SPREAD_MANUAL = 1,
   MMEA_SPREAD_AUTO = 2
};
input group "========== Trading ==========";
input ulong InpMagicNumber = 26090101;
input int InpDeviationPoints = 20;
input group "========== Spread ==========";
input ENUM_MMEA_SPREAD_MODE InpSpreadMode = MMEA_SPREAD_AUTO;
input double InpManualSpreadPoints = 0.0;
input group "========== Pending Orders ==========";
input bool InpExecuteInstantIfEntryTooClose = true;
input group "========== Lines ==========";
input color InpSLColor = clrRed;
input color InpEntryColor = clrDodgerBlue;
input int InpLineWidth = 2;
input ENUM_LINE_STYLE InpLineStyle = STYLE_SOLID;
input group "========== Panel ==========";
input double InpUIScale = 1.0;
input color InpPanelBackgroundColor = clrBlack;
input color InpPanelBorderColor = clrDimGray;
input color InpPanelTextColor = clrWhite;
input color InpButtonBackgroundColor = clrDimGray;
input color InpButtonTextColor = clrWhite;
input color InpEditBackgroundColor = clrWhite;
input color InpEditTextColor = clrBlack;
//====================================================================
// OBJECT NAMES
//====================================================================
#define MMEA_PREFIX "MMEA_"
#define MMEA_PANEL MMEA_PREFIX "PANEL"
#define MMEA_TITLE MMEA_PREFIX "TITLE"
#define MMEA_RISK_LABEL MMEA_PREFIX "RISK_LABEL"
#define MMEA_RISK_EDIT MMEA_PREFIX "RISK_EDIT"
#define MMEA_RR_LABEL MMEA_PREFIX "RR_LABEL"
#define MMEA_RR_EDIT MMEA_PREFIX "RR_EDIT"
#define MMEA_SL_BUTTON MMEA_PREFIX "SL_BUTTON"
#define MMEA_ENTRY_BUTTON MMEA_PREFIX "ENTRY_BUTTON"
#define MMEA_EXECUTE_BUTTON MMEA_PREFIX "EXECUTE_BUTTON"
#define MMEA_CLEAN_BUTTON MMEA_PREFIX "CLEAN_BUTTON"
#define MMEA_CLOSE_POS_BUTTON MMEA_PREFIX "CLOSE_POSITIONS"
#define MMEA_CLOSE_PEND_BUTTON MMEA_PREFIX "CLOSE_PENDING"
#define MMEA_LOTS_INFO MMEA_PREFIX "LOTS_INFO"
#define MMEA_SPREAD_INFO MMEA_PREFIX "SPREAD_INFO"
#define MMEA_TYPE_INFO MMEA_PREFIX "TYPE_INFO"
#define MMEA_TP_INFO MMEA_PREFIX "TP_INFO"
#define MMEA_STATUS_INFO MMEA_PREFIX "STATUS_INFO"
#define MMEA_SL_LINE MMEA_PREFIX "SL_LINE"
#define MMEA_ENTRY_LINE MMEA_PREFIX "ENTRY_LINE"
//====================================================================
// ENUMS
//====================================================================
enum ENUM_MMEA_SETUP_DIRECTION
{
   MMEA_DIRECTION_NONE = 0,
   MMEA_DIRECTION_BUY,
   MMEA_DIRECTION_SELL
};
//====================================================================
// TRADE SETUP DATA
//====================================================================
class CMMTradeSetup
{
 public:
   bool HasSL;
   bool HasEntry;
   double SL;
   double Entry;
   double TP;
   double ActualSL;
   double ActualTP;
   double Lots;
   double RiskPercent;
   double RiskMoney;
   double RiskDistance;
   double SpreadPoints;
   ENUM_MMEA_SETUP_DIRECTION Direction;
   ENUM_ORDER_TYPE OrderType;
   bool Valid;
   string Error;
   CMMTradeSetup()
   {
      Reset();
   }
   void Reset()
   {
      HasSL = false;
      HasEntry = false;
      SL = 0.0;
      Entry = 0.0;
      TP = 0.0;
      ActualSL = 0.0;
      ActualTP = 0.0;
      Lots = 0.0;
      RiskPercent = 0.0;
      RiskMoney = 0.0;
      RiskDistance = 0.0;
      SpreadPoints = 0.0;
      Direction = MMEA_DIRECTION_NONE;
      OrderType = (ENUM_ORDER_TYPE)-1;
      Valid = false;
      Error = "";
   }
};
//====================================================================
// PRICE SERVICE
//====================================================================
class CMMPriceService
{
 private:
   double m_point;
   int m_digits;

 public:
   CMMPriceService()
   {
      m_point = 0.0;
      m_digits = 0;
   }
   bool Initialize()
   {
      m_point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      m_digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
      return (m_point > 0.0);
   }
   double Normalize(const double price) const
   {
      return NormalizeDouble(price, m_digits);
   }
   double Bid() const
   {
      return SymbolInfoDouble(_Symbol, SYMBOL_BID);
   }
   double Ask() const
   {
      return SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   }
   double Point() const
   {
      return m_point;
   }
   int Digits() const
   {
      return m_digits;
   }
   double SpreadPoints() const
   {
      if (InpSpreadMode == MMEA_SPREAD_IGNORE)
         return 0.0;
      if (InpSpreadMode == MMEA_SPREAD_MANUAL)
         return MathMax(0.0, InpManualSpreadPoints);
      double bid = Bid();
      double ask = Ask();
      if (bid <= 0.0 || ask <= 0.0)
         return 0.0;
      return MathMax(0.0,
                     (ask - bid) / Point());
   }
   double SpreadDistance() const
   {
      return SpreadPoints() * Point();
   }
   double StopsLevelDistance() const
   {
      long stops = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
      return MathMax(0.0,
                     (double)stops * Point());
   }
   double FreezeLevelDistance() const
   {
      long freeze = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL);
      return MathMax(0.0,
                     (double)freeze * Point());
   }
   bool IsBuy(const ENUM_ORDER_TYPE type) const
   {
      return type == ORDER_TYPE_BUY || type == ORDER_TYPE_BUY_LIMIT || type == ORDER_TYPE_BUY_STOP;
   }
   bool IsSell(const ENUM_ORDER_TYPE type) const
   {
      return type == ORDER_TYPE_SELL || type == ORDER_TYPE_SELL_LIMIT || type == ORDER_TYPE_SELL_STOP;
   }
};
//====================================================================
// LINE MANAGER
//====================================================================
class CMMLineManager
{
 private:
   bool IsOwned(const string name) const
   {
      return StringFind(name, MMEA_PREFIX) == 0;
   }
   bool CreateLine(const string name,
                   const double price,
                   const color lineColor)
   {
      if (ObjectFind(0, name) >= 0)
         ObjectDelete(0, name);
      if (!ObjectCreate(0, name, OBJ_HLINE, 0, 0, price))
      {
         return false;
      }
      ObjectSetInteger(0, name, OBJPROP_COLOR, lineColor);
      ObjectSetInteger(0, name, OBJPROP_STYLE, InpLineStyle);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, InpLineWidth);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTED, true);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      return true;
   }

 public:
   bool HasSL() const
   {
      return ObjectFind(0, MMEA_SL_LINE) >= 0;
   }
   bool HasEntry() const
   {
      return ObjectFind(0, MMEA_ENTRY_LINE) >= 0;
   }
   double SL() const
   {
      if (!HasSL())
         return 0.0;
      return ObjectGetDouble(0, MMEA_SL_LINE, OBJPROP_PRICE);
   }
   double Entry() const
   {
      if (!HasEntry())
         return 0.0;
      return ObjectGetDouble(0, MMEA_ENTRY_LINE, OBJPROP_PRICE);
   }
   bool CreateSL(const double price)
   {
      return CreateLine(MMEA_SL_LINE, price, InpSLColor);
   }
   bool CreateEntry(const double price)
   {
      return CreateLine(MMEA_ENTRY_LINE, price, InpEntryColor);
   }
   void DeleteSL()
   {
      if (HasSL())
         ObjectDelete(0, MMEA_SL_LINE);
   }
   void DeleteEntry()
   {
      if (HasEntry())
         ObjectDelete(0, MMEA_ENTRY_LINE);
   }
   void DeleteTradingLines()
   {
      DeleteSL();
      DeleteEntry();
      ChartRedraw(0);
   }
   void DeleteOwnedObjects()
   {
      for (int i = ObjectsTotal(0) - 1; i >= 0; i--)
      {
         string name = ObjectName(0, i);
         if (IsOwned(name))
            ObjectDelete(0, name);
      }
      ChartRedraw(0);
   }
};
//====================================================================
// RISK MANAGER
//====================================================================
class CMMRiskManager
{
 private:
   double m_riskPercent;

 public:
   CMMRiskManager()
   {
      m_riskPercent = 1.0;
   }
   void SetRiskPercent(const double value)
   {
      m_riskPercent = MathMax(0.01, MathMin(100.0, value));
   }
   double RiskPercent() const
   {
      return m_riskPercent;
   }
   double RiskMoney() const
   {
      double balance = AccountInfoDouble(ACCOUNT_BALANCE);
      return balance * m_riskPercent / 100.0;
   }
   double NormalizeVolume(const double volume) const
   {
      double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double maxVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
      double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      if (step <= 0.0)
         return 0.0;
      if (volume < minVolume)
         return 0.0;
      double result = MathFloor(volume / step + 1e-10) * step;
      result = MathMin(result, maxVolume);
      if (result < minVolume)
         return 0.0;
      int digits = 0;
      double testStep = step;
      while (digits < 8 && MathAbs(testStep - NormalizeDouble(testStep, digits)) > 0.000000001)
      {
         digits++;
      }
      return NormalizeDouble(result, digits);
   }
   double CalculateLots(const ENUM_ORDER_TYPE direction,
                        const double entry,
                        const double sl) const
   {
      if (entry <= 0.0 || sl <= 0.0)
      {
         return 0.0;
      }
      if (MathAbs(entry - sl) < SymbolInfoDouble(_Symbol, SYMBOL_POINT))
      {
         return 0.0;
      }
      double profit = 0.0;
      if (!OrderCalcProfit(direction, _Symbol, 1.0, entry, sl, profit))
      {
         return 0.0;
      }
      double lossPerLot = MathAbs(profit);
      if (lossPerLot <= 0.0)
         return 0.0;
      double rawLots = RiskMoney() / lossPerLot;
      return NormalizeVolume(rawLots);
   }
};
//====================================================================
// SETUP ANALYZER
//====================================================================
class CMMSetupAnalyzer
{
 private:
   CMMLineManager *m_lines;
   CMMPriceService *m_price;
   CMMRiskManager *m_risk;
   double m_tpRR;

 public:
   CMMSetupAnalyzer()
   {
      m_lines = NULL;
      m_price = NULL;
      m_risk = NULL;
      m_tpRR = 2.0;
   }
   void Initialize(CMMLineManager &lines, CMMPriceService &price, CMMRiskManager &risk)
   {
      m_lines = &lines;
      m_price = &price;
      m_risk = &risk;
   }
   void SetTPRR(const double value)
   {
      m_tpRR = MathMax(0.01, value);
   }
   double TPRR() const
   {
      return m_tpRR;
   }
   bool Build(CMMTradeSetup &setup)
   {
      setup.Reset();
      if (m_lines == NULL || m_price == NULL || m_risk == NULL)
      {
         setup.Error = "Analyzer not initialized.";
         return false;
      }
      setup.HasSL = m_lines.HasSL();
      setup.HasEntry = m_lines.HasEntry();
      setup.RiskPercent = m_risk.RiskPercent();
      setup.RiskMoney = m_risk.RiskMoney();
      setup.SpreadPoints = m_price.SpreadPoints();
      //--------------------------------------------------------------
      // SL required
      //--------------------------------------------------------------
      if (!setup.HasSL)
      {
         setup.Error = "SL line is required.";
         return false;
      }
      setup.SL = m_lines.SL();
      if (setup.SL <= 0.0)
      {
         setup.Error = "Invalid SL.";
         return false;
      }
      //--------------------------------------------------------------
      // Determine Entry
      //--------------------------------------------------------------
      if (setup.HasEntry)
      {
         setup.Entry = m_lines.Entry();
         if (setup.Entry <= 0.0)
         {
            setup.Error = "Invalid Entry.";
            return false;
         }
      }
      else
      {
         double bid = m_price.Bid();
         double ask = m_price.Ask();
         if (bid <= 0.0 || ask <= 0.0)
         {
            setup.Error = "No valid market price.";
            return false;
         }
         //-----------------------------------------------------------
         // Market execution entry.
         //-----------------------------------------------------------
         if (setup.SL < bid)
         {
            setup.Direction = MMEA_DIRECTION_BUY;
            setup.OrderType = ORDER_TYPE_BUY;
            setup.Entry = ask;
         }
         else if (setup.SL > ask)
         {
            setup.Direction = MMEA_DIRECTION_SELL;
            setup.OrderType = ORDER_TYPE_SELL;
            setup.Entry = bid;
         }
         else
         {
            setup.Error = "SL is inside the spread.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Pending mode direction
      //--------------------------------------------------------------
      if (setup.HasEntry)
      {
         if (setup.SL < setup.Entry)
         {
            setup.Direction = MMEA_DIRECTION_BUY;
         }
         else if (setup.SL > setup.Entry)
         {
            setup.Direction = MMEA_DIRECTION_SELL;
         }
         else
         {
            setup.Error = "Entry and SL cannot be equal.";
            return false;
         }
         //-----------------------------------------------------------
         // Determine pending type.
         //-----------------------------------------------------------
         double bid = m_price.Bid();
         double ask = m_price.Ask();
         if (setup.Direction == MMEA_DIRECTION_BUY)
         {
            if (setup.Entry > ask)
               setup.OrderType = ORDER_TYPE_BUY_STOP;
            else
               setup.OrderType = ORDER_TYPE_BUY_LIMIT;
         }
         else
         {
            if (setup.Entry < bid)
               setup.OrderType = ORDER_TYPE_SELL_STOP;
            else
               setup.OrderType = ORDER_TYPE_SELL_LIMIT;
         }
      }
      //--------------------------------------------------------------
      // Validate SL side.
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         if (setup.SL >= setup.Entry)
         {
            setup.Error = "BUY SL must be below Entry.";
            return false;
         }
      }
      else if (setup.Direction == MMEA_DIRECTION_SELL)
      {
         if (setup.SL <= setup.Entry)
         {
            setup.Error = "SELL SL must be above Entry.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Risk distance.
      //--------------------------------------------------------------
      setup.RiskDistance = MathAbs(setup.Entry - setup.SL);
      if (setup.RiskDistance < m_price.Point())
      {
         setup.Error = "SL distance is too small.";
         return false;
      }
      //--------------------------------------------------------------
      // TP based purely on R:R.
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         setup.TP = m_price.Normalize(setup.Entry + setup.RiskDistance * m_tpRR);
      }
      else
      {
         setup.TP = m_price.Normalize(setup.Entry - setup.RiskDistance * m_tpRR);
      }
      //--------------------------------------------------------------
      // Spread adjustment.
      //
      // BUY:
      //    SL further away
      //    TP closer
      //
      // SELL:
      //    SL further away
      //    TP closer
      //--------------------------------------------------------------
      double spread = m_price.SpreadDistance();
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         setup.ActualSL = m_price.Normalize(setup.SL - spread);
         setup.ActualTP = m_price.Normalize(setup.TP - spread);
      }
      else
      {
         setup.ActualSL = m_price.Normalize(setup.SL + spread);
         setup.ActualTP = m_price.Normalize(setup.TP + spread);
      }
      //--------------------------------------------------------------
      // Validate adjusted levels.
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         if (setup.ActualSL >= setup.Entry)
         {
            setup.Error = "Spread-adjusted BUY SL invalid.";
            return false;
         }
         if (setup.ActualTP <= setup.Entry)
         {
            setup.Error = "Spread-adjusted BUY TP invalid.";
            return false;
         }
      }
      else
      {
         if (setup.ActualSL <= setup.Entry)
         {
            setup.Error = "Spread-adjusted SELL SL invalid.";
            return false;
         }
         if (setup.ActualTP >= setup.Entry)
         {
            setup.Error = "Spread-adjusted SELL TP invalid.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Calculate lot size using actual SL.
      //--------------------------------------------------------------
      ENUM_ORDER_TYPE direction = setup.Direction == MMEA_DIRECTION_BUY ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
      setup.Lots = m_risk.CalculateLots(direction, setup.Entry, setup.ActualSL);
      if (setup.Lots <= 0.0)
      {
         setup.Error = "Calculated lot size is below minimum.";
         return false;
      }
      setup.Valid = true;
      return true;
   }
};
//====================================================================
// ORDER MANAGER
//====================================================================
class CMMOrderManager
{
 private:
   CTrade m_trade;
   ulong m_magic;
   int m_deviation;

 public:
   void Initialize(const ulong magic,
                   const int deviation)
   {
      m_magic = magic;
      m_deviation = deviation;
      m_trade.SetExpertMagicNumber(m_magic);
      m_trade.SetDeviationInPoints(m_deviation);
      m_trade.SetAsyncMode(false);
   }
   bool IsPendingType(const ENUM_ORDER_TYPE type) const
   {
      return type == ORDER_TYPE_BUY_LIMIT || type == ORDER_TYPE_SELL_LIMIT || type == ORDER_TYPE_BUY_STOP || type == ORDER_TYPE_SELL_STOP;
   }
   bool IsOurPosition(const ulong ticket) const
   {
      if (!PositionSelectByTicket(ticket))
         return false;
      string symbol = PositionGetString(POSITION_SYMBOL);
      ulong magic = (ulong)PositionGetInteger(POSITION_MAGIC);
      return symbol == _Symbol && magic == m_magic;
   }
   bool IsOurPending(const ulong ticket) const
   {
      if (!OrderSelect(ticket))
         return false;
      string symbol = OrderGetString(ORDER_SYMBOL);
      ulong magic = (ulong)OrderGetInteger(ORDER_MAGIC);
      ENUM_ORDER_TYPE type = (ENUM_ORDER_TYPE)
          OrderGetInteger(ORDER_TYPE);
      return symbol == _Symbol && magic == m_magic && IsPendingType(type);
   }
   bool ExecuteMarket(const CMMTradeSetup &setup,
                      string &message)
   {
      ResetLastError();
      bool result = false;
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         result = m_trade.Buy(setup.Lots, _Symbol, 0.0, setup.ActualSL, setup.ActualTP, "MMEA");
      }
      else
      {
         result = m_trade.Sell(setup.Lots, _Symbol, 0.0, setup.ActualSL, setup.ActualTP, "MMEA");
      }
      if (!result)
      {
         message = "Market order failed: " + IntegerToString((int)m_trade.ResultRetcode()) + " - " + m_trade.ResultRetcodeDescription();
         return false;
      }
      message = setup.Direction == MMEA_DIRECTION_BUY ? "BUY executed." : "SELL executed.";
      return true;
   }
   bool ExecutePending(const CMMTradeSetup &setup,
                       string &message)
   {
      ResetLastError();
      bool result = false;
      switch (setup.OrderType)
      {
      case ORDER_TYPE_BUY_LIMIT:
         result = m_trade.BuyLimit(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      case ORDER_TYPE_SELL_LIMIT:
         result = m_trade.SellLimit(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      case ORDER_TYPE_BUY_STOP:
         result = m_trade.BuyStop(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      case ORDER_TYPE_SELL_STOP:
         result = m_trade.SellStop(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      default:
         message = "Unsupported pending order type.";
         return false;
      }
      if (!result)
      {
         message = "Pending order failed: " + IntegerToString((int)m_trade.ResultRetcode()) + " - " + m_trade.ResultRetcodeDescription();
         return false;
      }
      message = "Pending order placed.";
      return true;
   }
   bool IsPriceTooClose(const CMMTradeSetup &setup) const
   {
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if (bid <= 0.0 || ask <= 0.0)
         return false;
      double minimum = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      if (minimum <= 0.0)
         minimum = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      double market = setup.Direction == MMEA_DIRECTION_BUY ? ask : bid;
      return MathAbs(setup.Entry - market) < minimum;
   }
   bool IsPriceRelatedRetcode() const
   {
      uint code = m_trade.ResultRetcode();
      return code == TRADE_RETCODE_INVALID_PRICE || code == TRADE_RETCODE_INVALID_STOPS || code == TRADE_RETCODE_PRICE_OFF || code == TRADE_RETCODE_REQUOTE || code == TRADE_RETCODE_PRICE_CHANGED;
   }
   bool Execute(const CMMTradeSetup &setup,
                const bool instantFallback,
                string &message)
   {
      if (!setup.Valid)
      {
         message = "Invalid setup.";
         return false;
      }
      //-------------------------------------------------------------
      // Market
      //-------------------------------------------------------------
      if (!setup.HasEntry)
      {
         return ExecuteMarket(setup, message);
      }
      //-------------------------------------------------------------
      // Pending
      //-------------------------------------------------------------
      bool tooClose = IsPriceTooClose(setup);
      //-------------------------------------------------------------
      // If obviously too close and fallback enabled, execute
      // market directly.
      //-------------------------------------------------------------
      if (tooClose && instantFallback)
      {
         return ExecuteMarket(setup, message);
      }
      //-------------------------------------------------------------
      // Otherwise actually try pending.
      //-------------------------------------------------------------
      if (ExecutePending(setup, message))
      {
         return true;
      }
      //-------------------------------------------------------------
      // Broker rejected the pending order for a price-related
      // reason. Only NOW use the fallback.
      //-------------------------------------------------------------
      if (instantFallback && IsPriceRelatedRetcode())
      {
         string fallbackMessage;
         if (ExecuteMarket(setup, fallbackMessage))
         {
            message = "Pending rejected/too close -> " + "executed at market.";
            return true;
         }
         message = fallbackMessage;
      }
      return false;
   }
   void CloseOurPositions()
   {
      m_trade.SetExpertMagicNumber(m_magic);
      for (int i = PositionsTotal() - 1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if (ticket == 0)
            continue;
         if (!IsOurPosition(ticket))
            continue;
         if (!m_trade.PositionClose(ticket))
         {
            Print("MMEA: failed to close position ", ticket, " : ", m_trade.ResultRetcodeDescription());
         }
      }
   }
   void DeleteOurPendingOrders()
   {
      m_trade.SetExpertMagicNumber(m_magic);
      for (int i = OrdersTotal() - 1; i >= 0; i--)
      {
         ulong ticket = OrderGetTicket(i);
         if (ticket == 0)
            continue;
         if (!IsOurPending(ticket))
            continue;
         if (!m_trade.OrderDelete(ticket))
         {
            Print("MMEA: failed to delete pending ", ticket, " : ", m_trade.ResultRetcodeDescription());
         }
      }
   }
};
//====================================================================
// PANEL
//====================================================================
class CMMPanel
{
 private:
   int Scale(const int value) const
   {
      return (int)MathRound(value * InpUIScale);
   }
   void CreateLabel(const string name,
                    const string text,
                    const int x,
                    const int y,
                    const int fontSize = 9)
   {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Scale(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Scale(y));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpPanelTextColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(fontSize));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   void CreateButton(const string name,
                     const string text,
                     const int x,
                     const int y,
                     const int width,
                     const int height)
   {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Scale(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Scale(y));
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(height));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpButtonTextColor);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpButtonBackgroundColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(9));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   void CreateEdit(const string name,
                   const string text,
                   const int x,
                   const int y,
                   const int width,
                   const int height)
   {
      ObjectCreate(0, name, OBJ_EDIT, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Scale(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Scale(y));
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(height));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpEditTextColor);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpEditBackgroundColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(9));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }

 public:
   void Create(const double risk,
               const double rr)
   {
      Destroy();
      //-------------------------------------------------------------
      // Dimensions follow the same scaled-object approach used by
      // the existing project's Panel.mqh.
      //-------------------------------------------------------------
      const int width = 350;
      const int height = 225;
      ObjectCreate(0, MMEA_PANEL, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_XDISTANCE, Scale(10));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_YDISTANCE, Scale(10));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_YSIZE, Scale(height));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_BGCOLOR, InpPanelBackgroundColor);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_HIDDEN, true);
      //-------------------------------------------------------------
      // Title
      //-------------------------------------------------------------
      CreateLabel(MMEA_TITLE, "Money Management", 20, 17, 11);
      //-------------------------------------------------------------
      // Risk
      //-------------------------------------------------------------
      CreateLabel(MMEA_RISK_LABEL, "Risk %", 20, 48);
      CreateEdit(MMEA_RISK_EDIT, DoubleToString(risk, 2), 75, 43, 75, 24);
      //-------------------------------------------------------------
      // RR
      //-------------------------------------------------------------
      CreateLabel(MMEA_RR_LABEL, "TP R:R", 170, 48);
      CreateEdit(MMEA_RR_EDIT, DoubleToString(rr, 2), 225, 43, 75, 24);
      //-------------------------------------------------------------
      // Setup buttons
      //-------------------------------------------------------------
      CreateButton(MMEA_SL_BUTTON, "SL", 20, 78, 70, 27);
      CreateButton(MMEA_ENTRY_BUTTON, "ENTRY", 95, 78, 80, 27);
      CreateButton(MMEA_EXECUTE_BUTTON, "EXECUTE", 180, 78, 90, 27);
      CreateButton(MMEA_CLEAN_BUTTON, "CLEAN", 275, 78, 50, 27);
      //-------------------------------------------------------------
      // Position management
      //-------------------------------------------------------------
      CreateButton(MMEA_CLOSE_POS_BUTTON, "CLOSE POSITIONS", 20, 112, 145, 27);
      CreateButton(MMEA_CLOSE_PEND_BUTTON, "DELETE PENDING", 170, 112, 155, 27);
      //-------------------------------------------------------------
      // Information
      //-------------------------------------------------------------
      CreateLabel(MMEA_LOTS_INFO, "Lots: -", 20, 148);
      CreateLabel(MMEA_SPREAD_INFO, "Spread: -", 180, 148);
      CreateLabel(MMEA_TYPE_INFO, "Type: WAITING", 20, 169);
      CreateLabel(MMEA_TP_INFO, "TP: -", 180, 169);
      CreateLabel(MMEA_STATUS_INFO, "Ready.", 20, 195);
      ChartRedraw(0);
   }
   void SetEditValue(const string name,
                     const string value)
   {
      if (ObjectFind(0, name) >= 0)
      {
         ObjectSetString(0, name, OBJPROP_TEXT, value);
      }
   }
   string GetEditValue(const string name) const
   {
      if (ObjectFind(0, name) < 0)
         return "";
      return ObjectGetString(0, name, OBJPROP_TEXT);
   }
   void SetInfo(const string name,
                const string text)
   {
      if (ObjectFind(0, name) >= 0)
      {
         ObjectSetString(0, name, OBJPROP_TEXT, text);
      }
   }
   void SetButtonState(const string name,
                       const bool state)
   {
      if (ObjectFind(0, name) >= 0)
      {
         ObjectSetInteger(0, name, OBJPROP_STATE, state);
      }
   }
   void Update(const CMMTradeSetup &setup,
               const string status)
   {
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
      SetInfo(MMEA_SPREAD_INFO, "Spread: " + DoubleToString(setup.SpreadPoints, 1) + " pts");
      string typeText = "Type: ";
      switch (setup.OrderType)
      {
      case ORDER_TYPE_BUY:
         typeText += "BUY";
         break;
      case ORDER_TYPE_SELL:
         typeText += "SELL";
         break;
      case ORDER_TYPE_BUY_LIMIT:
         typeText += "BUY LIMIT";
         break;
      case ORDER_TYPE_SELL_LIMIT:
         typeText += "SELL LIMIT";
         break;
      case ORDER_TYPE_BUY_STOP:
         typeText += "BUY STOP";
         break;
      case ORDER_TYPE_SELL_STOP:
         typeText += "SELL STOP";
         break;
      default:
         typeText += "WAITING";
         break;
      }
      SetInfo(MMEA_TYPE_INFO, typeText);
      if (setup.TP > 0.0)
      {
         SetInfo(MMEA_TP_INFO, "TP: " + DoubleToString(setup.TP,
                                                       (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS)));
      }
      else
      {
         SetInfo(MMEA_TP_INFO, "TP: -");
      }
      SetInfo(MMEA_STATUS_INFO, status);
      ChartRedraw(0);
   }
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
          MMEA_CLOSE_PEND_BUTTON,
          MMEA_LOTS_INFO,
          MMEA_SPREAD_INFO,
          MMEA_TYPE_INFO,
          MMEA_TP_INFO,
          MMEA_STATUS_INFO};
      int count = ArraySize(objects);
      for (int i = 0; i < count; i++)
      {
         ObjectDelete(0, objects[i]);
      }
      ChartRedraw(0);
   }
};
//====================================================================
// MAIN EA CLASS
//====================================================================
class CMoneyManagementEA
{
 private:
   CMMPriceService m_price;
   CMMLineManager m_lines;
   CMMRiskManager m_risk;
   CMMSetupAnalyzer m_setupAnalyzer;
   CMMOrderManager m_orders;
   CMMPanel m_panel;
   CMMTradeSetup m_currentSetup;
   string m_status;
   bool m_initialized;

 private:
   void RefreshSetup()
   {
      if (m_setupAnalyzer.Build(m_currentSetup))
      {
         m_status = "Ready to execute.";
      }
      else
      {
         m_status = m_currentSetup.Error;
      }
      m_panel.Update(m_currentSetup, m_status);
   }
   bool ReadRisk()
   {
      string text = m_panel.GetEditValue(MMEA_RISK_EDIT);
      double value = StringToDouble(text);
      if (value <= 0.0 || value > 100.0)
      {
         m_status = "Risk must be between 0 and 100.";
         return false;
      }
      m_risk.SetRiskPercent(value);
      m_panel.SetEditValue(MMEA_RISK_EDIT, DoubleToString(value, 2));
      return true;
   }
   bool ReadRR()
   {
      string text = m_panel.GetEditValue(MMEA_RR_EDIT);
      double value = StringToDouble(text);
      if (value <= 0.0)
      {
         m_status = "TP R:R must be greater than 0.";
         return false;
      }
      m_setupAnalyzer.SetTPRR(value);
      m_panel.SetEditValue(MMEA_RR_EDIT, DoubleToString(value, 2));
      return true;
   }
   void CreateSL()
   {
      if (m_lines.HasSL())
      {
         m_lines.DeleteSL();
         m_status = "SL line removed.";
         RefreshSetup();
         return;
      }
      double bid = m_price.Bid();
      double ask = m_price.Ask();
      if (bid <= 0.0 || ask <= 0.0)
      {
         m_status = "Waiting for market price.";
         RefreshSetup();
         return;
      }
      //-------------------------------------------------------------
      // Put default SL below market.
      // User can drag it above price to make SELL.
      //-------------------------------------------------------------
      double market = (bid + ask) / 2.0;
      double distance = MathMax(market * 0.002, 100.0 * m_price.Point());
      double sl = m_price.Normalize(market - distance);
      if (m_lines.CreateSL(sl))
      {
         m_status = "SL created. Drag it to desired level.";
      }
      else
      {
         m_status = "Failed to create SL.";
      }
      RefreshSetup();
   }
   void CreateEntry()
   {
      if (m_lines.HasEntry())
      {
         m_lines.DeleteEntry();
         m_status = "Entry line removed. Market mode.";
         RefreshSetup();
         return;
      }
      if (!m_lines.HasSL())
      {
         m_status = "Create SL first.";
         RefreshSetup();
         return;
      }
      double bid = m_price.Bid();
      double ask = m_price.Ask();
      double sl = m_lines.SL();
      if (bid <= 0.0 || ask <= 0.0)
      {
         m_status = "Waiting for market price.";
         RefreshSetup();
         return;
      }
      //-------------------------------------------------------------
      // Determine direction from SL.
      //-------------------------------------------------------------
      bool buy = sl < ((bid + ask) / 2.0);
      //-------------------------------------------------------------
      // Create a default STOP entry.
      //-------------------------------------------------------------
      double minimum = m_price.StopsLevelDistance();
      minimum = MathMax(minimum, 10.0 * m_price.Point());
      double entry;
      if (buy)
      {
         entry = m_price.Normalize(ask + minimum);
      }
      else
      {
         entry = m_price.Normalize(bid - minimum);
      }
      if (m_lines.CreateEntry(entry))
      {
         m_status = "Entry created. Drag it to choose LIMIT/STOP.";
      }
      else
      {
         m_status = "Failed to create Entry.";
      }
      RefreshSetup();
   }
   void Execute()
   {
      //-------------------------------------------------------------
      // Read current panel values first.
      //-------------------------------------------------------------
      if (!ReadRisk())
      {
         RefreshSetup();
         return;
      }
      if (!ReadRR())
      {
         RefreshSetup();
         return;
      }
      //-------------------------------------------------------------
      // Build setup.
      //-------------------------------------------------------------
      if (!m_setupAnalyzer.Build(m_currentSetup))
      {
         m_status = m_currentSetup.Error;
         m_panel.Update(m_currentSetup, m_status);
         return;
      }
      //-------------------------------------------------------------
      // Execute only here.
      //-------------------------------------------------------------
      string message;
      bool success = m_orders.Execute(m_currentSetup, InpExecuteInstantIfEntryTooClose, message);
      if (success)
      {
         m_status = message;
         //----------------------------------------------------------
         // The setup has now been consumed.
         // Lines remain so the user can inspect the executed setup.
         //----------------------------------------------------------
      }
      else
      {
         m_status = message;
      }
      m_panel.Update(m_currentSetup, m_status);
   }

 public:
   CMoneyManagementEA()
   {
      m_status = "Initializing...";
      m_initialized = false;
   }
   bool Initialize()
   {
      //-------------------------------------------------------------
      // Price
      //-------------------------------------------------------------
      if (!m_price.Initialize())
      {
         Print("MMEA: failed to initialize price service.");
         return false;
      }
      //-------------------------------------------------------------
      // Risk
      //-------------------------------------------------------------
      m_risk.SetRiskPercent(1.0);
      //-------------------------------------------------------------
      // Analyzer
      //-------------------------------------------------------------
      m_setupAnalyzer.Initialize(m_lines, m_price, m_risk);
      m_setupAnalyzer.SetTPRR(2.0);
      //-------------------------------------------------------------
      // Orders
      //-------------------------------------------------------------
      m_orders.Initialize(InpMagicNumber, InpDeviationPoints);
      //-------------------------------------------------------------
      // Chart events
      //-------------------------------------------------------------
      ChartSetInteger(0, CHART_EVENT_OBJECT_CREATE, true);
      ChartSetInteger(0, CHART_EVENT_OBJECT_DELETE, true);
      //-------------------------------------------------------------
      // Panel
      //-------------------------------------------------------------
      m_panel.Create(m_risk.RiskPercent(), m_setupAnalyzer.TPRR());
      //-------------------------------------------------------------
      // Timer
      //-------------------------------------------------------------
      EventSetTimer(1);
      m_initialized = true;
      m_status = "Ready. Create SL / Entry.";
      RefreshSetup();
      return true;
   }
   void Deinitialize()
   {
      EventKillTimer();
      //-------------------------------------------------------------
      // Only remove objects owned by this EA.
      //-------------------------------------------------------------
      m_lines.DeleteOwnedObjects();
      m_initialized = false;
   }
   void Tick()
   {
      if (!m_initialized)
         return;
      //-------------------------------------------------------------
      // IMPORTANT:
      //
      // Tick DOES NOT execute trades.
      //
      // It only refreshes the information displayed in the panel.
      //-------------------------------------------------------------
      RefreshSetup();
   }
   void Timer()
   {
      if (!m_initialized)
         return;
      RefreshSetup();
   }
   void ChartEvent(const int id,
                   const long &lparam,
                   const double &dparam,
                   const string &sparam)
   {
      //-------------------------------------------------------------
      // SL / Entry moved
      //-------------------------------------------------------------
      if (id == CHARTEVENT_OBJECT_DRAG || id == CHARTEVENT_OBJECT_CHANGE)
      {
         if (sparam == MMEA_SL_LINE || sparam == MMEA_ENTRY_LINE)
         {
            m_status = "Setup changed.";
            RefreshSetup();
            return;
         }
      }
      //-------------------------------------------------------------
      // User deleted one of our lines.
      //-------------------------------------------------------------
      if (id == CHARTEVENT_OBJECT_DELETE)
      {
         if (sparam == MMEA_SL_LINE || sparam == MMEA_ENTRY_LINE)
         {
            m_status = "Trading line removed.";
            RefreshSetup();
            return;
         }
      }
      //-------------------------------------------------------------
      // Text edit completed
      //-------------------------------------------------------------
      if (id == CHARTEVENT_OBJECT_ENDEDIT)
      {
         if (sparam == MMEA_RISK_EDIT)
         {
            if (ReadRisk())
            {
               m_status = "Risk updated.";
            }
            RefreshSetup();
            return;
         }
         if (sparam == MMEA_RR_EDIT)
         {
            if (ReadRR())
            {
               m_status = "TP R:R updated.";
            }
            RefreshSetup();
            return;
         }
      }
      //-------------------------------------------------------------
      // Buttons
      //-------------------------------------------------------------
      if (id != CHARTEVENT_OBJECT_CLICK)
         return;
      //-------------------------------------------------------------
      // SL
      //-------------------------------------------------------------
      if (sparam == MMEA_SL_BUTTON)
      {
         CreateSL();
      }
      //-------------------------------------------------------------
      // Entry
      //-------------------------------------------------------------
      else if (sparam == MMEA_ENTRY_BUTTON)
      {
         CreateEntry();
      }
      //-------------------------------------------------------------
      // Execute
      //-------------------------------------------------------------
      else if (sparam == MMEA_EXECUTE_BUTTON)
      {
         Execute();
      }
      //-------------------------------------------------------------
      // Clean
      //-------------------------------------------------------------
      else if (sparam == MMEA_CLEAN_BUTTON)
      {
         m_lines.DeleteTradingLines();
         m_status = "Trading lines cleaned.";
         RefreshSetup();
      }
      //-------------------------------------------------------------
      // Close our positions
      //-------------------------------------------------------------
      else if (sparam == MMEA_CLOSE_POS_BUTTON)
      {
         m_orders.CloseOurPositions();
         m_status = "Our positions closed.";
         RefreshSetup();
      }
      //-------------------------------------------------------------
      // Delete our pending orders
      //-------------------------------------------------------------
      else if (sparam == MMEA_CLOSE_PEND_BUTTON)
      {
         m_orders.DeleteOurPendingOrders();
         m_status = "Our pending orders deleted.";
         RefreshSetup();
      }
      //-------------------------------------------------------------
      // Reset button state.
      //-------------------------------------------------------------
      if (ObjectFind(0, sparam) >= 0)
      {
         ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      }
   }
};
//====================================================================
// GLOBAL EA OBJECT
//====================================================================
CMoneyManagementEA g_ea;
//====================================================================
// MT5 EVENTS
//====================================================================
int OnInit()
{
   Print("==========================================");
   Print("Money Management EA");
   Print("Risk-based manual order manager");
   Print("==========================================");
   if (!g_ea.Initialize())
      return INIT_FAILED;
   return INIT_SUCCEEDED;
}
//--------------------------------------------------------------------
void OnDeinit(const int reason)
{
   g_ea.Deinitialize();
}
//--------------------------------------------------------------------
void OnTick()
{
   g_ea.Tick();
}
//--------------------------------------------------------------------
void OnTimer()
{
   g_ea.Timer();
}
//--------------------------------------------------------------------
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   g_ea.ChartEvent(id, lparam, dparam, sparam);
}
//+------------------------------------------------------------------+
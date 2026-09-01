#ifndef __MMEA_SETUP_ANALYZER_MQH__
#define __MMEA_SETUP_ANALYZER_MQH__
#include "Config.mqh"
#include "LineManager.mqh"
#include "PriceService.mqh"
#include "RiskManager.mqh"
#include "TradeSetup.mqh"

//====================================================================
// Setup analyzer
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
      // SL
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
      // Entry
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
         // Market BUY / SELL determined by SL.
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
      // Pending direction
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
         double bid = m_price.Bid();
         double ask = m_price.Ask();
         //-----------------------------------------------------------
         // Determine LIMIT / STOP automatically.
         //-----------------------------------------------------------
         if (setup.Direction == MMEA_DIRECTION_BUY)
         {
            if (setup.Entry > ask)
            {
               setup.OrderType = ORDER_TYPE_BUY_STOP;
            }
            else
            {
               setup.OrderType = ORDER_TYPE_BUY_LIMIT;
            }
         }
         else
         {
            if (setup.Entry < bid)
            {
               setup.OrderType = ORDER_TYPE_SELL_STOP;
            }
            else
            {
               setup.OrderType = ORDER_TYPE_SELL_LIMIT;
            }
         }
      }
      //--------------------------------------------------------------
      // Validate SL.
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         if (setup.SL >= setup.Entry)
         {
            setup.Error = "BUY SL must be below Entry.";
            return false;
         }
      }
      else
      {
         if (setup.SL <= setup.Entry)
         {
            setup.Error = "SELL SL must be above Entry.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Risk distance
      //--------------------------------------------------------------
      setup.RiskDistance = MathAbs(setup.Entry - setup.SL);
      if (setup.RiskDistance < m_price.Point())
      {
         setup.Error = "SL distance is too small.";
         return false;
      }
      //--------------------------------------------------------------
      // TP from R:R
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
      //   SL further away
      //   TP closer
      //
      // SELL:
      //   SL further away
      //   TP closer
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
      // Lot size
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
#endif
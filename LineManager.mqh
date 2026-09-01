#ifndef __MMEA_LINE_MANAGER_MQH__
#define __MMEA_LINE_MANAGER_MQH__
#include "Config.mqh"

//====================================================================
// Trading line manager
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
      {
         ObjectDelete(0, name);
      }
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
         {
            ObjectDelete(0, name);
         }
      }
      ChartRedraw(0);
   }
};
#endif
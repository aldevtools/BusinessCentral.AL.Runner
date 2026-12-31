using System.Utilities;

table 77190 "NB R5 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Name) { }
    }
}

codeunit 77191 "NB R5 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

report 77192 "NB R5 Run"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NB R5 Row")
        {
            RequestFilterFields = Name;
            trigger OnPreDataItem()
            begin
                Log.Add('<' + Item.GetFilter(Name) + '|' + Item.CurrentKey() + '|' + Format(Item.Ascending()) + '>');
                CurrReport.Break();
            end;
        }
    }
    requestpage
    {
        SaveValues = true;
    }
    var
        Log: Codeunit "NB R5 Log";
}

report 77193 "NB R5 Modal"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NB R5 Row")
        {
            RequestFilterFields = Name;
            trigger OnPreDataItem()
            begin
                Log.Add('<' + Item.GetFilter(Name) + '>');
                CurrReport.Break();
            end;
        }
        dataitem(Item2; "NB R5 Row")
        {
            RequestFilterFields = Name;
            trigger OnPreDataItem()
            begin
                Log.Add('<' + Item2.GetFilter(Name) + '>');
                CurrReport.Break();
            end;
        }
    }
    requestpage
    {
        SaveValues = true;
    }
    var
        Log: Codeunit "NB R5 Log";
}

report 77194 "NB R5 Ext Item"
{
    ProcessingOnly = true;
    dataset { dataitem(Item; "Integer") { DataItemTableView = where(Number = const(1)); } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { } }
    }
}

reportextension 77195 "NB R5 Ext Item X" extends "NB R5 Ext Item"
{
    dataset
    {
        addlast(Item)
        {
            dataitem(Extra; "NB R5 Row") { }
        }
    }
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(XTC; XText) { ApplicationArea = All; }
                field(XBC; XBool) { ApplicationArea = All; }
                field(XIC; XInt) { ApplicationArea = All; }
            }
        }
    }
    var
        XText: Text;
        XBool: Boolean;
        XInt: Integer;
}

report 77196 "NB R5 Ext Trigger"
{
    ProcessingOnly = true;
    dataset { dataitem(Item; "Integer") { DataItemTableView = where(Number = const(1)); } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { } }
    }
}

reportextension 77197 "NB R5 Ext Trigger X" extends "NB R5 Ext Trigger"
{
    dataset
    {
        modify(Item)
        {
            trigger OnAfterPreDataItem()
            begin
                Log.Add('<' + XText + '|' + Format(XBool) + '|' + Format(XInt) + '>');
            end;
        }
    }
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(XTC; XText) { ApplicationArea = All; }
                field(XBC; XBool) { ApplicationArea = All; }
                field(XIC; XInt) { ApplicationArea = All; }
            }
        }
    }
    var
        Log: Codeunit "NB R5 Log";
        XText: Text;
        XBool: Boolean;
        XInt: Integer;
}

report 77198 "NB R5 Array"
{
    ProcessingOnly = true;
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(AC; Arr[2]) { ApplicationArea = All; } } }
    }
    var
        Arr: array[3] of Text;
}

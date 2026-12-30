// Review round 1: each test changes one fact. The expected values are local Business Central measurements, not corpus tests.
report 50332 "PA Sorted Proc"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Line; "PA Line")
        {
            DataItemTableView = sorting(Amt);

            trigger OnPreDataItem()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add('{' + Line.GetView(false) + '}');
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add("Code");
            end;
        }
    }
}

codeunit 50333 "PN Round 2 Tests"
{
    Subtype = Test;

    var
        Export: Codeunit "PB Export";

    [Test]
    procedure Served_SetTable_Share_SourceFields()
    var
        Source: Record "PB Head" temporary;
        Target: Record "PB Head" temporary;
    begin
        Error('R=%1', Share(Source, Target, true, false));
    end;

    [Test]
    procedure Served_SetTable_Share_TargetFields()
    var
        Source: Record "PB Head" temporary;
        Target: Record "PB Head" temporary;
    begin
        Error('R=%1', Share(Source, Target, false, true));
    end;

    [Test]
    procedure Served_SetTable_Share_BothFields()
    var
        Source: Record "PB Head" temporary;
        Target: Record "PB Head" temporary;
    begin
        Error('R=%1', Share(Source, Target, true, true));
    end;

    [Test]
    procedure Served_TemporaryCaller_Marks()
    var
        TempHead: Record "PB Head" temporary;
    begin
        Temp(TempHead);
        MarkTwo(TempHead);
        TempHead.SetAutoCalcFields(Total);
        Error('R=%1', Export.OneHop(TempHead));
    end;

    [Test]
    procedure Served_TemporaryCaller_MarkedOnly()
    var
        TempHead: Record "PB Head" temporary;
    begin
        Temp(TempHead);
        MarkTwo(TempHead);
        TempHead.MarkedOnly(true);
        TempHead.SetAutoCalcFields(Total);
        Error('R=%1', Export.OneHop(TempHead));
    end;

    [Test]
    procedure Served_TemporaryCaller_LoadFields()
    var
        TempHead: Record "PB Head" temporary;
    begin
        Temp(TempHead);
        TempHead.Get('A');
        TempHead.SetLoadFields(Name);
        TempHead.SetAutoCalcFields(Total);
        Error('R=%1', Export.OneHop(TempHead));
    end;

    local procedure Temp(var TempHead: Record "PB Head" temporary)
    var
        Child: Record "PB Child";
        Head: Record "PB Head";
        C: Code[10];
    begin
        Child.DeleteAll();
        Head.DeleteAll();
        foreach C in ListOfCodes() do begin
            // A by-value parameter that is not declared temporary reads the database.
            Head."No." := C;
            Head.Insert();
            Child.Head := C;
            Child.LineNo := 1;
            Child.Qty := 7;
            Child.Insert();
            TempHead."No." := C;
            TempHead.Name := 'row';
            TempHead.Insert();
        end;
        TempHead.FindFirst();
    end;

    local procedure MarkTwo(var TempHead: Record "PB Head" temporary)
    begin
        TempHead.Get('A');
        TempHead.Mark(true);
        TempHead.Get('B');
        TempHead.Mark(true);
        TempHead.Get('A');
    end;

    local procedure ListOfCodes()Codes: List of [Code[10]]
    begin
        Codes.Add('A');
        Codes.Add('B');
    end;

    local procedure Share(var Source: Record "PB Head" temporary; var Target: Record "PB Head" temporary; OnSource: Boolean; OnTarget: Boolean): Text
    var
        RecRef: RecordRef;
    begin
        Temp(Source);
        if OnSource then
            Source.SetAutoCalcFields(Total);
        if OnTarget then
            Target.SetAutoCalcFields(Entries);
        RecRef.GetTable(Source);
        RecRef.SetTable(Target, true);
        if Target.FindFirst() then;
        exit(StrSubstNo('n=%1 e=%2 s=%3', Target.Count(), Target.Entries, Target.Total));
    end;
}

codeunit 50334 "PN Round 2 Report Tests"
{
    Subtype = Test;

    [Test]
    procedure Served_ExecuteVariable_AdHocKey()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PA Proc";
    begin
        Arrange();
        L.SetCurrentKey(Grp);
        RecRef.GetTable(L);
        Rep.Execute(Par(50303, 'PA Proc'), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_ExecuteVariable_SetAscending()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PA Proc";
    begin
        Arrange();
        L.SetAscending("Code", false);
        RecRef.GetTable(L);
        Rep.Execute(Par(50303, 'PA Proc'), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_ExecuteVariable_SetAscending_ViewOtherKey()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PA Sorted Proc";
    begin
        Arrange();
        L.SetAscending("Code", false);
        RecRef.GetTable(L);
        Rep.Execute(Par(50332, 'PA Sorted Proc'), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_ExecuteVariable_SetAscending_ViewSameKey()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PA Sorted Proc";
    begin
        Arrange();
        L.SetCurrentKey(Amt);
        L.SetAscending(Amt, false);
        RecRef.GetTable(L);
        Rep.Execute(Par(50332, 'PA Sorted Proc'), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_Execute_ViewItem_GroupMinus1SameField()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
    begin
        Arrange();
        L.FilterGroup(-1);
        L.SetRange(Grp, 'Y');
        L.FilterGroup(0);
        RecRef.GetTable(L);
        Report.Execute(Report::"PA View Proc", Par(50304, 'PA View Proc'), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_Execute_ViewItem_Group10SameField()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
    begin
        Arrange();
        L.FilterGroup(10);
        L.SetRange(Grp, 'Y');
        L.FilterGroup(0);
        RecRef.GetTable(L);
        Report.Execute(Report::"PA View Proc", Par(50304, 'PA View Proc'), RecRef);
        Observe();
    end;

    local procedure Arrange()
    var
        Log: Codeunit "PA Log";
    begin
        Log.Reset();
        Line('A', 'X', 3);
        Line('B', 'Y', 1);
        Line('C', 'X', 2);
        Line('D', 'Y', 4);
    end;

    local procedure Observe()
    var
        Log: Codeunit "PA Log";
    begin
        Error('R=%1', Log.Result());
    end;

    local procedure Par(Id: Integer; Name: Text): Text
    begin
        exit('<?xml version="1.0" standalone="yes"?><ReportParameters name="' + Name + '" id="' + Format(Id) +
          '"><DataItems><DataItem name="Line">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
    end;

    local procedure Line(C: Code[10]; G: Code[10]; A: Integer)
    var
        L: Record "PA Line";
    begin
        if L.Get(C) then
            L.Delete();
        L.Code := C;
        L.Grp := G;
        L.Amt := A;
        L.Insert();
    end;
}

codeunit 50335 "PN Round 2 Kept Tests"
{
    Subtype = Test;

    // A RecordRef with SetAutoCalcFields next to parameters on a report variable is not measured: main's refusal.
    [Test]
    procedure Kept_ExecuteVariable_RecordRefAutoCalc()
    var
        RecRef: RecordRef;
        Head: Record "PB Head";
        Rep: Report "PB Report";
    begin
        Head.SetAutoCalcFields(Note);
        RecRef.GetTable(Head);
        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="PB Report" id="50314"><DataItems><DataItem name="Header">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', RecRef);
    end;
}

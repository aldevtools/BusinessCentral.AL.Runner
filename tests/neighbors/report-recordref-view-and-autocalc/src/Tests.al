// Every test raises what it observed, so the neighbor table compares the observed text of main and head.
codeunit 50330 "PN Report Tests"
{
    Subtype = Test;

    var
        Sink: Record "PA Sink" temporary;

    // The kept shapes run before the refused ones: a refusal flags the tests after it.
    [Test]
    procedure Kept_Execute_EmptyParameters()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
    begin
        Arrange();
        L.SetRange(Grp, 'Y');
        RecRef.GetTable(L);
        Report.Execute(Report::"PA View Proc", '', RecRef);
        Observe();
    end;

    [Test]
    procedure Served_Execute_ViewItem_Group2SameField()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
    begin
        Arrange();
        L.FilterGroup(2);
        L.SetRange(Grp, 'Y');
        L.FilterGroup(0);
        RecRef.GetTable(L);
        Report.Execute(Report::"PA View Proc", Par('PA View Proc', 50304), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_Execute_ViewItem_Group2OtherField()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PA View Proc";
    begin
        Arrange();
        L.FilterGroup(2);
        L.SetFilter(Code, 'A|B|D');
        L.FilterGroup(0);
        RecRef.GetTable(L);
        Rep.Execute(Par('PA View Proc', 50304), RecRef);
        Observe();
    end;

    [Test]
    procedure Served_SaveAsVariable_ViewItem_Descending()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PD View Rep";
        OutS: OutStream;
    begin
        Arrange();
        L.Ascending(false);
        RecRef.GetTable(L);
        Sink.Data.CreateOutStream(OutS);
        Rep.SaveAs(Par('PD View Rep', 50325), ReportFormat::Xml, OutS, RecRef);
        Observe();
    end;

    [Test]
    procedure Served_SaveAsStatic_MarkedOnly()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        OutS: OutStream;
    begin
        Arrange();
        RecRef.GetTable(L);
        if RecRef.FindSet() then
            repeat
                if Format(RecRef.Field(2).Value) = 'Y' then
                    RecRef.Mark(true);
            until RecRef.Next() = 0;
        RecRef.MarkedOnly(true);
        Sink.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"PA Report", Par('PA Report', 50302), ReportFormat::Xml, OutS, RecRef);
        Observe();
    end;

    [Test]
    procedure Served_ExecuteVariable_OtherKey()
    var
        RecRef: RecordRef;
        L: Record "PA Line";
        Rep: Report "PA Proc";
    begin
        Arrange();
        L.SetCurrentKey(Amt);
        RecRef.GetTable(L);
        Rep.Execute(Par('PA Proc', 50303), RecRef);
        Observe();
    end;

    [Test]
    procedure Kept_ExecuteVariable_RecordRefNotOpen()
    var
        RecRef: RecordRef;
        Rep: Report "PA Proc";
    begin
        Arrange();
        Rep.Execute(Par('PA Proc', 50303), RecRef);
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
        Clear(Sink);
    end;

    local procedure Observe()
    var
        Log: Codeunit "PA Log";
    begin
        Error('R=%1', Log.Result());
    end;

    local procedure Par(Name: Text; Id: Integer): Text
    begin
        exit('<?xml version="1.0" standalone="yes"?><ReportParameters name="' + Name + '" id="' + Format(Id) +
          '"><DataItems><DataItem name="Line">VERSION(1) SORTING(Field1) WHERE(Field1=1(B|C))</DataItem></DataItems></ReportParameters>');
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

table 50305 "PA Sink"
{
    TableType = Temporary;
    fields
    {
        field(1; "Key"; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; "Key") { } }
}

codeunit 50331 "PN AutoCalc Tests"
{
    Subtype = Test;

    var
        Export: Codeunit "PB Export";

    [Test]
    procedure Kept_TemporaryCaller_MarksDescendingField()
    var
        TempHead: Record "PB Head" temporary;
    begin
        Data();
        Fill(TempHead);
        TempHead.SetFilter(Name, '<>first');
        TempHead.SetCurrentKey(Name);
        TempHead.SetAscending(Name, false);
        TempHead.SetAutoCalcFields(Note);
        TempHead.FindFirst();
        TempHead.Mark(true);
        TempHead.MarkedOnly(true);
        Error('R=%1', Export.OneHop(TempHead));
    end;

    [Test]
    procedure Served_SetTable_BothTemporary_OwnTargetFields()
    var
        Head: Record "PB Head";
        TempSource: Record "PB Head" temporary;
        TempTarget: Record "PB Head" temporary;
        RecRef: RecordRef;
    begin
        Data();
        Fill(TempSource);
        Fill(TempTarget);
        TempTarget.SetAutoCalcFields(Note2);
        TempSource.SetAutoCalcFields(Note, Note2, Entries, Total);
        TempSource.FindFirst();
        RecRef.GetTable(TempSource);
        RecRef.SetTable(TempTarget);
        Error('R=%1', Export.Walk(TempTarget));
    end;

    [Test]
    procedure Served_SetTable_UsedDatabaseTarget()
    var
        Head: Record "PB Head";
    begin
        Ready(Head);
        Error('R=%1', Export.IntoUsedTarget(Head));
    end;

    [Test]
    procedure Served_SetTable_ThroughVariant()
    var
        Head: Record "PB Head";
    begin
        Ready(Head);
        Error('R=%1', Export.VarSetTable(Head));
    end;

    [Test]
    procedure Served_ReportOwnProcedure_PlainView()
    var
        Own: Report "PD Own Proc";
        Log: Codeunit "PB Log";
    begin
        Data();
        Log.Set('');
        Own.UseRequestPage(false);
        Own.Run();
        Error('R=%1', Log.Get());
    end;

    [Test]
    procedure Kept_ReportOwnProcedure_FilterGroup3()
    var
        Own: Report "PD Own Proc";
        Log: Codeunit "PB Log";
    begin
        Data();
        Log.Set('');
        Own.UseRequestPage(false);
        Own.Setup(true);
        Own.Run();
        Error('R=%1', Log.Get());
    end;

    [Test]
    procedure Served_ReportItem_ToCodeunitProcedure()
    var
        Log: Codeunit "PB Log";
    begin
        Data();
        Log.Set('');
        Report.Execute(Report::"PB Report", '');
        Error('R=%1', Log.Get());
    end;

    [Test]
    procedure Served_TemporaryCaller_ToCodeunitProcedure()
    var
        Head: Record "PB Head";
        TempHead: Record "PB Head" temporary;
    begin
        Data();
        Fill(TempHead);
        TempHead.SetFilter(Name, '<>first');
        TempHead.SetAutoCalcFields(Note, Note2, Entries, Total);
        TempHead.FindFirst();
        Error('R=%1', Export.OneHop(TempHead));
    end;

    [Test]
    procedure Kept_CallerStandsInFilterGroup2()
    var
        Head: Record "PB Head";
    begin
        Data();
        Head.FilterGroup(2);
        Head.SetFilter(Name, '<>first');
        Head.SetAutoCalcFields(Note);
        Head.FindFirst();
        Error('R=%1', Export.OneHop(Head));
    end;

    local procedure Ready(var Head: Record "PB Head")
    begin
        Data();
        Head.SetFilter(Name, '<>first');
        Head.SetAutoCalcFields(Note, Note2, Entries, Total);
        Head.FindFirst();
    end;

    local procedure Fill(var TempHead: Record "PB Head" temporary)
    var
        Head: Record "PB Head";
    begin
        Head.SetAutoCalcFields(Note, Note2);
        if Head.FindSet() then
            repeat
                TempHead := Head;
                TempHead.Insert();
            until Head.Next() = 0;
    end;

    local procedure Data()
    var
        Head: Record "PB Head";
        Child: Record "PB Child";
    begin
        Head.DeleteAll();
        Child.DeleteAll();
        Ins('A', 'first', 1);
        Ins('B', 'second', 2);
        Ins('C', 'third', 3);
    end;

    local procedure Ins(No: Code[10]; Name: Text; N: Integer)
    var
        Head: Record "PB Head";
        Child: Record "PB Child";
        OutS: OutStream;
        OutS2: OutStream;
        i: Integer;
    begin
        Head."No." := No;
        Head.Name := CopyStr(Name, 1, 30);
        Head.Note.CreateOutStream(OutS);
        OutS.WriteText('note ' + No);
        Head.Note2.CreateOutStream(OutS2);
        OutS2.WriteText('two ' + No);
        Head.Insert();
        for i := 1 to N do begin
            Child.Head := No;
            Child.LineNo := i;
            Child.Qty := 10;
            Child.Insert();
        end;
    end;
}

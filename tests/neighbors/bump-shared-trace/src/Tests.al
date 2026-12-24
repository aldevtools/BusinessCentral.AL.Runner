codeunit 50118 "LT NU Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Host: Record "LT NU Host";
        Line: Record "LT NNS Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Log.Take();
        Clear(Observer);
    end;


    local procedure Rows(): Text
    var
        Host: Record "LT NU Host";
    begin
        exit(Format(Host.Count()));
    end;


    local procedure Answer(Value: Boolean): Text
    begin
        if Value then
            exit('true');
        exit('false');
    end;


    local procedure Expect(Read: Text; ReadLog: Text; ReadRows: Text; CloseLog: Text; CloseRows: Text)
    begin
        Observer.Expect('open', '[]');
        Observer.Expect('read', Read);
        Observer.Expect('read_log', ReadLog);
        Observer.Expect('read_rows', ReadRows);
        Observer.Expect('close_log', CloseLog);
        Observer.Expect('close_rows', CloseRows);
        Observer.Verify();
    end;


    // ---- ListPlus host, unlinked ListPart ----

    [Test]
    procedure NewHostUnlinkedPart_ListPlus_PartVisible()
    var
        P: TestPage "LT NU ListPlus";
    begin
        Log.Reset();
        Initialize();
        P.OpenNew();
        Observer.Observe('open', '[' + Log.Take() + ']');
        Observer.Observe('read', Answer(P.Lines.Visible()));
        Observer.Observe('read_log', '[' + Log.Take() + ']');
        Observer.Observe('read_rows', Rows());
        P.Close();
        Observer.Observe('close_log', '[' + Log.Take() + ']');
        Observer.Observe('close_rows', Rows());
        Expect('true', '[H.OnInsert:;]', '1', '[]', '1');
    end;

}

codeunit 50119 "RLS Reopen After Switch"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Got: Text;

    local procedure Initialize()
    var
        Line: Record "RLS Line";
    begin
        Observer.Discard();
        Line.DeleteAll();
        AddLine(10000, 'a');
        AddLine(20000, 'b');
        AddLine(30000, 'c');
        Commit();
        Log.Reset();
        Log.SetSeparator(' ', true);
        ClearLastError();
    end;


    local procedure AddLine(LineNo: Integer; Descr: Text[30])
    var
        Line: Record "RLS Line";
    begin
        Line.Init();
        Line."Line No." := LineNo;
        Line.Description := Descr;
        Line.Insert();
    end;


    local procedure Step(Name: Text)
    begin
        Observer.Observe(Name, '[' + Log.Take() + ']');
    end;


    local procedure Modes(var P: TestPage "RLS Lines"; Prefix: Text)
    begin
        Observer.Observe(Prefix + 'page', Format(P.Editable()));
        Observer.Observe(Prefix + 'desc', Format(P.Description.Editable()));
        Observer.Observe(Prefix + 'editEnabled', Format(P.Edit().Enabled()));
        Observer.Observe(Prefix + 'viewEnabled', Format(P.View().Enabled()));
    end;


    local procedure Reads(var P: TestPage "RLS Lines"; Prefix: Text)
    begin
        Modes(P, Prefix);
        Observer.Observe(Prefix + 'row', P."Line No.".Value() + '/' + P.Description.Value());
        Observer.Observe(Prefix + 'opens', P.Opens.Value());
        Step(Prefix + 'reads log');
    end;


    local procedure OpenSwitchClose(var P: TestPage "RLS Lines"; WithEdit: Boolean)
    begin
        P.OpenEdit();
        P.First();
        Step('open-1');
        P.View().Invoke();
        Step('view-1');
        if WithEdit then begin
            P.Edit().Invoke();
            Step('edit-1');
        end;
        P.Close();
        Step('close-1');
    end;


    // The reported shape: OpenEdit, View, Edit, Close, then OpenEdit on the same variable.
    [Test]
    procedure ViewEdit_Close_OpenEdit_Reads()
    var
        P: TestPage "RLS Lines";
    begin
        Log.Reset();
        Log.SetSeparator(' ', true);
        Initialize();
        OpenSwitchClose(P, true);
        P.OpenEdit();
        Step('open-2');
        Reads(P, 'reopened|');
        P.Close();
        Step('close-2');
        Observer.Expect('open-1', '[open agr(10000) agr(20000) agr(30000) agr(10000) agr(10000) agcr(10000)]');
        Observer.Expect('view-1', '[agr(10000) agcr(10000)]');
        Observer.Expect('edit-1', '[agr(10000) agcr(10000)]');
        Observer.Expect('close-1', '[close]');
        Observer.Expect('open-2', '[open agr(10000) agr(20000) agr(30000) agr(10000) agr(10000) agcr(10000)]');
        Observer.Expect('reopened|page', 'Yes');
        Observer.Expect('reopened|desc', 'Yes');
        Observer.Expect('reopened|editEnabled', 'No');
        Observer.Expect('reopened|viewEnabled', 'Yes');
        Observer.Expect('reopened|row', '10000/a');
        Observer.Expect('reopened|opens', '1');
        Observer.Expect('reopened|reads log', '[]');
        Observer.Expect('close-2', '[close]');
        Observer.Verify();
    end;

}

codeunit 50120 "LT CR Close Read After Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CR_DayList_OpensOnDayThirty_NoMove_Close()
    begin
        CR_VerifyClose(30, '', '30', '', 'R30;');
    end;


    local procedure Initialize(StartDayNo: Integer)
    var
        Log: Codeunit "SH Trace";
        Walker: Codeunit "LT CR Day Walker";
    begin
        Log.Reset();
        Walker.SetDays(60, StartDayNo);
    end;


    // Opens the day list on day StartDayNo of 60 by OpenView, moves by Moves (N: Next, P: Previous), then closes it. Verifies the
    // day the list shows before the close (ExpectedDay), the log of the moves (ExpectedWalk) and the log of the close (ExpectedClose).
    local procedure CR_VerifyClose(StartDayNo: Integer; Moves: Text; ExpectedDay: Text; ExpectedWalk: Text; ExpectedClose: Text)
    var
        List: TestPage "LT CR Day List";
        Log: Codeunit "SH Trace";
        Walker: Codeunit "LT CR Day Walker";
        Observer: Codeunit "Probe Observer";
        I: Integer;
        Walk: Text;
    begin
        Initialize(StartDayNo);
        Observer.Expect('day', ExpectedDay);
        Observer.Expect('walk', ExpectedWalk);
        Observer.Expect('close', ExpectedClose);
        List.OpenView();
        Log.Take();
        for I := 1 to StrLen(Moves) do
            if Moves[I] = 'N' then
                Walk += 'N' + Format(List.Next()) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],'
            else
                Walk += 'P' + Format(List.Previous()) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
        Observer.Observe('day', List."Day No.".Value());
        Observer.Observe('walk', Walk);
        List.Close();
        Observer.Observe('close', Log.Take());
        Walker.SetDays(0, 0);
        Observer.Verify();
    end;

}

codeunit 50121 "PG ST Insert Timing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        TypeThree: Boolean;

    local procedure Seed()
    var
        Head: Record "PG SK Head";
        Line: Record "PG SR Line";
        LineW: Record "PG ST Line W";
    begin
        Line.DeleteAll();
        LineW.DeleteAll();
        Head.DeleteAll();
        Head.Code := 'H1';
        Head.Insert();
        Head.Code := 'H2';
        Head.Insert();
        AddLine(10000, 20);
        AddLine(20000, 40);
        AddLine(30000, 10);
        AddLine(40000, 30);
        TypeThree := false;
        Log.Take();
    end;


    local procedure AddLine(LineNo: Integer; SeqNo: Integer)
    var
        Line: Record "PG SR Line";
        LineW: Record "PG ST Line W";
    begin
        Line.Init();
        Line."Head Code" := 'H1';
        Line."Line No." := LineNo;
        Line."Seq No." := SeqNo;
        Line.Descr := 'old';
        Line.Insert();
        LineW.TransferFields(Line);
        LineW.Insert();
    end;


    local procedure Lines(HeadCode: Code[10]) Result: Text
    var
        Line: Record "PG SR Line";
    begin
        Line.SetRange("Head Code", HeadCode);
        if Line.FindSet() then
            repeat
                Result += Format(Line."Line No.") + '/' + Format(Line."Seq No.") + '=' + Line.Descr + ':' + Format(Line.Qty) + ' ';
            until Line.Next() = 0;
        Result := '[' + Result + ']';
    end;


    [Test]
    procedure Timing_Card_Two_DescrSeq()
    var
        Card: TestPage "PG ST Card";
    begin
        Log.Reset();
        Log.SetSeparator(' | ', true);
        Observer.Discard();
        Seed();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Card.Lines.Last();
        Log.Take();
        Card.Lines.New();
        Observer.Observe('1 New', '[' + Log.Take() + ']');
        Card.Lines.Descr.SetValue('a');
        Observer.Observe('2 Descr SetValue a', '[' + Log.Take() + ']');
        Card.Lines."Seq No.".SetValue(25);
        Observer.Observe('3 Seq No  SetValue 25', '[' + Log.Take() + ']');
        Observer.Observe('shown', Card.Lines."Line No.".Value + ' ' + Card.Lines."Seq No.".Value + ' ' + Card.Lines.Descr.Value + ' ' + Card.Lines.Qty.Value);
        Card.Close();
        Observer.Observe('close', '[' + Log.Take() + ']');
        Observer.Observe('lines', Lines('H1'));
        Observer.Expect('1 New', '[NEW 0 x=20000 below=Yes]');
        Observer.Expect('2 Descr SetValue a', '[]');
        Observer.Expect('3 Seq No  SetValue 25', '[INS 35000 x=20000 below=Yes | T-I 35000]');
        Observer.Expect('shown', '35000 25 a 0.00');
        Observer.Expect('close', '[]');
        Observer.Expect('lines', '[10000/20=old:0 20000/40=old:0 30000/10=old:0 35000/25=a:0 40000/30=old:0 ]');
        Observer.Verify();
    end;

}

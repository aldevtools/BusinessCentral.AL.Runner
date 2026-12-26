codeunit 50120 "SQ Prices MainA"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SQ Log Mgt";

    [Test]
    procedure SQ_A_KStart_View_Nofilt()
    begin
        Check(CellA(true, 1, 'nofilt'),
            'open=W0:C:W0|at=W0|set=ok|log=A:start W0;A:updated W0;A:done W0 g0=----,g2=x--;C:W0|cur=W0|first=Yes:W0:|rows=W0,X0,R1,R2,R3,Q1,T1,|next=Yes:X0:C:X0|next2=Yes:R1:C:R1');
    end;

    [Test]
    procedure SQ_A_KStart_Edit_Nofilt()
    begin
        Check(CellA(false, 1, 'nofilt'),
            'open=W0:C:W0|at=W0|set=ok|log=A:start W0;A:updated W0;A:done W0 g0=----,g2=x--;C:W0|cur=W0|first=Yes:W0:|rows=W0,X0,R1,R2,R3,Q1,T1,,|next=Yes:X0:C:X0|next2=Yes:R1:C:R1');
    end;

    // Reads only, then a row that stays and is not the first of the view: not measured, main's behavior.
    [Test]
    procedure ReadsOnly_GoToKey_LaterRowStays_A()
    var
        Price: Record "SQ Price";
        P: TestPage "SQ Prices A";
        Result: Text;
    begin
        Log.Seed();
        ResetA();
        Log.Clear();
        P.OpenEdit();
        Price.SetRange(Tag, 'R2');
        Price.FindFirst();
        P.GoToKey(Price."Item No.", Price."Sales Type", Price."Sales Code", Price."Starting Date", Price."Minimum Quantity");
        Log.Clear();
        P.StartingDateFilter.SetValue('..' + Format(WorkDate()));
        Result := 'cur=' + P.Tag.Value() + ':' + Log.Take();
        Result += '|first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
        Check(Result, 'cur=R2:C:R2|first=Yes:W0:C:W0');
    end;

    // The same with two log clears between the calls: still reads only, so still main's behavior.
    [Test]
    procedure ReadsOnly_GoToKey_TwoGaps_LaterRowStays_A()
    var
        Price: Record "SQ Price";
        P: TestPage "SQ Prices A";
        Result: Text;
    begin
        Log.Seed();
        ResetA();
        Log.Clear();
        P.OpenEdit();
        Log.Clear();
        Price.SetRange(Tag, 'R2');
        Price.FindFirst();
        P.GoToKey(Price."Item No.", Price."Sales Type", Price."Sales Code", Price."Starting Date", Price."Minimum Quantity");
        Log.Clear();
        P.StartingDateFilter.SetValue('..' + Format(WorkDate()));
        Result := 'cur=' + P.Tag.Value() + ':' + Log.Take();
        Result += '|first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
        Check(Result, 'cur=R2:C:R2|first=Yes:W0:C:W0');
    end;

    // Last() before, and an OnValidate that leaves every filter as it was: the rows are not read again for it.
    [Test]
    procedure FiltersUnchanged_AfterLast_A()
    var
        P: TestPage "SQ Prices A";
        Result: Text;
    begin
        Log.Seed();
        ResetA();
        Log.Clear();
        P.OpenEdit();
        P.Last();
        Log.Clear();
        P.StartingDateFilter.SetValue('');
        Result := 'cur=' + P.Tag.Value() + ':' + Log.Take();
        Result += '|first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
        Check(Result, 'cur=T1:C:T1|first=Yes:W0:C:W0');
    end;

    // No row stays: under OpenEdit a Decimal of the blank line reads 0.00, under OpenView blank (the RP_DateEmpty cells).
    [Test]
    procedure DecimalOnEmptyView_Edit_A()
    begin
        Check(DecimalOnEmptyView(false), 'at=5.00|cur=0.00|first=No:0.00|next=No:0.00|assert=ok|dec=0');
    end;

    [Test]
    procedure DecimalOnEmptyView_View_A()
    begin
        Check(DecimalOnEmptyView(true), 'at=5.00|cur=|first=No:|next=No:|assert=ok|dec=0');
    end;

    // The row leaves by a filter in another filter group, by one on a FlowField, and after a call that failed: not measured.
    [Test]
    procedure FilterGroup4_A()
    var
        P: TestPage "SQ Prices A";
    begin
        Log.Seed();
        ResetA();
        P.OpenEdit();
        P.KGroup4.SetValue(true);
        Error('OBS cur=%1', P.Tag.Value());
    end;

    [Test]
    procedure FlowFieldFilter_A()
    var
        P: TestPage "SQ Prices A";
    begin
        Log.Seed();
        ResetA();
        P.OpenEdit();
        P.KFlow.SetValue(true);
        Error('OBS cur=%1', P.Tag.Value());
    end;

    [Test]
    procedure FailedCallBefore_A()
    var
        P: TestPage "SQ Prices A";
    begin
        Log.Seed();
        ResetA();
        P.OpenEdit();
        asserterror P.KStart.SetValue('no boolean');
        P.KEnd.SetValue(true);
        Error('OBS cur=%1', P.Tag.Value());
    end;

    local procedure DecimalOnEmptyView(ViewMode: Boolean) Result: Text
    var
        P: TestPage "SQ Prices A";
    begin
        Log.Seed();
        ResetA();
        OpenA(P, ViewMode);
        Result := 'at=' + P."Unit Price".Value();
        P.StartingDateFilter.SetValue(Format(DMY2Date(1, 1, 1900)));
        Result += '|cur=' + P."Unit Price".Value();
        Result += '|first=' + Format(P.First()) + ':' + P."Unit Price".Value();
        Result += '|next=' + Format(P.Next()) + ':' + P."Unit Price".Value();
        if ViewMode then
            P."Unit Price".AssertEquals('')
        else
            P."Unit Price".AssertEquals(0);
        Result += '|assert=ok|dec=' + Format(P."Unit Price".AsDecimal());
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('OBS %1', Actual);
    end;

    [TryFunction]
    local procedure TrySetA(var P: TestPage "SQ Prices A"; Kind: Integer; Active: Boolean)
    begin
        case Kind of
            0:
                P.OnlyValid.SetValue(Active);
            1:
                P.KStart.SetValue(Active);
            2:
                P.KEnd.SetValue(Active);
            3:
                P.KGroup0.SetValue(Active);
            4:
                P.KBefore.SetValue(Active);
            5:
                P.KPrice.SetValue(Active);
        end;
    end;

    local procedure OpenA(var P: TestPage "SQ Prices A"; ViewMode: Boolean)
    begin
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
    end;

    // SaveValues keeps the header values between opens: every run starts from a page whose saved values are all off.
    local procedure ResetA()
    var
        P: TestPage "SQ Prices A";
    begin
        P.OpenEdit();
        P.SalesTypeFilter.SetValue(4);
        P.ItemNoFilterCtrl.SetValue('');
        P.OnlyValid.SetValue(false);
        P.KStart.SetValue(false);
        P.KEnd.SetValue(false);
        P.KGroup0.SetValue(false);
        P.KBefore.SetValue(false);
        P.KPrice.SetValue(false);
        P.Close();
    end;

    local procedure PrepA(var P: TestPage "SQ Prices A"; ViewMode: Boolean; Kind: Integer; Scen: Text) Result: Text
    var
        SetText: Text;
    begin
        Log.Seed();
        ResetA();
        Log.Clear();
        OpenA(P, ViewMode);
        Result := 'open=' + P.Tag.Value() + ':' + Log.Take();
        if Scen <> 'nofilt' then begin
            P.SalesTypeFilter.SetValue(2);
            Result += '|type=' + P.Tag.Value() + ':' + Log.Take();
            case Scen of
                'empty':
                    P.ItemNoFilterCtrl.SetValue('I2');
                'single':
                    P.ItemNoFilterCtrl.SetValue('I3');
                else
                    P.ItemNoFilterCtrl.SetValue('I1');
            end;
            Result += '|item=' + P.Tag.Value() + ':' + Log.Take();
        end;
        case Scen of
            'last':
                P.Last();
            'kept':
                P.Next();
        end;
        Result += '|at=' + P.Tag.Value();
        Log.Clear();
        if TrySetA(P, Kind, true) then
            SetText := 'ok'
        else
            SetText := GetLastErrorText();
        ClearLastError();
        Result += '|set=' + SetText + '|log=' + Log.Take() + '|cur=' + P.Tag.Value();
        if Scen = 'off' then begin
            if TrySetA(P, Kind, false) then;
            ClearLastError();
            Result += '|off=' + P.Tag.Value() + ':' + Log.Take();
        end;
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice from the row the page stands on.
    local procedure CellA(ViewMode: Boolean; Kind: Integer; Scen: Text) Result: Text
    var
        P: TestPage "SQ Prices A";
        P2: TestPage "SQ Prices A";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := PrepA(P, ViewMode, Kind, Scen);
        Moved := P.First();
        Result += '|first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();

        PrepA(P2, ViewMode, Kind, Scen);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

codeunit 50130 "SQ Prices A Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SQ Log Mgt";

    [Test]
    procedure SQ_A_KBefore_Edit_Kept()
    begin
        Check(CellA(false, 4, 'kept'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R2|set=ok|log=A:start R2;A:updated R2;A:done R2 g0=xx--,g2=xx-;C:R2|cur=R2|first=Yes:R2:|rows=R2,R3,,|next=Yes:R3:C:R3|next2=Yes::C:');
    end;

    [Test]
    procedure SQ_A_KStart_View_Kept()
    begin
        Check(CellA(true, 1, 'kept'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R2|set=ok|log=A:start R2;A:updated R2;A:done R2 g0=xx--,g2=x--;C:R2|cur=R2|first=Yes:R1:C:R1|rows=R1,R2,R3,|next=Yes:R3:C:R3|next2=No:R3:');
    end;

    [Test]
    procedure SQ_A_KStart_Edit_Off()
    begin
        Check(CellA(false, 1, 'off'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R1|set=ok|log=A:start R1;A:updated R1;A:done R1 g0=xx--,g2=x--;C:R1|cur=R1|off=R1:A:start R1;A:updated R1;A:done R1 g0=xx--,g2=---;C:R1|first=Yes:R1:|rows=R1,R2,R3,R4,,|next=Yes:R2:C:R2|next2=Yes:R3:C:R3');
    end;

    [Test]
    procedure SQ_A_KBefore_View_Off()
    begin
        Check(CellA(true, 4, 'off'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R1|set=ok|log=A:start R1;A:updated R1;A:done R1 g0=xx--,g2=xx-;C:R2|cur=R2|off=R2:A:start R2;A:updated R2;A:done R2 g0=xx--,g2=---;C:R2|first=Yes:R1:C:R1|rows=R1,R2,R3,R4,|next=Yes:R3:C:R3|next2=Yes:R4:C:R4');
    end;

    [Test]
    procedure SQ_A_KBefore_Edit_Last()
    begin
        Check(CellA(false, 4, 'last'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R4|set=ok|log=A:start R4;A:updated R4;A:done R4 g0=xx--,g2=xx-;C:R3|cur=R3|first=Yes:R2:C:R2|rows=R2,R3,,|next=Yes::C:|next2=No::');
    end;

    [Test]
    procedure SQ_A_KEnd_View_Last()
    begin
        Check(CellA(true, 2, 'last'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R4|set=ok|log=A:start R4;A:updated R4;A:done R4 g0=xx--,g2=-x-;C:R4|cur=R4|first=Yes:R2:C:R2|rows=R2,R3,R4,|next=No:R4:|next2=No:R4:');
    end;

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

    [Test]
    procedure SQ_A_OnlyValid_View_Empty()
    begin
        Check(CellA(true, 0, 'empty'),
            'open=W0:C:W0|type=W0:C:W0|item=Q1:C:Q1|at=Q1|set=ok|log=A:start Q1;A:updated Q1;A:done Q1 g0=xx--,g2=xx-|cur=|first=No::|rows=|next=No::|next2=No::');
    end;

    [Test]
    procedure SQ_A_OnlyValid_Edit_Empty()
    begin
        Check(CellA(false, 0, 'empty'),
            'open=W0:C:W0|type=W0:C:W0|item=Q1:C:Q1|at=Q1|set=ok|log=A:start Q1;A:updated Q1;A:done Q1 g0=xx--,g2=xx-;C:;C:|cur=|first=No::|rows=|next=No::|next2=No::');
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
        Error('OBS %1', Result);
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
        Error('OBS %1', Result);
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

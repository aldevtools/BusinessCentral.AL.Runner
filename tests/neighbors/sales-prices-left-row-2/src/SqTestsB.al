codeunit 50131 "SQ Prices B Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SQ Log Mgt";

    [Test]
    procedure SQ_B_OnlyValid_View_Empty()
    begin
        Check(CellB(true, 0, 'empty'),
            'open=W0:C:W0|type=W0:C:W0|item=Q1:C:Q1|at=Q1|set=ok|log=A:start Q1;A:updated Q1;A:done Q1 g0=xx--,g2=xx-|cur=|first=No::|rows=|next=No::|next2=No::');
    end;

    [Test]
    procedure SQ_B_OnlyValid_Edit_Empty()
    begin
        Check(CellB(false, 0, 'empty'),
            'open=W0:C:W0|type=W0:C:W0|item=Q1:C:Q1|at=Q1|set=ok|log=A:start Q1;A:updated Q1;A:done Q1 g0=xx--,g2=xx-;C:;C:|cur=|first=No::|rows=|next=No::|next2=No::');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('OBS %1', Actual);
    end;

    [TryFunction]
    local procedure TrySetB(var P: TestPage "SQ Prices B"; Kind: Integer; Active: Boolean)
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

    local procedure OpenB(var P: TestPage "SQ Prices B"; ViewMode: Boolean)
    begin
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
    end;

    // SaveValues keeps the header values between opens: every run starts from a page whose saved values are all off.
    local procedure ResetB()
    var
        P: TestPage "SQ Prices B";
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

    local procedure PrepB(var P: TestPage "SQ Prices B"; ViewMode: Boolean; Kind: Integer; Scen: Text) Result: Text
    var
        SetText: Text;
    begin
        Log.Seed();
        ResetB();
        Log.Clear();
        OpenB(P, ViewMode);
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
        if TrySetB(P, Kind, true) then
            SetText := 'ok'
        else
            SetText := GetLastErrorText();
        ClearLastError();
        Result += '|set=' + SetText + '|log=' + Log.Take() + '|cur=' + P.Tag.Value();
        if Scen = 'off' then begin
            if TrySetB(P, Kind, false) then;
            ClearLastError();
            Result += '|off=' + P.Tag.Value() + ':' + Log.Take();
        end;
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice from the row the page stands on.
    local procedure CellB(ViewMode: Boolean; Kind: Integer; Scen: Text) Result: Text
    var
        P: TestPage "SQ Prices B";
        P2: TestPage "SQ Prices B";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := PrepB(P, ViewMode, Kind, Scen);
        Moved := P.First();
        Result += '|first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();

        PrepB(P2, ViewMode, Kind, Scen);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

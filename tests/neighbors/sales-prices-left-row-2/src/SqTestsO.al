codeunit 50134 "SQ Prices O Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SQ Log Mgt";

    [Test]
    procedure SQ_O_KBefore_Edit_Kept()
    begin
        Check(CellO(false, 4, 'kept'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R2|set=ok|log=A:start R2;A:updated R2;A:done R2 g0=xx--,g2=xx-;C:R2|cur=R2|first=Yes:R2:|rows=R2,R3,,|next=Yes:R3:C:R3|next2=Yes::C:');
    end;

    [Test]
    procedure SQ_O_KStart_Edit_Last()
    begin
        Check(CellO(false, 1, 'last'),
            'open=W0:C:W0|type=W0:C:W0|item=R1:C:R1|at=R4|set=ok|log=A:start R4;A:updated R4;A:done R4 g0=xx--,g2=x--;C:R3|cur=R3|first=Yes:R1:C:R1|rows=R1,R2,R3,,|next=Yes::C:|next2=No::');
    end;

    [Test]
    procedure SQ_O_KStart_View_Nofilt()
    begin
        Check(CellO(true, 1, 'nofilt'),
            'open=W0:C:W0|at=W0|set=ok|log=A:start W0;A:updated W0;A:done W0 g0=----,g2=x--;C:W0|cur=W0|first=Yes:W0:|rows=W0,X0,R1,R2,R3,Q1,T1,|next=Yes:X0:C:X0|next2=Yes:R1:C:R1');
    end;

    [Test]
    procedure SQ_O_KStart_Edit_Nofilt()
    begin
        Check(CellO(false, 1, 'nofilt'),
            'open=W0:C:W0|at=W0|set=ok|log=A:start W0;A:updated W0;A:done W0 g0=----,g2=x--;C:W0|cur=W0|first=Yes:W0:|rows=W0,X0,R1,R2,R3,Q1,T1,,|next=Yes:X0:C:X0|next2=Yes:R1:C:R1');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('OBS %1', Actual);
    end;

    [TryFunction]
    local procedure TrySetO(var P: TestPage "SQ Prices O"; Kind: Integer; Active: Boolean)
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

    local procedure OpenO(var P: TestPage "SQ Prices O"; ViewMode: Boolean)
    begin
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
    end;

    // SaveValues keeps the header values between opens: every run starts from a page whose saved values are all off.
    local procedure ResetO()
    var
        P: TestPage "SQ Prices O";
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

    local procedure PrepO(var P: TestPage "SQ Prices O"; ViewMode: Boolean; Kind: Integer; Scen: Text) Result: Text
    var
        SetText: Text;
    begin
        Log.Seed();
        ResetO();
        Log.Clear();
        OpenO(P, ViewMode);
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
        if TrySetO(P, Kind, true) then
            SetText := 'ok'
        else
            SetText := GetLastErrorText();
        ClearLastError();
        Result += '|set=' + SetText + '|log=' + Log.Take() + '|cur=' + P.Tag.Value();
        if Scen = 'off' then begin
            if TrySetO(P, Kind, false) then;
            ClearLastError();
            Result += '|off=' + P.Tag.Value() + ':' + Log.Take();
        end;
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice from the row the page stands on.
    local procedure CellO(ViewMode: Boolean; Kind: Integer; Scen: Text) Result: Text
    var
        P: TestPage "SQ Prices O";
        P2: TestPage "SQ Prices O";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := PrepO(P, ViewMode, Kind, Scen);
        Moved := P.First();
        Result += '|first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();

        PrepO(P2, ViewMode, Kind, Scen);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

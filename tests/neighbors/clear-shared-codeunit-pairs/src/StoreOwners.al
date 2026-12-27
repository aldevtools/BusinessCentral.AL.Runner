// Neighbors of ClearAll in an owner over the five stores of assumption clear-all-store-owners-and-states: four owners and
// fifteen ways to reach the ClearAll or to leave the store, one store each. The expected values are those of a local
// BC 28.5 for the same app; no value here is a pin. The stores stay refused while a routine of the store runs and while a
// record outside shares the store's table (except the register's pinned cells).

table 70450 "CLB Row" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
enum 70451 "CLV Kind" { value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }
codeunit 70452 "CLR Nested" { var N: Integer; procedure Set(V: Integer) begin N := V; end; procedure Get(): Integer begin exit(N); end; }
codeunit 70453 "CLB Store"
{
    var
        Rows: Record "CLB Row" temporary;
        Refs: array[2, 3] of RecordRef;
        Ints: array[3] of Integer;

    procedure Write(V: Integer)
    begin
        Rows."No." := V;
        Rows.Insert();
        if Refs[1, 1].Number() = 0 then
            Refs[1, 1].Open(70450, true);
        Ints[1] := V;
    end;

    procedure Empty()
    begin
        Rows.DeleteAll();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('rows=%1 ref=%2 int=%3', Rows.Count(), Refs[1, 1].Number(), Ints[1]));
    end;
}

interface "NCF Store"
{
    procedure Touch();
    procedure EmptyRows();
    procedure ShareRows(var R: Record "CLB Row" temporary);
    procedure CallBack(O: Interface "NCF Owner");
    procedure SetScalars(V: Integer);
    procedure Write(V: Integer);
    procedure State(): Text;
}

interface "NCF Owner"
{
    procedure Fresh(S: Integer; var I: Interface "NCF Store");
    procedure FreshCodeunit(S: Integer; var Plus2: Codeunit "NCF Plus"; var Wrap2: Codeunit "NCF Wrap"; var TwoDim2: Codeunit "NCF TwoDim"; var Reg2: Codeunit "NCF Reg"; var Price2: Codeunit "NCF Price");
    procedure ClearAllGlobals();
    procedure WriteX(S: Integer; V: Integer);
    procedure StateX(S: Integer): Text;
}

codeunit 70400 "NCF Plus" implements "NCF Store"
{
    var
        Rows: Record "CLB Row" temporary;
        Refs: array[2, 3] of RecordRef;
        Ints: array[3] of Integer;
        N: Integer;

    procedure Touch()
    begin
    end;

    procedure SetScalars(V: Integer)
    begin
        Ints[1] := V;
        N := V;
    end;

    procedure Write(V: Integer)
    begin
        Rows.Init();
        Rows."No." := V;
        Rows.Insert();
        if Refs[1, 1].Number() = 0 then
            Refs[1, 1].Open(Database::"CLB Row", true);
        SetScalars(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('rows=%1 ref11=%2 int1=%3 n=%4', Rows.Count(), Refs[1, 1].Number(), Ints[1], N));
    end;

    procedure EmptyRows()
    begin
        Rows.DeleteAll();
    end;

    procedure ShareRows(var R: Record "CLB Row" temporary)
    begin
        R.Copy(Rows, true);
    end;

    procedure CallBack(O: Interface "NCF Owner")
    begin
        O.ClearAllGlobals();
    end;
}

codeunit 70401 "NCF Wrap" implements "NCF Store"
{
    var
        X: Codeunit "CLB Store";
        N: Integer;

    procedure Touch()
    begin
    end;

    procedure SetScalars(V: Integer)
    begin
        N := V;
    end;

    procedure Write(V: Integer)
    begin
        X.Write(V);
        SetScalars(V);
    end;

    procedure State(): Text
    begin
        exit(X.State() + ' n=' + Format(N));
    end;

    procedure Inner(var Y: Codeunit "CLB Store")
    begin
        Y := X;
    end;

    procedure EmptyRows()
    begin
        X.Empty();
    end;

    procedure ShareRows(var R: Record "CLB Row" temporary)
    begin
        
    end;

    procedure CallBack(O: Interface "NCF Owner")
    begin
        O.ClearAllGlobals();
    end;
}

codeunit 70402 "NCF TwoDim" implements "NCF Store"
{
    var
        Rows: array[2, 2] of Record "CLB Row" temporary;
        Ints: array[2] of Integer;

    procedure Touch()
    begin
    end;

    procedure SetScalars(V: Integer)
    begin
        Ints[1] := V;
    end;

    procedure Write(V: Integer)
    begin
        Rows[1, 2].Init();
        Rows[1, 2]."No." := V;
        Rows[1, 2].Insert();
        SetScalars(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('rows=%1 int1=%2', Rows[1, 2].Count(), Ints[1]));
    end;

    procedure EmptyRows()
    begin
        Rows[1, 2].DeleteAll();
    end;

    procedure ShareRows(var R: Record "CLB Row" temporary)
    begin
        R.Copy(Rows[1, 2], true);
    end;

    procedure CallBack(O: Interface "NCF Owner")
    begin
        O.ClearAllGlobals();
    end;
}

codeunit 70403 "NCF Reg" implements "NCF Store"
{
    TableNo = "CLB Row";

    var
        Rows: Record "CLB Row" temporary;
        Other: Record "CLB Row";
        Dec: Decimal;
        Flag: Boolean;
        Cd: Code[20];
        Nested: Codeunit "CLR Nested";

    procedure Touch()
    begin
    end;

    procedure SetScalars(V: Integer)
    begin
        Other.SetRange("No.", V);
        Dec := V + 0.5;
        Flag := true;
        Cd := 'MARK';
        Nested.Set(V);
    end;

    procedure Write(V: Integer)
    begin
        Rows.Init();
        Rows."No." := V;
        Rows.Insert();
        SetScalars(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('rows=%1 filter=%2 dec=%3 flag=%4 code=%5 nested=%6',
            Rows.Count(), Other.GetFilters(), Format(Dec, 0, 9), Format(Flag, 0, 9), Cd, Nested.Get()));
    end;

    procedure EmptyRows()
    begin
        Rows.DeleteAll();
    end;

    procedure ShareRows(var R: Record "CLB Row" temporary)
    begin
        R.Copy(Rows, true);
    end;

    procedure CallBack(O: Interface "NCF Owner")
    begin
        O.ClearAllGlobals();
    end;
}

codeunit 70404 "NCF Price" implements "NCF Store"
{
    var
        Rows: Record "CLB Row" temporary;
        Kind: Enum "CLV Kind";
        Int: Integer;
        LblC: Label 'store label', Comment = 'a comment';

    procedure Touch()
    begin
    end;

    procedure SetScalars(V: Integer)
    begin
        Kind := Kind::Beta;
        Int := V;
    end;

    procedure Write(V: Integer)
    begin
        Rows.Init();
        Rows."No." := V;
        Rows.Insert();
        SetScalars(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('rows=%1 kind=%2 int=%3 label=%4', Rows.Count(), Kind.AsInteger(), Int, LblC));
    end;

    procedure EmptyRows()
    begin
        Rows.DeleteAll();
    end;

    procedure ShareRows(var R: Record "CLB Row" temporary)
    begin
        R.Copy(Rows, true);
    end;

    procedure CallBack(O: Interface "NCF Owner")
    begin
        O.ClearAllGlobals();
    end;
}

codeunit 70405 "NCF Plain Owner" implements "NCF Owner"
{
    var
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";

    trigger OnRun()
    begin
        ClearAll();
    end;

    [TryFunction]
    procedure TryClear()
    begin
        ClearAll();
    end;

    procedure Fresh(S: Integer; var I: Interface "NCF Store")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                I := Plus;
            2:
                I := Wrap;
            3:
                I := TwoDim;
            4:
                I := Reg;
            5:
                I := Price;
        end;
    end;

    procedure FreshCodeunit(S: Integer; var Plus2: Codeunit "NCF Plus"; var Wrap2: Codeunit "NCF Wrap"; var TwoDim2: Codeunit "NCF TwoDim"; var Reg2: Codeunit "NCF Reg"; var Price2: Codeunit "NCF Price")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                Plus2 := Plus;
            2:
                Wrap2 := Wrap;
            3:
                TwoDim2 := TwoDim;
            4:
                Reg2 := Reg;
            5:
                Price2 := Price;
        end;
    end;

    procedure ClearAllGlobals()
    begin
        ClearAll();
    end;

    procedure WriteX(S: Integer; V: Integer)
    begin
        case S of
            1:
                Plus.Write(V);
            2:
                Wrap.Write(V);
            3:
                TwoDim.Write(V);
            4:
                Reg.Write(V);
            5:
                Price.Write(V);
        end;
    end;

    procedure StateX(S: Integer): Text
    begin
        case S of
            1:
                exit(Plus.State());
            2:
                exit(Wrap.State());
            3:
                exit(TwoDim.State());
            4:
                exit(Reg.State());
            5:
                exit(Price.State());
        end;
    end;
}

codeunit 70406 "NCF SI Owner" implements "NCF Owner"
{
    SingleInstance = true;

    var
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";

    trigger OnRun()
    begin
        ClearAll();
    end;

    [TryFunction]
    procedure TryClear()
    begin
        ClearAll();
    end;

    procedure Fresh(S: Integer; var I: Interface "NCF Store")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                I := Plus;
            2:
                I := Wrap;
            3:
                I := TwoDim;
            4:
                I := Reg;
            5:
                I := Price;
        end;
    end;

    procedure FreshCodeunit(S: Integer; var Plus2: Codeunit "NCF Plus"; var Wrap2: Codeunit "NCF Wrap"; var TwoDim2: Codeunit "NCF TwoDim"; var Reg2: Codeunit "NCF Reg"; var Price2: Codeunit "NCF Price")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                Plus2 := Plus;
            2:
                Wrap2 := Wrap;
            3:
                TwoDim2 := TwoDim;
            4:
                Reg2 := Reg;
            5:
                Price2 := Price;
        end;
    end;

    procedure ClearAllGlobals()
    begin
        ClearAll();
    end;

    procedure WriteX(S: Integer; V: Integer)
    begin
        case S of
            1:
                Plus.Write(V);
            2:
                Wrap.Write(V);
            3:
                TwoDim.Write(V);
            4:
                Reg.Write(V);
            5:
                Price.Write(V);
        end;
    end;

    procedure StateX(S: Integer): Text
    begin
        case S of
            1:
                exit(Plus.State());
            2:
                exit(Wrap.State());
            3:
                exit(TwoDim.State());
            4:
                exit(Reg.State());
            5:
                exit(Price.State());
        end;
    end;
}

codeunit 70407 "NCF Normal Owner" implements "NCF Owner"
{
    Subtype = Normal;

    var
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";

    trigger OnRun()
    begin
        ClearAll();
    end;

    [TryFunction]
    procedure TryClear()
    begin
        ClearAll();
    end;

    procedure Fresh(S: Integer; var I: Interface "NCF Store")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                I := Plus;
            2:
                I := Wrap;
            3:
                I := TwoDim;
            4:
                I := Reg;
            5:
                I := Price;
        end;
    end;

    procedure FreshCodeunit(S: Integer; var Plus2: Codeunit "NCF Plus"; var Wrap2: Codeunit "NCF Wrap"; var TwoDim2: Codeunit "NCF TwoDim"; var Reg2: Codeunit "NCF Reg"; var Price2: Codeunit "NCF Price")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                Plus2 := Plus;
            2:
                Wrap2 := Wrap;
            3:
                TwoDim2 := TwoDim;
            4:
                Reg2 := Reg;
            5:
                Price2 := Price;
        end;
    end;

    procedure ClearAllGlobals()
    begin
        ClearAll();
    end;

    procedure WriteX(S: Integer; V: Integer)
    begin
        case S of
            1:
                Plus.Write(V);
            2:
                Wrap.Write(V);
            3:
                TwoDim.Write(V);
            4:
                Reg.Write(V);
            5:
                Price.Write(V);
        end;
    end;

    procedure StateX(S: Integer): Text
    begin
        case S of
            1:
                exit(Plus.State());
            2:
                exit(Wrap.State());
            3:
                exit(TwoDim.State());
            4:
                exit(Reg.State());
            5:
                exit(Price.State());
        end;
    end;
}

codeunit 70408 "NCF TableNo Owner" implements "NCF Owner"
{
    TableNo = "CLB Row";

    var
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";

    trigger OnRun()
    begin
        ClearAll();
    end;

    [TryFunction]
    procedure TryClear()
    begin
        ClearAll();
    end;

    procedure Fresh(S: Integer; var I: Interface "NCF Store")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                I := Plus;
            2:
                I := Wrap;
            3:
                I := TwoDim;
            4:
                I := Reg;
            5:
                I := Price;
        end;
    end;

    procedure FreshCodeunit(S: Integer; var Plus2: Codeunit "NCF Plus"; var Wrap2: Codeunit "NCF Wrap"; var TwoDim2: Codeunit "NCF TwoDim"; var Reg2: Codeunit "NCF Reg"; var Price2: Codeunit "NCF Price")
    begin
        Clear(Plus);
        Clear(Wrap);
        Clear(TwoDim);
        Clear(Reg);
        Clear(Price);
        case S of
            1:
                Plus2 := Plus;
            2:
                Wrap2 := Wrap;
            3:
                TwoDim2 := TwoDim;
            4:
                Reg2 := Reg;
            5:
                Price2 := Price;
        end;
    end;

    procedure ClearAllGlobals()
    begin
        ClearAll();
    end;

    procedure WriteX(S: Integer; V: Integer)
    begin
        case S of
            1:
                Plus.Write(V);
            2:
                Wrap.Write(V);
            3:
                TwoDim.Write(V);
            4:
                Reg.Write(V);
            5:
                Price.Write(V);
        end;
    end;

    procedure StateX(S: Integer): Text
    begin
        case S of
            1:
                exit(Plus.State());
            2:
                exit(Wrap.State());
            3:
                exit(TwoDim.State());
            4:
                exit(Reg.State());
            5:
                exit(Price.State());
        end;
    end;
}

codeunit 70455 "NCF Raiser"
{
    procedure Raise(O: Interface "NCF Owner")
    begin
        OnClear(O);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnClear(O: Interface "NCF Owner")
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NCF Raiser", OnClear, '', false, false)]
    local procedure ClearFromSubscriber(O: Interface "NCF Owner")
    begin
        O.ClearAllGlobals();
    end;
}

codeunit 70460 "NCF Twice Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Twice_PlainOwner_Plus()
    var
        Got: Text;
    begin
        Got := Twice_PlainOwner_Plus_Run();
        if Got <> 'rows=1 ref11=0 int1=0 n=0|rows=1 ref11=0 int1=0 n=0|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure Twice_PlainOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.ClearAllGlobals();
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    [Test]
    procedure Twice_SIOwner_Wrap()
    var
        Got: Text;
    begin
        Got := Twice_SIOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0 n=0|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure Twice_SIOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.ClearAllGlobals();
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure Twice_NormalOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := Twice_NormalOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure Twice_NormalOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.ClearAllGlobals();
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure Twice_TableNoOwner_Reg()
    var
        Got: Text;
    begin
        Got := Twice_TableNoOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure Twice_TableNoOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.ClearAllGlobals();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70461 "NCF WriteClearWriteClear Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WriteClearWriteClear_PlainOwner_Wrap()
    var
        Got: Text;
    begin
        Got := WriteClearWriteClear_PlainOwner_Wrap_Run();
        if Got <> 'rows=2 ref=0 int=0 n=0|rows=2 ref=0 int=0 n=0|rows=3 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure WriteClearWriteClear_PlainOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.WriteX(2, 4);
        O.ClearAllGlobals();
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure WriteClearWriteClear_SIOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := WriteClearWriteClear_SIOwner_TwoDim_Run();
        if Got <> 'rows=2 int1=0|rows=2 int1=0|rows=3 int1=5' then
            Error('got %1', Got);
    end;

    local procedure WriteClearWriteClear_SIOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.WriteX(3, 4);
        O.ClearAllGlobals();
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure WriteClearWriteClear_NormalOwner_Reg()
    var
        Got: Text;
    begin
        Got := WriteClearWriteClear_NormalOwner_Reg_Run();
        if Got <> 'rows=2 filter= dec=0 flag=false code= nested=0|rows=2 filter= dec=0 flag=false code= nested=0|rows=3 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure WriteClearWriteClear_NormalOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.WriteX(4, 4);
        O.ClearAllGlobals();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure WriteClearWriteClear_TableNoOwner_Price()
    var
        Got: Text;
    begin
        Got := WriteClearWriteClear_TableNoOwner_Price_Run();
        if Got <> 'rows=2 kind=0 int=0 label=store label|rows=2 kind=0 int=0 label=store label|rows=3 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure WriteClearWriteClear_TableNoOwner_Price_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.Write(3);
        O.ClearAllGlobals();
        O.WriteX(5, 4);
        O.ClearAllGlobals();
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70462 "NCF EmptiedShared Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EmptiedShared_PlainOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := EmptiedShared_PlainOwner_TwoDim_Run();
        if Got <> 'rows=0 int1=0|rows=0 int1=0|rows=1 int1=5' then
            Error('got %1', Got);
    end;

    local procedure EmptiedShared_PlainOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.Write(3);
        F.EmptyRows();
        O.ClearAllGlobals();
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure EmptiedShared_SIOwner_Reg()
    var
        Got: Text;
    begin
        Got := EmptiedShared_SIOwner_Reg_Run();
        if Got <> 'rows=0 filter= dec=0 flag=false code= nested=0|rows=0 filter= dec=0 flag=false code= nested=0|rows=1 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure EmptiedShared_SIOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        F.EmptyRows();
        O.ClearAllGlobals();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure EmptiedShared_NormalOwner_Price()
    var
        Got: Text;
    begin
        Got := EmptiedShared_NormalOwner_Price_Run();
        if Got <> 'rows=0 kind=0 int=0 label=store label|rows=0 kind=0 int=0 label=store label|rows=1 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure EmptiedShared_NormalOwner_Price_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.Write(3);
        F.EmptyRows();
        O.ClearAllGlobals();
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    [Test]
    procedure EmptiedShared_TableNoOwner_Plus()
    var
        Got: Text;
    begin
        Got := EmptiedShared_TableNoOwner_Plus_Run();
        if Got <> 'rows=0 ref11=0 int1=0 n=0|rows=0 ref11=0 int1=0 n=0|rows=1 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure EmptiedShared_TableNoOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F.Write(3);
        F.EmptyRows();
        O.ClearAllGlobals();
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70463 "NCF EmptiedOwnerOnly Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EmptiedOwnerOnly_PlainOwner_Reg()
    var
        Got: Text;
    begin
        Got := EmptiedOwnerOnly_PlainOwner_Reg_Run();
        if Got <> 'rows=0 filter= dec=0 flag=false code= nested=0' then
            Error('got %1', Got);
    end;

    local procedure EmptiedOwnerOnly_PlainOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        F.EmptyRows();
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(4));
    end;

    [Test]
    procedure EmptiedOwnerOnly_SIOwner_Price()
    var
        Got: Text;
    begin
        Got := EmptiedOwnerOnly_SIOwner_Price_Run();
        if Got <> 'rows=0 kind=0 int=0 label=store label' then
            Error('got %1', Got);
    end;

    local procedure EmptiedOwnerOnly_SIOwner_Price_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.Write(3);
        F.EmptyRows();
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(5));
    end;

    [Test]
    procedure EmptiedOwnerOnly_NormalOwner_Plus()
    var
        Got: Text;
    begin
        Got := EmptiedOwnerOnly_NormalOwner_Plus_Run();
        if Got <> 'rows=0 ref11=0 int1=0 n=0' then
            Error('got %1', Got);
    end;

    local procedure EmptiedOwnerOnly_NormalOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F.Write(3);
        F.EmptyRows();
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(1));
    end;

    [Test]
    procedure EmptiedOwnerOnly_TableNoOwner_Wrap()
    var
        Got: Text;
    begin
        Got := EmptiedOwnerOnly_TableNoOwner_Wrap_Run();
        if Got <> 'rows=0 ref=0 int=0 n=0' then
            Error('got %1', Got);
    end;

    local procedure EmptiedOwnerOnly_TableNoOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.Write(3);
        F.EmptyRows();
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(2));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70464 "NCF ScalarsOwnerOnly Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ScalarsOwnerOnly_PlainOwner_Price()
    var
        Got: Text;
    begin
        Got := ScalarsOwnerOnly_PlainOwner_Price_Run();
        if Got <> 'rows=0 kind=0 int=0 label=store label' then
            Error('got %1', Got);
    end;

    local procedure ScalarsOwnerOnly_PlainOwner_Price_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.SetScalars(3);
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(5));
    end;

    [Test]
    procedure ScalarsOwnerOnly_SIOwner_Plus()
    var
        Got: Text;
    begin
        Got := ScalarsOwnerOnly_SIOwner_Plus_Run();
        if Got <> 'rows=0 ref11=0 int1=0 n=0' then
            Error('got %1', Got);
    end;

    local procedure ScalarsOwnerOnly_SIOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F.SetScalars(3);
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(1));
    end;

    [Test]
    procedure ScalarsOwnerOnly_NormalOwner_Wrap()
    var
        Got: Text;
    begin
        Got := ScalarsOwnerOnly_NormalOwner_Wrap_Run();
        if Got <> 'rows=0 ref=0 int=0 n=0' then
            Error('got %1', Got);
    end;

    local procedure ScalarsOwnerOnly_NormalOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.SetScalars(3);
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(2));
    end;

    [Test]
    procedure ScalarsOwnerOnly_TableNoOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := ScalarsOwnerOnly_TableNoOwner_TwoDim_Run();
        if Got <> 'rows=0 int1=0' then
            Error('got %1', Got);
    end;

    local procedure ScalarsOwnerOnly_TableNoOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.SetScalars(3);
        Clear(F);
        O.ClearAllGlobals();
        exit(O.StateX(3));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70465 "NCF ErrorAfterClear Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ErrorAfterClear_PlainOwner_Plus()
    var
        Got: Text;
    begin
        Got := ErrorAfterClear_PlainOwner_Plus_Run();
        if Got <> 'rows=1 ref11=0 int1=0 n=0|rows=1 ref11=0 int1=0 n=0|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure ErrorAfterClear_PlainOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F.Write(3);
        asserterror begin O.ClearAllGlobals();
        Error('x');
        end;
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    [Test]
    procedure ErrorAfterClear_SIOwner_Wrap()
    var
        Got: Text;
    begin
        Got := ErrorAfterClear_SIOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0 n=0|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure ErrorAfterClear_SIOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.Write(3);
        asserterror begin O.ClearAllGlobals();
        Error('x');
        end;
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure ErrorAfterClear_NormalOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := ErrorAfterClear_NormalOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure ErrorAfterClear_NormalOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.Write(3);
        asserterror begin O.ClearAllGlobals();
        Error('x');
        end;
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure ErrorAfterClear_TableNoOwner_Reg()
    var
        Got: Text;
    begin
        Got := ErrorAfterClear_TableNoOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure ErrorAfterClear_TableNoOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        asserterror begin O.ClearAllGlobals();
        Error('x');
        end;
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70466 "NCF TryClear Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TryClear_PlainOwner_Wrap()
    var
        Got: Text;
    begin
        Got := TryClear_PlainOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0 n=0|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure TryClear_PlainOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.Write(3);
        if not O.TryClear() then exit('failed');
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure TryClear_SIOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := TryClear_SIOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure TryClear_SIOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.Write(3);
        if not O.TryClear() then exit('failed');
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure TryClear_NormalOwner_Reg()
    var
        Got: Text;
    begin
        Got := TryClear_NormalOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure TryClear_NormalOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        if not O.TryClear() then exit('failed');
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure TryClear_TableNoOwner_Price()
    var
        Got: Text;
    begin
        Got := TryClear_TableNoOwner_Price_Run();
        if Got <> 'rows=1 kind=0 int=0 label=store label|rows=1 kind=0 int=0 label=store label|rows=2 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure TryClear_TableNoOwner_Price_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.Write(3);
        if not O.TryClear() then exit('failed');
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70467 "NCF OnRun Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OnRun_PlainOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := OnRun_PlainOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure OnRun_PlainOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F.Write(3);
        O.Run();
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure OnRun_SIOwner_Reg()
    var
        Got: Text;
    begin
        Got := OnRun_SIOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure OnRun_SIOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        O.Run();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure OnRun_NormalOwner_Price()
    var
        Got: Text;
    begin
        Got := OnRun_NormalOwner_Price_Run();
        if Got <> 'rows=1 kind=0 int=0 label=store label|rows=1 kind=0 int=0 label=store label|rows=2 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure OnRun_NormalOwner_Price_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.Write(3);
        O.Run();
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    [Test]
    procedure OnRun_TableNoOwner_Plus()
    var
        Got: Text;
    begin
        Got := OnRun_TableNoOwner_Plus_Run();
        if Got <> 'rows=1 ref11=0 int1=0 n=0|rows=1 ref11=0 int1=0 n=0|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure OnRun_TableNoOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        Db: Record "CLB Row";
    begin
        O.Fresh(1, F);
        F.Write(3);
        O.Run(Db);
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70468 "NCF OnRunUncalled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OnRunUncalled_PlainOwner_Reg()
    var
        Got: Text;
    begin
        Got := OnRunUncalled_PlainOwner_Reg_Run();
        if Got <> 'rows=0 filter= dec=0 flag=false code= nested=0|rows=0 filter= dec=0 flag=false code= nested=0|rows=1 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure OnRunUncalled_PlainOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        O.Run();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure OnRunUncalled_SIOwner_Price()
    var
        Got: Text;
    begin
        Got := OnRunUncalled_SIOwner_Price_Run();
        if Got <> 'rows=0 kind=0 int=0 label=store label|rows=0 kind=0 int=0 label=store label|rows=1 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure OnRunUncalled_SIOwner_Price_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        O.Run();
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    [Test]
    procedure OnRunUncalled_NormalOwner_Plus()
    var
        Got: Text;
    begin
        Got := OnRunUncalled_NormalOwner_Plus_Run();
        if Got <> 'rows=0 ref11=0 int1=0 n=0|rows=0 ref11=0 int1=0 n=0|rows=1 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure OnRunUncalled_NormalOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        O.Run();
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    [Test]
    procedure OnRunUncalled_TableNoOwner_Wrap()
    var
        Got: Text;
    begin
        Got := OnRunUncalled_TableNoOwner_Wrap_Run();
        if Got <> 'rows=0 ref=0 int=0 n=0|rows=0 ref=0 int=0 n=0|rows=1 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure OnRunUncalled_TableNoOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        Db: Record "CLB Row";
    begin
        O.Fresh(2, F);
        O.Run(Db);
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70469 "NCF Subscriber Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Subscriber_PlainOwner_Price()
    var
        Got: Text;
    begin
        Got := Subscriber_PlainOwner_Price_Run();
        if Got <> 'rows=1 kind=0 int=0 label=store label|rows=1 kind=0 int=0 label=store label|rows=2 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure Subscriber_PlainOwner_Price_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
        Raiser: Codeunit "NCF Raiser";
    begin
        O.Fresh(5, F);
        F.Write(3);
        Raiser.Raise(O);
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    [Test]
    procedure Subscriber_SIOwner_Plus()
    var
        Got: Text;
    begin
        Got := Subscriber_SIOwner_Plus_Run();
        if Got <> 'rows=1 ref11=0 int1=0 n=0|rows=1 ref11=0 int1=0 n=0|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure Subscriber_SIOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
        Raiser: Codeunit "NCF Raiser";
    begin
        O.Fresh(1, F);
        F.Write(3);
        Raiser.Raise(O);
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    [Test]
    procedure Subscriber_NormalOwner_Wrap()
    var
        Got: Text;
    begin
        Got := Subscriber_NormalOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0 n=0|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure Subscriber_NormalOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
        Raiser: Codeunit "NCF Raiser";
    begin
        O.Fresh(2, F);
        F.Write(3);
        Raiser.Raise(O);
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure Subscriber_TableNoOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := Subscriber_TableNoOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure Subscriber_TableNoOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        Raiser: Codeunit "NCF Raiser";
    begin
        O.Fresh(3, F);
        F.Write(3);
        Raiser.Raise(O);
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70470 "NCF TwoInterfaces Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoInterfaces_PlainOwner_Plus()
    var
        Got: Text;
    begin
        Got := TwoInterfaces_PlainOwner_Plus_Run();
        if Got <> 'rows=1 ref11=70450 int1=2 n=2|rows=1 ref11=70450 int1=2 n=2|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure TwoInterfaces_PlainOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
        F2: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F2 := F;
        O.ClearAllGlobals();
        F2.Write(2);
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    [Test]
    procedure TwoInterfaces_SIOwner_Wrap()
    var
        Got: Text;
    begin
        Got := TwoInterfaces_SIOwner_Wrap_Run();
        if Got <> 'rows=1 ref=70450 int=2 n=2|rows=1 ref=70450 int=2 n=2|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure TwoInterfaces_SIOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
        F2: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F2 := F;
        O.ClearAllGlobals();
        F2.Write(2);
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure TwoInterfaces_NormalOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := TwoInterfaces_NormalOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=2|rows=1 int1=2|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure TwoInterfaces_NormalOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
        F2: Interface "NCF Store";
    begin
        O.Fresh(3, F);
        F2 := F;
        O.ClearAllGlobals();
        F2.Write(2);
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure TwoInterfaces_TableNoOwner_Reg()
    var
        Got: Text;
    begin
        Got := TwoInterfaces_TableNoOwner_Reg_Run();
        if Got <> 'rows=1 filter=No.: 2 dec=2.5 flag=true code=MARK nested=2|rows=1 filter=No.: 2 dec=2.5 flag=true code=MARK nested=2|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure TwoInterfaces_TableNoOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        F2: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F2 := F;
        O.ClearAllGlobals();
        F2.Write(2);
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70471 "NCF OwnerInArray Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OwnerInArray_PlainOwner_Wrap()
    var
        Got: Text;
    begin
        Got := OwnerInArray_PlainOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0 n=0|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure OwnerInArray_PlainOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
        A: array[2] of Codeunit "NCF Plain Owner";
    begin
        O.Fresh(2, F);
        F.Write(3);
        A[2] := O;
        A[2].ClearAllGlobals();
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    [Test]
    procedure OwnerInArray_SIOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := OwnerInArray_SIOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure OwnerInArray_SIOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
        A: array[2] of Codeunit "NCF SI Owner";
    begin
        O.Fresh(3, F);
        F.Write(3);
        A[2] := O;
        A[2].ClearAllGlobals();
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure OwnerInArray_NormalOwner_Reg()
    var
        Got: Text;
    begin
        Got := OwnerInArray_NormalOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure OwnerInArray_NormalOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
        A: array[2] of Codeunit "NCF Normal Owner";
    begin
        O.Fresh(4, F);
        F.Write(3);
        A[2] := O;
        A[2].ClearAllGlobals();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure OwnerInArray_TableNoOwner_Price()
    var
        Got: Text;
    begin
        Got := OwnerInArray_TableNoOwner_Price_Run();
        if Got <> 'rows=1 kind=0 int=0 label=store label|rows=1 kind=0 int=0 label=store label|rows=2 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure OwnerInArray_TableNoOwner_Price_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        A: array[2] of Codeunit "NCF TableNo Owner";
    begin
        O.Fresh(5, F);
        F.Write(3);
        A[2] := O;
        A[2].ClearAllGlobals();
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70472 "NCF CopySharedRows Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CopySharedRows_PlainOwner_TwoDim()
    var
        Got: Text;
    begin
        Got := CopySharedRows_PlainOwner_TwoDim_Run();
        if Got <> 'rows=1 int1=0|rows=1 int1=0|rows=2 int1=5' then
            Error('got %1', Got);
    end;

    local procedure CopySharedRows_PlainOwner_TwoDim_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
        R: Record "CLB Row" temporary;
    begin
        O.Fresh(3, F);
        F.Write(3);
        F.ShareRows(R);
        O.ClearAllGlobals();
        exit(O.StateX(3) + '|' + F.State() + '|' + After(O, 3, F));
    end;

    [Test]
    procedure CopySharedRows_SIOwner_Reg()
    var
        Got: Text;
    begin
        Got := CopySharedRows_SIOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure CopySharedRows_SIOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
        R: Record "CLB Row" temporary;
    begin
        O.Fresh(4, F);
        F.Write(3);
        F.ShareRows(R);
        O.ClearAllGlobals();
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure CopySharedRows_NormalOwner_Price()
    var
        Got: Text;
    begin
        Got := CopySharedRows_NormalOwner_Price_Run();
        if Got <> 'rows=1 kind=0 int=0 label=store label|rows=1 kind=0 int=0 label=store label|rows=2 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure CopySharedRows_NormalOwner_Price_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
        R: Record "CLB Row" temporary;
    begin
        O.Fresh(5, F);
        F.Write(3);
        F.ShareRows(R);
        O.ClearAllGlobals();
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    [Test]
    procedure CopySharedRows_TableNoOwner_Plus()
    var
        Got: Text;
    begin
        Got := CopySharedRows_TableNoOwner_Plus_Run();
        if Got <> 'rows=1 ref11=0 int1=0 n=0|rows=1 ref11=0 int1=0 n=0|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure CopySharedRows_TableNoOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        R: Record "CLB Row" temporary;
    begin
        O.Fresh(1, F);
        F.Write(3);
        F.ShareRows(R);
        O.ClearAllGlobals();
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70473 "NCF WhileStoreRuns Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WhileStoreRuns_PlainOwner_Reg()
    var
        Got: Text;
    begin
        Got := WhileStoreRuns_PlainOwner_Reg_Run();
        if Got <> 'rows=1 filter= dec=0 flag=false code= nested=0|rows=1 filter= dec=0 flag=false code= nested=0|rows=2 filter=No.: 5 dec=5.5 flag=true code=MARK nested=5' then
            Error('got %1', Got);
    end;

    local procedure WhileStoreRuns_PlainOwner_Reg_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(4, F);
        F.Write(3);
        F.CallBack(O);
        exit(O.StateX(4) + '|' + F.State() + '|' + After(O, 4, F));
    end;

    [Test]
    procedure WhileStoreRuns_SIOwner_Price()
    var
        Got: Text;
    begin
        Got := WhileStoreRuns_SIOwner_Price_Run();
        if Got <> 'rows=1 kind=0 int=0 label=store label|rows=1 kind=0 int=0 label=store label|rows=2 kind=2 int=5 label=store label' then
            Error('got %1', Got);
    end;

    local procedure WhileStoreRuns_SIOwner_Price_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(5, F);
        F.Write(3);
        F.CallBack(O);
        exit(O.StateX(5) + '|' + F.State() + '|' + After(O, 5, F));
    end;

    [Test]
    procedure WhileStoreRuns_NormalOwner_Plus()
    var
        Got: Text;
    begin
        Got := WhileStoreRuns_NormalOwner_Plus_Run();
        if Got <> 'rows=1 ref11=0 int1=0 n=0|rows=1 ref11=0 int1=0 n=0|rows=2 ref11=70450 int1=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure WhileStoreRuns_NormalOwner_Plus_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(1, F);
        F.Write(3);
        F.CallBack(O);
        exit(O.StateX(1) + '|' + F.State() + '|' + After(O, 1, F));
    end;

    [Test]
    procedure WhileStoreRuns_TableNoOwner_Wrap()
    var
        Got: Text;
    begin
        Got := WhileStoreRuns_TableNoOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0 n=0|rows=2 ref=70450 int=5 n=5' then
            Error('got %1', Got);
    end;

    local procedure WhileStoreRuns_TableNoOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
    begin
        O.Fresh(2, F);
        F.Write(3);
        F.CallBack(O);
        exit(O.StateX(2) + '|' + F.State() + '|' + After(O, 2, F));
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

codeunit 70474 "NCF InnerAlias Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InnerAlias_PlainOwner_Wrap()
    var
        Got: Text;
    begin
        Got := InnerAlias_PlainOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0' then
            Error('got %1', Got);
    end;

    local procedure InnerAlias_PlainOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Plain Owner";
        F: Interface "NCF Store";
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";
        Alias: Codeunit "CLB Store";
    begin
        O.FreshCodeunit(2, Plus, Wrap, TwoDim, Reg, Price);
        Wrap.Write(3);
        Wrap.Inner(Alias);
        O.ClearAllGlobals();
        exit(O.StateX(2) + '|' + Alias.State());
    end;

    [Test]
    procedure InnerAlias_SIOwner_Wrap()
    var
        Got: Text;
    begin
        Got := InnerAlias_SIOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0' then
            Error('got %1', Got);
    end;

    local procedure InnerAlias_SIOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF SI Owner";
        F: Interface "NCF Store";
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";
        Alias: Codeunit "CLB Store";
    begin
        O.FreshCodeunit(2, Plus, Wrap, TwoDim, Reg, Price);
        Wrap.Write(3);
        Wrap.Inner(Alias);
        O.ClearAllGlobals();
        exit(O.StateX(2) + '|' + Alias.State());
    end;

    [Test]
    procedure InnerAlias_NormalOwner_Wrap()
    var
        Got: Text;
    begin
        Got := InnerAlias_NormalOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0' then
            Error('got %1', Got);
    end;

    local procedure InnerAlias_NormalOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF Normal Owner";
        F: Interface "NCF Store";
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";
        Alias: Codeunit "CLB Store";
    begin
        O.FreshCodeunit(2, Plus, Wrap, TwoDim, Reg, Price);
        Wrap.Write(3);
        Wrap.Inner(Alias);
        O.ClearAllGlobals();
        exit(O.StateX(2) + '|' + Alias.State());
    end;

    [Test]
    procedure InnerAlias_TableNoOwner_Wrap()
    var
        Got: Text;
    begin
        Got := InnerAlias_TableNoOwner_Wrap_Run();
        if Got <> 'rows=1 ref=0 int=0 n=0|rows=1 ref=0 int=0' then
            Error('got %1', Got);
    end;

    local procedure InnerAlias_TableNoOwner_Wrap_Run(): Text
    var
        O: Codeunit "NCF TableNo Owner";
        F: Interface "NCF Store";
        Plus: Codeunit "NCF Plus";
        Wrap: Codeunit "NCF Wrap";
        TwoDim: Codeunit "NCF TwoDim";
        Reg: Codeunit "NCF Reg";
        Price: Codeunit "NCF Price";
        Alias: Codeunit "CLB Store";
    begin
        O.FreshCodeunit(2, Plus, Wrap, TwoDim, Reg, Price);
        Wrap.Write(3);
        Wrap.Inner(Alias);
        O.ClearAllGlobals();
        exit(O.StateX(2) + '|' + Alias.State());
    end;

    local procedure After(O: Interface "NCF Owner"; S: Integer; F: Interface "NCF Store"): Text
    begin
        F.Write(5);
        exit(O.StateX(S));
    end;
}

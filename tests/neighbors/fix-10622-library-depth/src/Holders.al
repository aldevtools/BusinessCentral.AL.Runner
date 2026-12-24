codeunit 86901 "CNC Owner Internal"
{
    TableNo = "CKK Row";

    var
        WhseJnlPostLine: Codeunit "CNC Reg";
        Mode: Integer;

    trigger OnRun()
    begin
        RunWithCheck(Rec);
    end;

    internal procedure RunWithCheck(var Header: Record "CKK Row")
    var
        M: Integer;
    begin
        M := Mode;
        ClearAllVariables();
        case M of
            1:
                WhseJnlPostLine.SetCnt(21);
            2:
                RunReg();
        end;
    end;

    local procedure ClearAllVariables()
    begin
        ClearAll();
    end;

    procedure SetWhseJnlRegisterCU(var R: Codeunit "CNC Reg")
    begin
        WhseJnlPostLine := R;
    end;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
    end;

    procedure State(): Text
    begin
        exit(WhseJnlPostLine.State());
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 8;
        TempRow.Insert();
        WhseJnlPostLine.Run(TempRow);
    end;
}
codeunit 86910 "CNC Holder Real"
{
    TableNo = "CKK Row";

    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        Mode: Integer;
        RegisterInside: Boolean;
        OwnerView: Text;
        InsideView: Text;
        EndView: Text;
        EndViewA: Text;
        EndViewB: Text;
        EndViewSI: Text;

    trigger OnRun()
    begin
        Code();
    end;

    local procedure Code()
    begin
        PostWhseActivityLine();
        EndView := WhseJnlRegisterLine.State();
        EndViewA := WhseJnlRegisterLine.StateA();
        EndViewB := WhseJnlRegisterLine.StateB();
        EndViewSI := WhseJnlRegisterLine.StateSI();
        Clear(WhseJnlRegisterLine);
    end;

    local procedure PostWhseActivityLine()
    begin
        PostSourceDoc();
        if RegisterInside then begin
            PostWhseJnlLine();
            InsideView := WhseJnlRegisterLine.State();
        end;
    end;

    local procedure PostSourceDoc()
    begin
        PostSourceDocument();
    end;

    local procedure PostSourceDocument()
    var
        SalesHeader: Record "CKK Row" temporary;
        SalesPost: Codeunit "CNC Owner Internal";
    begin
        SalesHeader."No." := 1;
        SalesHeader.Insert();
        Clear(SalesPost);
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(Mode);
        SalesPost.Run(SalesHeader);
        OwnerView := SalesPost.State();
    end;

    local procedure PostWhseJnlLine()
    var
        TempWhseJnlLine: Record "CKK Row" temporary;
    begin
        TempWhseJnlLine."No." := 7;
        TempWhseJnlLine.Insert();
        WhseJnlRegisterLine.Run(TempWhseJnlLine);
    end;

    procedure SetMode(M: Integer; RunInside: Boolean)
    begin
        Mode := M;
        RegisterInside := RunInside;
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure InsideState(): Text
    begin
        exit(InsideView);
    end;

    procedure EndState(): Text
    begin
        exit(EndView);
    end;

    procedure EndStateA(): Text
    begin
        exit(EndViewA);
    end;

    procedure EndStateB(): Text
    begin
        exit(EndViewB);
    end;

    procedure EndStateSI(): Text
    begin
        exit(EndViewSI);
    end;
}

// "Whse.-Act.-Post (Yes/No)" of the real path: Run of the global holder in the local SetParamsAndRunWhseActivityPost, then
// Clear of the holder. Keeps what the holder reported before that Clear.
codeunit 88416 "CNP Spy"
{
    SingleInstance = true;

    var
        Views: Dictionary of [Text, Text];
        RunMode: Integer;
        RegisterInside: Boolean;
        RegisterAfter: Boolean;
        WriteBefore: Integer;
        HolderRaises: Boolean;

    procedure Reset()
    begin
        Clear(Views);
        RunMode := 0;
        RegisterInside := false;
        RegisterAfter := false;
        WriteBefore := 0;
        HolderRaises := false;
    end;

    procedure Configure(M: Integer; Inside: Boolean; After: Boolean; WriteV: Integer; Raises: Boolean)
    begin
        RunMode := M;
        RegisterInside := Inside;
        RegisterAfter := After;
        WriteBefore := WriteV;
        HolderRaises := Raises;
    end;

    procedure Mode(): Integer
    begin
        exit(RunMode);
    end;

    procedure Inside(): Boolean
    begin
        exit(RegisterInside);
    end;

    procedure After(): Boolean
    begin
        exit(RegisterAfter);
    end;

    procedure WriteValue(): Integer
    begin
        exit(WriteBefore);
    end;

    procedure Raises(): Boolean
    begin
        exit(HolderRaises);
    end;

    procedure Put(Name: Text; Value: Text)
    begin
        Views.Set(Name, Value);
    end;

    procedure View(Name: Text): Text
    begin
        if Views.ContainsKey(Name) then
            exit(Views.Get(Name));
        exit('<none>');
    end;
}

// "Library - Warehouse" shape: PostInventoryActivity -> PostAndPrintInventoryActivity, holder in a local, Run, Clear.

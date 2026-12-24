codeunit 76040 "NB Lib"
{
    procedure P1(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        L1(Row, Mode, After);
    end;

    local procedure L1(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        P2(Row, Mode, After);
    end;

    procedure P2(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        L2(Row, Mode, After);
    end;

    local procedure L2(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        PostPick(Row, Mode, After);
    end;

    procedure Four(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        F1(Row, Mode, After);
    end;

    local procedure F1(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        F2(Row, Mode, After);
    end;

    local procedure F2(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        F3(Row, Mode, After);
    end;

    local procedure F3(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        F4(Row, Mode, After);
    end;

    local procedure F4(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        PostPick(Row, Mode, After);
    end;

    procedure ViaInternal(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        Inner(Row, Mode, After);
    end;

    internal procedure Inner(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        PostPick(Row, Mode, After);
    end;

    internal procedure InternalEntry(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        PostPick(Row, Mode, After);
    end;

    local procedure PostPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Holder: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Spy";
        Success: Boolean;
    begin
        Clear(Holder);
        Holder.SetMode(Mode, false);
        Commit();
        Success := Holder.Run(Row);
        Spy.Put('result', Format(Success, 0, 9));
        Spy.Put('owner', Holder.OwnerState());
        Spy.Put('end', Holder.EndState());
        Spy.Put('after', Holder.State());
        Clear(Holder);
        Spy.Put('cleared', Holder.State());
    end;
}

codeunit 76041 "NB Global Lib"
{
    var
        Holder: Codeunit "CNC Holder Real";

    procedure Post(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        G1(Row, Mode, After);
    end;

    local procedure G1(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        G2(Row, Mode, After);
    end;

    local procedure G2(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        PostPick(Row, Mode, After);
    end;

    local procedure PostPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Spy: Codeunit "CNP Spy";
        Success: Boolean;
    begin
        Clear(Holder);
        Holder.SetMode(Mode, false);
        Commit();
        Success := Holder.Run(Row);
        Spy.Put('result', Format(Success, 0, 9));
        Spy.Put('owner', Holder.OwnerState());
        Spy.Put('end', Holder.EndState());
        Spy.Put('after', Holder.State());
        Clear(Holder);
        Spy.Put('cleared', Holder.State());
    end;
    procedure PostStatement(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        S1(Row, Mode);
    end;

    local procedure S1(var Row: Record "CKK Row"; Mode: Integer)
    var
        Spy: Codeunit "CNP Spy";
    begin
        Clear(Holder);
        Holder.SetMode(Mode, false);
        Holder.Run(Row);
        Spy.Put('result', 'true');
        Spy.Put('owner', Holder.OwnerState());
        Spy.Put('end', Holder.EndState());
        Spy.Put('after', Holder.State());
        Clear(Holder);
        Spy.Put('cleared', Holder.State());
    end;
}

codeunit 76042 "NB Relay"
{
    procedure Post(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.Four(Row, Mode, After);
    end;
}

table 76043 "NB Journal"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Lib: Codeunit "NB Lib";
        Row: Record "CKK Row" temporary;
    begin
        Row."No." := 1;
        Row.Insert();
        Lib.Four(Row, 1, false);
    end;

    procedure Post(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.Four(Row, Mode, After);
    end;

    procedure PostThroughSecond(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        Post(Row, Mode, After);
    end;

    procedure PostThroughLocal(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        LocalPost(Row, Mode, After);
    end;

    local procedure LocalPost(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.Four(Row, Mode, After);
    end;
}

tableextension 76044 "NB Journal Ext" extends "CNP Pick Journal"
{
    procedure PostFromExtension(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.Four(Row, Mode, After);
    end;
}

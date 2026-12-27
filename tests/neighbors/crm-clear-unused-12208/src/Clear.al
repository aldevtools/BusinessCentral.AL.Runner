// Al-runner issue 12208: `Clear` of a CRM record that was never opened, with no default connection. The neighbors: the other states of
// the record (opened, temporary, not CRM), the default connection, the callers of the same check, and the next use of the record.
table 50920 "NCC Crm"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 50921 "NCC Plain"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50920 "NCC Holder"
{
    var
        Held: Record "NCC Crm";

    procedure ClearIt()
    begin
        Clear(Held);
    end;

    procedure ClearAllThenRead(): Text
    begin
        ClearAll();
        if Held.Name = '' then;
        exit('read');
    end;
}

codeunit 50921 "NCC Tests"
{
    Subtype = Test;

    [Test]
    procedure NoConnection_Clear()
    var
        A: Record "NCC Crm";
    begin
        Clear(A);
    end;

    [Test]
    procedure NoConnection_VarParameter()
    var
        A: Record "NCC Crm";
    begin
        ClearByVar(A);
    end;

    [Test]
    procedure NoConnection_ClearTwice()
    var
        A: Record "NCC Crm";
    begin
        Clear(A);
        Clear(A);
    end;

    [Test]
    procedure NoConnection_Array()
    var
        A: array[2] of Record "NCC Crm";
    begin
        Clear(A);
    end;

    [Test]
    procedure NoConnection_ArrayElement()
    var
        A: array[2] of Record "NCC Crm";
    begin
        Clear(A[1]);
    end;

    [Test]
    procedure NoConnection_Array2DRow()
    var
        A: array[2, 2] of Record "NCC Crm";
    begin
        Clear(A[1]);
    end;

    [Test]
    procedure NoConnection_GlobalOfCodeunit()
    var
        Holder: Codeunit "NCC Holder";
    begin
        Holder.ClearIt();
    end;

    [Test]
    procedure RegisteredNotDefault_Clear()
    var
        A: Record "NCC Crm";
    begin
        Register(false);
        Clear(A);
        Unregister();
    end;

    [Test]
    procedure AfterUnregister_Clear()
    var
        A: Record "NCC Crm";
    begin
        Register(true);
        Unregister();
        Clear(A);
    end;

    [Test]
    procedure NoConnection_ThenFieldRead_Raises()
    var
        A: Record "NCC Crm";
    begin
        Clear(A);
        asserterror if A.Name = '' then;
        Expect();
    end;

    [Test]
    procedure NoConnection_ThenInit_Raises()
    var
        A: Record "NCC Crm";
    begin
        Clear(A);
        asserterror A.Init();
        Expect();
    end;

    [Test]
    procedure NoConnection_ThenTemporaryCopy_Raises()
    var
        A: Record "NCC Crm";
        Temp: Record "NCC Crm" temporary;
    begin
        Clear(A);
        asserterror Temp.Copy(A);
        Expect();
    end;

    [Test]
    procedure NoConnection_ThenByValue_Raises()
    var
        A: Record "NCC Crm";
    begin
        Clear(A);
        asserterror TakeByValue(A);
        Expect();
    end;

    [Test]
    procedure NoConnection_InitAlone_Raises()
    var
        A: Record "NCC Crm";
    begin
        asserterror A.Init();
        Expect();
    end;

    [Test]
    procedure NoConnection_ClearOfAField_Raises()
    var
        A: Record "NCC Crm";
    begin
        asserterror Clear(A.Name);
        Expect();
    end;

    [Test]
    procedure NoConnection_ClearAllThenRead_Raises()
    var
        Holder: Codeunit "NCC Holder";
    begin
        asserterror Holder.ClearAllThenRead();
        Expect();
    end;

    [Test]
    procedure Default_Clear()
    var
        A: Record "NCC Crm";
    begin
        Register(true);
        Clear(A);
        Unregister();
    end;

    [Test]
    procedure Default_ClearThenUnregisteredInit_Raises()
    var
        A: Record "NCC Crm";
    begin
        Register(true);
        Clear(A);
        Unregister();
        asserterror A.Init();
        Expect();
    end;

    [Test]
    procedure Opened_ClearAfterUnregister_KeepsTheRecordOpen()
    var
        A: Record "NCC Crm";
    begin
        Register(true);
        A.Name := 'x';
        Unregister();
        Clear(A);
        A.Init();
    end;

    [Test]
    procedure Default_ClearAfterRolledBackWrite()
    var
        A: Record "NCC Crm";
        B: Record "NCC Crm";
    begin
        Register(true);
        asserterror begin
            B.Name := 'row';
            B.Insert();
            Error('boom');
        end;
        Clear(A);
        Unregister();
    end;

    [Test]
    procedure NoConnection_Temporary()
    var
        Temp: Record "NCC Crm" temporary;
    begin
        Clear(Temp);
        Temp.Init();
    end;

    [Test]
    procedure NoConnection_PlainTable()
    var
        P: Record "NCC Plain";
    begin
        P.Name := 'x';
        Clear(P);
        if P.Name <> '' then
            Error('not cleared');
    end;

    [Test]
    procedure NoConnection_ClearOfRecordRef()
    var
        Ref: RecordRef;
    begin
        Clear(Ref);
    end;

    local procedure ClearByVar(var A: Record "NCC Crm")
    begin
        Clear(A);
    end;

    local procedure TakeByValue(A: Record "NCC Crm")
    begin
    end;

    local procedure Expect()
    begin
        if GetLastErrorCode() <> 'Argument' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure Register(MakeDefault: Boolean)
    begin
        Unregister();
        RegisterTableConnection(TableConnectionType::CRM, 'NCC', '@@test@@');
        if MakeDefault then
            SetDefaultTableConnection(TableConnectionType::CRM, 'NCC');
    end;

    local procedure Unregister()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'NCC') then
            UnregisterTableConnection(TableConnectionType::CRM, 'NCC');
    end;
}

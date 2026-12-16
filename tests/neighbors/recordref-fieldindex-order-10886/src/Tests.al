// Neighbors of al-runner issue 10886: the order of RecordRef.FieldIndex on a table of an app. The answers are those of corpus PR 2321
// (FieldIndexKeyOrder.al); the ones marked as predicted have no cell.
codeunit 50860 "NFI Tests"
{
    Subtype = Test;

    local procedure CheckOrder(var RR: RecordRef; Expected: Text)
    var
        Numbers: Text;
        I: Integer;
    begin
        for I := 1 to RR.FieldCount() do begin
            if I > 1 then
                Numbers += ',';
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9);
        end;
        if Numbers <> Expected then
            Error('expected %1 but was %2', Expected, Numbers);
    end;

    [Test]
    procedure Order_KeyLast()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Key Last");
        CheckOrder(RR, '3,1,2');
    end;

    [Test]
    procedure Order_TwoKeys()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Two Keys");
        CheckOrder(RR, '4,2,1,3');
    end;

    [Test]
    procedure Order_DeclaredOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared");
        CheckOrder(RR, '3,5,1,2');
    end;

    // The order by number either way.
    [Test]
    procedure Order_KeyFirst()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Key First");
        CheckOrder(RR, '1,2,3');
    end;

    // Predicted: a disabled and a Removed field are left out, the others keep the declared order.
    [Test]
    procedure Order_DisabledAndRemoved()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Gone");
        CheckOrder(RR, '5,4,3');
    end;

    // Predicted: FlowFilters and FlowFields in the declared order too. The runner keeps the order by number.
    [Test]
    procedure Order_FlowDeclaredOutOfOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Flow");
        CheckOrder(RR, '1,6,4,2,5,3');
    end;

    // Predicted: the extension fields in the declared order too. The runner keeps the order by number.
    [Test]
    procedure Order_ExtensionDeclaredOutOfOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Extended");
        CheckOrder(RR, '1,50870,50868,50867');
    end;

    [Test]
    procedure Order_Temporary()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared", true);
        CheckOrder(RR, '3,5,1,2');
    end;

    [Test]
    procedure Order_GetTable_Variant()
    var
        Row: Record "NFI Declared";
        RR: RecordRef;
        Any: Variant;
    begin
        Any := Row;
        RR.GetTable(Any);
        CheckOrder(RR, '3,5,1,2');
    end;

    // A row is filled through FieldIndex and read through the names.
    [Test]
    procedure Write_ThroughTheIndex()
    var
        Row: Record "NFI Declared";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"NFI Declared");
        for I := 1 to RR.FieldCount() do begin
            FR := RR.FieldIndex(I);
            FR.Value := I;
        end;
        RR.Insert();
        Row.Get(1);
        if (Row.E <> 2) or (Row.A <> 3) or (Row.B <> 4) then
            Error('was %1 %2 %3', Row.E, Row.A, Row.B);
    end;

    // The system fields follow the last field.
    [Test]
    procedure Index_PastTheCount()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared");
        if RR.FieldIndex(RR.FieldCount() + 1).Number() <> 2000000000 then
            Error('was %1', RR.FieldIndex(RR.FieldCount() + 1).Number());
    end;
}

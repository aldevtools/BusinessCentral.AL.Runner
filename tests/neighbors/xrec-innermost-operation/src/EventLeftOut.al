// A subscriber of the table's OnBeforeValidateEvent that leaves out xRec calls the table procedure, directly and through a
// codeunit. BC 28.5 gives the Validate's xRec (standalone app; assumption xrec-innermost-operation, corpus PR 2671).
table 50141 "XN Left Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Other; Integer) { }
        field(4; RecOnly; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Check()
    begin
        if xRec.Serial <> 7 then
            Error('xRec.Serial %1 (expected 7)', xRec.Serial);
    end;
}
codeunit 50142 "XN Left Via"
{
    var
        Through: Boolean;

    [EventSubscriber(ObjectType::Table, Database::"XN Left Line", 'OnBeforeValidateEvent', Other, false, false)]
    local procedure OnBeforeValidateOther(var Rec: Record "XN Left Line"; CurrFieldNo: Integer)
    var
        Caller: Codeunit "XN Left Caller";
    begin
        Rec.Serial += 1000;
        if Rec.Id = 1 then
            Rec.Check()
        else
            Caller.Run(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"XN Left Line", 'OnBeforeValidateEvent', RecOnly, false, false)]
    local procedure OnBeforeValidateRecOnly(var Rec: Record "XN Left Line")
    begin
        Rec.Serial += 1000;
        Rec.Check();
    end;
}
codeunit 50143 "XN Left Caller"
{
    procedure Run(var Line: Record "XN Left Line")
    begin
        Line.Check();
    end;
}
codeunit 50144 "XN Left Tests"
{
    Subtype = Test;

    [Test]
    procedure LeftOut_Procedure()
    var
        Line: Record "XN Left Line";
    begin
        Line.Id := 1;
        Line.Serial := 7;
        Line.Validate(Other, 5);
    end;

    [Test]
    procedure LeftOut_Codeunit()
    var
        Line: Record "XN Left Line";
    begin
        Line.Id := 2;
        Line.Serial := 7;
        Line.Validate(Other, 5);
    end;

    [Test]
    procedure RecAlone_Procedure()
    var
        Line: Record "XN Left Line";
    begin
        Line.Id := 1;
        Line.Serial := 7;
        Line.Validate(RecOnly, 5);
    end;
}

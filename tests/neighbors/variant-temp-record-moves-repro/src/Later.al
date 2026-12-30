// The readers of the marks at a temporary table, and the shapes next to the cells.
codeunit 59804 "Repro Unflagged Source"
{
    SingleInstance = true;

    var
        Temp: Record "Repro Line" temporary;

    procedure Fill()
    begin
        Hold(Temp);
    end;

    local procedure Hold(P: Variant)
    var
        V: Variant;
        R: RecordRef;
    begin
        V := P;
        R.GetTable(V);
        R.Field(1).Value := 5;
        R.Insert();
    end;

    procedure Rows(): Integer
    begin
        exit(Temp.Count());
    end;
}

codeunit 59805 "Repro Later Tests"
{
    Subtype = Test;

    var
        Source: Codeunit "Repro Unflagged Source";

    [Test]
    procedure T1_InsertThroughTheMove()
    begin
        Source.Fill();
    end;

    [Test]
    procedure T2_LaterTestReadsTheSource()
    begin
        if Source.Rows() <> 1 then
            Error('%1', Source.Rows());
    end;
}

codeunit 59806 "Repro Edge Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadOfTheFieldsOnly()
    var
        Temp: Record "Repro Line" temporary;
        V: Variant;
        W: Variant;
        R: RecordRef;
    begin
        Temp.Amount := 7;
        V := Temp;
        W := V;
        R.GetTable(W);
        Error('%1', R.Field(2).Value);
    end;

    [Test]
    procedure TernaryWithOneRecordArm()
    var
        Temp: Record "Repro Line" temporary;
    begin
        Temp.Insert();
        OneArm(Temp);
    end;

    local procedure OneArm(P: Variant)
    var
        V: Variant;
    begin
        V := true ? P : 5;
        Error('%1', Rows(V));
    end;

    [Test]
    procedure RecordParameterOverAnAssignedVariantAsResult()
    var
        Temp: Record "Repro Line" temporary;
        V: Variant;
        W: Variant;
    begin
        V := Temp;
        Insert(V);
        W := WrapVar(V);
        Error('%1', Rows(W));
    end;

    [Test]
    procedure NormalRecordMoved()
    var
        Line: Record "Repro Line";
        V: Variant;
        W: Variant;
    begin
        Line.Insert();
        V := Line;
        W := V;
        Error('%1', Rows(W));
    end;

    [Test]
    procedure ClearOfTheSourceVariant()
    var
        Builder: Codeunit "Repro Builder";
        V: Variant;
        W: Variant;
    begin
        V := Builder.BuildLines(2);
        W := V;
        Clear(V);
        Error('%1', Rows(W));
    end;

    local procedure WrapVar(var T: Record "Repro Line" temporary): Variant
    begin
        exit(T);
    end;

    local procedure Insert(var P: Variant)
    var
        R: RecordRef;
    begin
        R.GetTable(P);
        R.Field(1).Value := 9;
        R.Insert();
    end;

    local procedure Rows(var P: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(P);
        exit(R.Count());
    end;
}

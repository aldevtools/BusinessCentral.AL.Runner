// Moves after a DeleteAll and New(), and writes of rows the page does not show. A test that ends with "OBS" has no BC
// cell for its exact steps: it shows the value on each binary.
codeunit 50118 "ASN Delete All"
{
    Subtype = Test;

    // The walk has the steps of BC cell After_V0_All20_None_Inv (corpus PR 2824) on other numbers.
    [Test]
    procedure List_DeleteAll_New_WalkFromFirst()
    var
        P: TestPage "ASN Lm List";
    begin
        Start(P);
        NewAfterDeleteAll(P);
        Error('OBS %1 rows %2', Walk(P), Rows());
    end;

    [Test]
    procedure List_DeleteAll_New_Previous()
    var
        P: TestPage "ASN Lm List";
        Found: Boolean;
    begin
        Start(P);
        NewAfterDeleteAll(P);
        Found := P.Previous();
        Error('OBS %1 %2', Found, Format(P."Line No.".Value) + P.Tag.Value);
    end;

    [Test]
    procedure List_DeleteAll_New_Next()
    var
        P: TestPage "ASN Lm List";
        Found: Boolean;
    begin
        Start(P);
        NewAfterDeleteAll(P);
        Found := P.Next();
        Error('OBS %1 %2', Found, Format(P."Line No.".Value) + P.Tag.Value);
    end;

    [Test]
    procedure List_InsertOutsideTheView_New()
    var
        P: TestPage "ASN Lm List";
    begin
        Start(P);
        P.Filter.SetFilter(Tag, '<>Q');
        P.First();
        Put('', 15, 'Q');
        NewLine(P);
        Error('OBS %1 rows %2', Walk(P), Rows());
    end;

    [Test]
    procedure List_DeleteOutsideTheView_New()
    var
        P: TestPage "ASN Lm List";
        Row: Record "ASN Lm Row";
    begin
        Start(P);
        Put('', 15, 'Q');
        P.Filter.SetFilter(Tag, '<>Q');
        P.First();
        Row.Get('', 15);
        Row.Delete();
        NewLine(P);
        Error('OBS %1 rows %2', Walk(P), Rows());
    end;

    [Test]
    procedure List_RenameOutsideTheView_New()
    var
        P: TestPage "ASN Lm List";
        Row: Record "ASN Lm Row";
    begin
        Start(P);
        Put('', 25, 'Q');
        P.Filter.SetFilter(Tag, '<>Q');
        P.First();
        Row.Get('', 25);
        Row.Rename('', 15);
        NewLine(P);
        Error('OBS %1 rows %2', Walk(P), Rows());
    end;

    [Test]
    procedure List_RenameIntoTheView_New()
    var
        P: TestPage "ASN Lm List";
        Row: Record "ASN Lm Row";
    begin
        Start(P);
        Put('OTHER', 15, 'Q');
        P.Filter.SetFilter("Head Code", '''''');
        P.First();
        Row.Get('OTHER', 15);
        Row.Rename('', 15);
        NewLine(P);
        Error('OBS %1 rows %2', Walk(P), Rows());
    end;

    [Test]
    procedure Part_WriteOfAnotherHeader_New()
    var
        P: TestPage "ASN Lm Card";
    begin
        Seed('H1');
        P.OpenEdit();
        P.Lines.First();
        Put('H2', 15, 'Q');
        P.Lines.New();
        P.Lines.Tag.SetValue('N');
        P.Close();
        Error('OBS rows %1', Rows());
    end;

    [Test]
    procedure List_WalkedBlankAfterATypedLine_ValueThenStore()
    var
        P: TestPage "ASN Lm List";
    begin
        Start(P);
        P.New();
        P."Line No.".SetValue(35);
        P.Tag.SetValue('X');
        P.Last();
        P.Next();
        P.Tag.SetValue('y');
        Put('', 10030, 'Q');
        P.Close();
        Error('OBS rows %1', Rows());
    end;

    local procedure Start(var P: TestPage "ASN Lm List")
    begin
        Seed('');
        P.OpenEdit();
        P.First();
    end;

    local procedure NewAfterDeleteAll(var P: TestPage "ASN Lm List")
    var
        Row: Record "ASN Lm Row";
    begin
        Row.SetRange("Line No.", 20);
        Row.DeleteAll();
        NewLine(P);
    end;

    local procedure NewLine(var P: TestPage "ASN Lm List")
    begin
        P.New();
        P.Tag.SetValue('N');
    end;

    local procedure Walk(var P: TestPage "ASN Lm List") Result: Text
    var
        I: Integer;
    begin
        P.First();
        repeat
            I += 1;
            Result += Format(P."Line No.".Value) + P.Tag.Value + ' ';
        until (I > 8) or not P.Next();
    end;

    local procedure Seed(HeadCode: Code[10])
    var
        Row: Record "ASN Lm Row";
        Head: Record "ASN Lm Head";
    begin
        Row.DeleteAll();
        Put(HeadCode, 10, 'A');
        Put(HeadCode, 20, 'B');
        Put(HeadCode, 30, 'C');
        Head.DeleteAll();
        Head.Id := 1;
        Head.Code := HeadCode;
        Head.Insert();
        Commit();
    end;

    local procedure Put(HeadCode: Code[10]; No: Integer; Tag: Code[10])
    var
        Row: Record "ASN Lm Row";
    begin
        Row."Head Code" := HeadCode;
        Row."Line No." := No;
        Row.Tag := Tag;
        Row.Insert();
    end;

    local procedure Rows() Result: Text
    var
        Row: Record "ASN Lm Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Row."Head Code" + ':' + Format(Row."Line No.", 0, 9) + Row.Tag + ' ';
            until Row.Next() = 0;
    end;
}

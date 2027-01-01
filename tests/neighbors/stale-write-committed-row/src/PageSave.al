// A variable's free read goes into a page's Rec and the platform saves the page: main writes, so every test is _Kept.
// TestPage has no Delete, so there is no cell for a delete by the platform.
codeunit 50125 "SWN Page Save Tests"
{
    Subtype = Test;

    var
        Cells: Codeunit "SWN Cells";

    [Test]
    procedure ListAssign_Kept()
    begin
        ListSave(1);
    end;

    [Test]
    procedure ListCopy_Kept()
    begin
        ListSave(2);
    end;

    [Test]
    procedure ListTransferFields_Kept()
    begin
        ListSave(3);
    end;

    [Test]
    procedure ListSetTable_Kept()
    begin
        ListSave(4);
    end;

    [Test]
    procedure CardAssign_Kept()
    begin
        CardSave(1);
    end;

    [Test]
    procedure CardCopy_Kept()
    begin
        CardSave(2);
    end;

    [Test]
    procedure CardTransferFields_Kept()
    begin
        CardSave(3);
    end;

    [Test]
    procedure CardSetTable_Kept()
    begin
        CardSave(4);
    end;

    local procedure ListSave(How: Integer)
    var
        P: TestPage "SWN List Transfer";
    begin
        Cells.Seed(1);
        P.OpenEdit();
        P.How.SetValue(How);
        P.N.SetValue(5);
        P.Close();
    end;

    local procedure CardSave(How: Integer)
    var
        P: TestPage "SWN Card Transfer";
    begin
        Cells.Seed(1);
        P.OpenEdit();
        P.How.SetValue(How);
        P.N.SetValue(5);
        P.Close();
    end;
}

codeunit 50126 "SWN Transfer"
{
    // `Rec` gets the buffer of a free read of row A, then another variable changes the row.
    procedure Into(How: Integer; var Target: Record "SWN Row")
    var
        B: Record "SWN Row";
        Cells: Codeunit "SWN Cells";
        RR: RecordRef;
    begin
        B.Get('A');
        case How of
            1:
                Target := B;
            2:
                Target.Copy(B);
            3:
                Target.TransferFields(B);
            4:
                begin
                    RR.GetTable(B);
                    RR.SetTable(Target);
                end;
        end;
        // A value that differs from the read one, so that the page has something to save.
        Target.N := 7;
        Cells.AWrite('A');
    end;
}

page 50122 "SWN List Transfer"
{
    PageType = List;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            field(How; How) { }
            repeater(Lines)
            {
                field(PK; Rec.PK) { }
                field(N; Rec.N)
                {
                    trigger OnValidate()
                    var
                        Transfer: Codeunit "SWN Transfer";
                    begin
                        Transfer.Into(How, Rec);
                    end;
                }
            }
        }
    }

    var
        How: Integer;
}

page 50123 "SWN Card Transfer"
{
    PageType = Card;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            field(How; How) { }
            field(N; Rec.N)
            {
                trigger OnValidate()
                var
                    Transfer: Codeunit "SWN Transfer";
                begin
                    Transfer.Into(How, Rec);
                end;
            }
        }
    }

    var
        How: Integer;
}

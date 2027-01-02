table 50100 "NB Header"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "NB Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Header No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Num; Integer) { }
        field(4; Qty; Integer) { }
        field(5; Computed; Integer) { }
        field(6; Kind; Code[10]) { }
    }

    keys
    {
        key(PK; "Header No.", "Line No.") { Clustered = true; }
    }
}

page 50100 "NB Lines"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Num; Rec.Num) { }
                field(Computed; Rec.Computed) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Rec.Computed := Rec.Qty * 10;
    end;

    // Rows 1..Count, Qty = Count * 100 + row number; a negative Count keeps the values of -Count.
    procedure Fill(Count: Integer)
    var
        i: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll(false);
        for i := 1 to Abs(Count) do begin
            Rec.Init();
            Rec."Header No." := 'H';
            Rec."Line No." := i * 10000;
            Rec.Num := i;
            Rec.Qty := Abs(Count) * 100 + i;
            Rec.Insert(false);
        end;
        if Rec.FindSet() then;
    end;
}

page 50101 "NB Read Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}

page 50102 "NB Linked Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
                SubPageLink = "Header No." = field("No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}

page 50103 "NB Bare Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}

page 50104 "NB Curr Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        RowCount: Integer;
}

page 50105 "NB Two Parts Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
            }
            part(Other; "NB Lines")
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}

page 50106 "NB Const Link Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
                SubPageLink = "Header No." = field("No."), Kind = const('');
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}
page 50107 "NB Open Lines"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Num; Rec.Num) { }
                field(Computed; Rec.Computed) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.Computed := Rec.Qty * 10;
    end;

    // Rows 1..Count, Qty = Count * 100 + row number; a negative Count keeps the values of -Count.
    procedure Fill(Count: Integer)
    var
        i: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll(false);
        for i := 1 to Abs(Count) do begin
            Rec.Init();
            Rec."Header No." := 'H';
            Rec."Line No." := i * 10000;
            Rec.Num := i;
            Rec.Qty := Abs(Count) * 100 + i;
            Rec.Insert(false);
        end;
        if Rec.FindSet() then;
    end;
}


page 50108 "NB Two Link Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Lines")
            {
                SubPageLink = "Header No." = field("No."), Kind = field(Kind);
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}

page 50109 "NB Open Part Card"
{
    PageType = Card;
    SourceTable = "NB Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(RowCount; RowCount)
                {
                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Fill(RowCount);
                    end;
                }
            }
            part(Lines; "NB Open Lines")
            {
            }
        }
    }

    trigger OnOpenPage()
    begin
        RowCount := 3;
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Fill(RowCount);
    end;

    var
        RowCount: Integer;
}
